// Configuración del servidor. Se puede cambiar con variables de entorno.
export const config = {
  puerto: Number(process.env.PORT || 3000),
  mysql: {
    host: process.env.MYSQL_HOST || 'localhost',
    port: Number(process.env.MYSQL_PORT || 3306),
    database: process.env.MYSQL_DATABASE || 'hospital',
    socketPath: process.env.MYSQL_SOCKET || undefined
  }
};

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
// aparezca ya diligenciado. Son las mismas del README.
export const clavesDemo = {
  'admin.ti@clinica.demo':     'Admin#Clinica2026',
  'auditoria@clinica.demo':    'Audit#Clinica2026',
  'coordinacion@clinica.demo': 'Coord#Clinica2026',
  'dr.gomez@clinica.demo':     'Espec#Clinica2026',
  'dra.ruiz@clinica.demo':     'Resid#Clinica2026',
  'enf.martinez@clinica.demo': 'Enfer#Clinica2026',
  'admisiones@clinica.demo':   'Admis#Clinica2026'
};
