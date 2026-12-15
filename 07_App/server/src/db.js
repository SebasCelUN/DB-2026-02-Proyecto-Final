// Conexión a MySQL. Cada sesión de la app consulta la base con el usuario
// de MySQL de su rol, así que los permisos (GRANT) los aplica MySQL.
//
// Hay dos modos, y se elige con la variable de entorno DB_MODO:
//
//   simple    Cada consulta abre su propia conexión con los datos sueltos
//             (host, puerto, base, usuario y clave), la ejecuta y la cierra.
//
//   avanzada  Un pool de conexiones que quedan abiertas y se reutilizan.
//             Se arma con una cadena de conexión (DB_URI) que lleva también
//             las opciones del cliente. Es el modo por defecto.
//
// Las dos formas exponen lo mismo (query, getConnection y end), así que el
// resto del servidor no sabe cuál se está usando.
import mysql from 'mysql2/promise';
import crypto from 'node:crypto';
import { config } from './config.js';
import { registrar } from './bitacora.js';

function esLocal(host) {
  return ['localhost', '127.0.0.1', '::1'].includes(host);
}

// Opciones comunes a los dos modos.
function opcionesCliente(host) {
  const opciones = {
    charset: 'UTF8MB4_0900_AI_CI', // misma intercalación que el esquema hospital
    dateStrings: true,
    // MySQL 8 usa caching_sha2_password. Sin TLS, el cliente necesita pedir la
    // llave pública del servidor; solo se permite cuando MySQL está en este
    // mismo equipo (la demostración corre en localhost).
    allowPublicKeyRetrieval: esLocal(host)
  };
  // MySQL en la nube: conexión cifrada, verificando el certificado del servidor.
  if (config.mysql.sslCa) opciones.ssl = { ca: config.mysql.sslCa, rejectUnauthorized: true };
  return opciones;
}

// ---------------------------------------------------------------------
// Modo simple: una conexión nueva por consulta
// ---------------------------------------------------------------------
function conexionSimple(usuario, clave) {
  const datos = {
    host: config.mysql.host,
    port: config.mysql.port,
    database: config.mysql.database,
    socketPath: config.mysql.socket,
    user: usuario,
    password: clave,
    ...opcionesCliente(config.mysql.host)
  };
  const abrir = () => mysql.createConnection(datos);

  return {
    modo: 'simple',
    async query(sql, params) {
      const conn = await abrir();
      try {
        return await medir(conn, sql, params);
      } finally {
        await conn.end().catch(() => {});
      }
    },
    // Para transacciones: una conexión propia que se cierra al liberarla.
    async getConnection() {
      return envolver(await abrir(), (c) => c.end().catch(() => {}));
    },
    async end() {}
  };
}

// ---------------------------------------------------------------------
// Modo avanzado: pool de conexiones armado con una cadena de conexión
// ---------------------------------------------------------------------
function conexionAvanzada(usuario, clave) {
  const url = new URL(config.mysql.uri);
  url.username = encodeURIComponent(usuario);
  url.password = encodeURIComponent(clave);
  const pool = mysql.createPool({
    uri: url.toString(),
    socketPath: config.mysql.socket,
    ...opcionesCliente(url.hostname)
  });

  return {
    modo: 'avanzada',
    query: (sql, params) => medir(pool, sql, params),
    async getConnection() {
      return envolver(await pool.getConnection(), (c) => c.release());
    },
    end: () => pool.end()
  };
}

// Conexión tomada para varias sentencias seguidas (transacciones).
function envolver(conn, liberar) {
  return {
    query: (sql, params) => medir(conn, sql, params),
    beginTransaction: () => conn.beginTransaction(),
    commit: () => conn.commit(),
    rollback: () => conn.rollback(),
    release: () => liberar(conn)
  };
}

// Ejecuta la sentencia y anota en la bitácora lo que respondió MySQL.
async function medir(origen, sql, params) {
  const inicio = performance.now();
  try {
    const resultado = await origen.query(sql, params);
    registrar(sql, params, resultado[0], null, performance.now() - inicio);
    return resultado;
  } catch (err) {
    registrar(sql, params, null, err, performance.now() - inicio);
    throw err;
  }
}

const sesiones = new Map(); // token -> { correo, usuario, rol, area, db, permisos }

export async function abrirSesion(correo, datos, clave) {
  const db = config.mysql.modo === 'simple'
    ? conexionSimple(datos.usuario, clave)
    : conexionAvanzada(datos.usuario, clave);
  // Probar la conexión: si la contraseña es incorrecta MySQL la rechaza.
  try {
    const conn = await db.getConnection();
    conn.release();
  } catch (err) {
    await db.end().catch(() => {});
    throw err;
  }
  const token = crypto.randomBytes(24).toString('hex');
  const sesion = { correo, ...datos, db };
  sesiones.set(token, sesion);
  return { token, sesion };
}

export function obtenerSesion(token) {
  return sesiones.get(token);
}

export async function cerrarSesion(token) {
  const s = sesiones.get(token);
  if (s) {
    sesiones.delete(token);
    await s.db.end().catch(() => {});
  }
}
