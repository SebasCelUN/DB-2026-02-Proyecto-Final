// Configuración del servidor. Se puede cambiar con variables de entorno o
// con el archivo 07_App/.env (ver .env.ejemplo).
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// Lee 07_App/.env sin dependencias extra. Las variables que ya existan en el
// sistema tienen prioridad.
const archivoEnv = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../.env');
if (fs.existsSync(archivoEnv)) {
  for (const linea of fs.readFileSync(archivoEnv, 'utf8').split(/\r?\n/)) {
    const m = linea.match(/^\s*([A-Z_][A-Z0-9_]*)\s*=\s*(.*?)\s*$/i);
    if (m && !(m[1] in process.env)) process.env[m[1]] = m[2].replace(/^(['"])(.*)\1$/, '$2');
  }
}

function leerCa() {
  if (process.env.DB_SSL_CA) return process.env.DB_SSL_CA.replace(/\\n/g, '\n');
  if (process.env.DB_SSL_CA_FILE) return fs.readFileSync(process.env.DB_SSL_CA_FILE, 'utf8');
  return undefined;
}

export const config = {
  puerto: Number(process.env.PORT || 3000),
  mysql: {
    host: process.env.MYSQL_HOST || 'localhost',
    port: Number(process.env.MYSQL_PORT || 3306),
    database: process.env.MYSQL_DATABASE || 'hospital',
    socket: process.env.MYSQL_SOCKET || undefined,
    // Modo de conexión: 'simple' o 'avanzada' (ver db.js).
    modo: (process.env.DB_MODO || 'avanzada').toLowerCase(),
    // Certificado de la autoridad (CA) para conectarse con TLS a un MySQL en
    // la nube (por ejemplo Aiven). Se puede dar el texto del certificado en
    // DB_SSL_CA o la ruta del archivo en DB_SSL_CA_FILE. Sin ninguno de los
    // dos, la conexión va sin TLS, como en la demostración local.
    sslCa: leerCa(),
    // Cadena de conexión del modo avanzado. El usuario y la clave se agregan
    // al ingresar, según el rol.
    uri: process.env.DB_URI || `mysql://${process.env.MYSQL_HOST || 'localhost'}:${process.env.MYSQL_PORT || 3306}/${process.env.MYSQL_DATABASE || 'hospital'}?connectionLimit=4&connectTimeout=10000`
  }
};

if (!['simple', 'avanzada'].includes(config.mysql.modo)) {
  console.error(`DB_MODO="${config.mysql.modo}" no es válido. Use simple o avanzada.`);
  process.exit(1);
}

// Correo de la aplicación -> usuario de MySQL (06_Admon/roles_usuarios_permisos.sql).
// La contraseña no se guarda aquí: la valida MySQL al conectarse.
export const usuarios = {
  'admin.ti@clinica.demo':     { usuario: 'admin_ti',        rol: 'Administrador de la plataforma', area: 'administrativa' },
  'auditoria@clinica.demo':    { usuario: 'auditor_eps',     rol: 'Auditor',                         area: 'administrativa' },
  'coordinacion@clinica.demo': { usuario: 'coord_oncologia', rol: 'Coordinador médico',              area: 'operativa' },
  'dr.gomez@clinica.demo':     { usuario: 'dr_gomez',        rol: 'Médico especialista',             area: 'operativa' },
  'dra.ruiz@clinica.demo':     { usuario: 'dra_ruiz',        rol: 'Médico residente',                area: 'operativa' },
  'enf.martinez@clinica.demo': { usuario: 'enf_martinez',    rol: 'Enfermería',                      area: 'operativa' },
  'admisiones@clinica.demo':   { usuario: 'admisiones_1',    rol: 'Admisiones',                      area: 'operativa' }
};

// Contraseñas de demostración, solo para que el formulario de ingreso
// aparezca ya diligenciado. Son las de 06_Admon/roles_usuarios_permisos.sql.
export const clavesDemo = {
  'admin.ti@clinica.demo':     'Admin#Clinica2026',
  'auditoria@clinica.demo':    'Audit#Clinica2026',
  'coordinacion@clinica.demo': 'Coord#Clinica2026',
  'dr.gomez@clinica.demo':     'Espec#Clinica2026',
  'dra.ruiz@clinica.demo':     'Resid#Clinica2026',
  'enf.martinez@clinica.demo': 'Enfer#Clinica2026',
  'admisiones@clinica.demo':   'Admis#Clinica2026'
};
