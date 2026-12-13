// Traduce los errores de MySQL a respuestas claras para la aplicación.
//  1644        SIGNAL de un trigger o procedimiento (reglas RN1 a RN5)
//  1142 / 1143 sin permiso sobre una tabla o columna
//  1370        sin permiso para ejecutar un procedimiento o función
//  1045        usuario o contraseña incorrectos

export class ErrorApp extends Error {
  constructor(estado, mensaje, codigo) {
    super(mensaje);
    this.estado = estado;
    this.codigo = codigo;
  }
}

export function traducir(err, accion = 'hacer esta acción') {
  if (err instanceof ErrorApp) return err;
  switch (err.errno) {
    case 1644:
      return new ErrorApp(409, err.sqlMessage, 'regla');
    case 1142:
    case 1143:
    case 1370:
      return new ErrorApp(403, `Tu rol no tiene permiso para ${accion}.`, 'permiso');
    case 1045:
      return new ErrorApp(401, 'Correo o contraseña incorrectos.', 'acceso');
    case 1062:
      return new ErrorApp(409, 'Ya existe un registro con ese identificador.', 'duplicado');
    case 1452:
      return new ErrorApp(409, 'Uno de los datos seleccionados no existe en la base.', 'referencia');
    case 3819:
      return new ErrorApp(409, 'Algún dato no cumple las restricciones de la base (CHECK).', 'check');
    case 'ECONNREFUSED':
    default:
      if (err.code === 'ECONNREFUSED') {
        return new ErrorApp(503, 'No se pudo conectar con MySQL. Verifique que el servidor esté encendido.', 'conexion');
      }
      console.error(err);
      return new ErrorApp(500, err.sqlMessage || 'Error inesperado del servidor.', 'servidor');
  }
}

// Ejecuta una consulta de solo lectura. Si el rol no tiene permiso,
// devuelve { sinAcceso: true } para que la pantalla lo muestre.
export async function leer(pool, sql, params = []) {
  try {
    const [filas] = await pool.query(sql, params);
    return { datos: filas };
  } catch (err) {
    if ([1142, 1143, 1370].includes(err.errno)) return { sinAcceso: true };
    throw err;
  }
}
