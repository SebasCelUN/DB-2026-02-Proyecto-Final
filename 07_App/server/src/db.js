// Un pool de conexiones por usuario de MySQL. Cada sesión de la app
// consulta la base con el usuario de su rol, así que los permisos
// (GRANT) los aplica MySQL.
import mysql from 'mysql2/promise';
import crypto from 'node:crypto';
import { config } from './config.js';

function esLocal(host) {
  return ['localhost', '127.0.0.1', '::1'].includes(host);
}

const sesiones = new Map(); // token -> { correo, usuario, rol, area, pool, permisos }

export async function abrirSesion(correo, datos, clave) {
  const pool = mysql.createPool({
    ...config.mysql,
    user: datos.usuario,
    password: clave,
    charset: 'UTF8MB4_0900_AI_CI', // misma intercalación que el esquema hospital
    dateStrings: true,
    connectionLimit: 4,
    // MySQL 8 usa caching_sha2_password. Sin TLS, el cliente necesita pedir la
    // llave pública del servidor; solo se permite cuando MySQL está en este
    // mismo equipo (la demostración corre en localhost).
    allowPublicKeyRetrieval: esLocal(config.mysql.host)
  });
  // Probar la conexión: si la contraseña es incorrecta MySQL la rechaza.
  const conn = await pool.getConnection();
  conn.release();
  const token = crypto.randomBytes(24).toString('hex');
  const sesion = { correo, ...datos, pool };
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
    await s.pool.end().catch(() => {});
  }
}
