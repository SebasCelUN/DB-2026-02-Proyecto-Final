import express from 'express';
import { usuarios, clavesDemo } from './config.js';
import { abrirSesion, obtenerSesion, cerrarSesion } from './db.js';
import { leerPermisos } from './permisos.js';
import { ErrorApp, traducir, leer } from './errores.js';

export const api = express.Router();

const envolver = (accion, fn) => async (req, res) => {
  try {
    await fn(req, res);
  } catch (err) {
    const e = traducir(err, accion);
    res.status(e.estado).json({ error: e.message, codigo: e.codigo });
  }
};

// ---------------------------------------------------------------------
// Ingreso
// ---------------------------------------------------------------------
api.get('/cuentas', (req, res) => {
  res.json(Object.entries(usuarios).map(([correo, u]) => ({
    correo, rol: u.rol, area: u.area, clave: clavesDemo[correo]
  })));
});

api.post('/login', envolver('ingresar', async (req, res) => {
  const correo = String(req.body.correo || '').trim().toLowerCase();
  const clave = String(req.body.clave || '');
  const area = req.body.area;
  const datos = usuarios[correo];
  if (!datos) throw new ErrorApp(401, 'Ese correo no está registrado en la plataforma.', 'acceso');
  if (area && datos.area !== area) {
    throw new ErrorApp(401, `Ese correo pertenece al área ${datos.area}.`, 'acceso');
  }
  const { token, sesion } = await abrirSesion(correo, datos, clave);
  sesion.permisos = await leerPermisos(sesion.pool);
  res.json({ token, usuario: publico(sesion) });
}));

function publico(s) {
  return { correo: s.correo, usuarioMysql: s.usuario, rol: s.rol, area: s.area, permisos: s.permisos };
}

// Todas las rutas siguientes requieren sesión.
api.use((req, res, next) => {
  const token = (req.get('authorization') || '').replace(/^Bearer /, '');
  const sesion = obtenerSesion(token);
  if (!sesion) return res.status(401).json({ error: 'La sesión expiró. Ingrese de nuevo.', codigo: 'sesion' });
  req.sesion = sesion;
  req.token = token;
  next();
});

api.get('/sesion', (req, res) => res.json(publico(req.sesion)));

api.post('/logout', envolver('salir', async (req, res) => {
  await cerrarSesion(req.token);
  res.json({ ok: true });
}));

// ---------------------------------------------------------------------
// Censo (vista_censo: JOIN, tabla flotante y concatenación)
// ---------------------------------------------------------------------
api.get('/censo', envolver('ver el censo', async (req, res) => {
  const r = await leer(req.sesion.pool, `
    SELECT v.id_hospitalizacion, v.num_registro, v.ubicacion, v.cedula_paciente, v.paciente,
           v.edad, v.eps, v.fecha_ingreso, v.dias_estancia, v.diagnosticos, v.medicos,
           v.pendientes_abiertos, v.puede_egresar,
           (SELECT COUNT(*) FROM estudio e
             WHERE e.id_hospitalizacion = v.id_hospitalizacion AND e.estado = 'pendiente') AS estudios_pendientes,
           (SELECT d.descripcion FROM hospitalizacion_diagnostico hd
              JOIN diagnostico d ON d.codigo_cie10 = hd.codigo_cie10
             WHERE hd.id_hospitalizacion = v.id_hospitalizacion
             ORDER BY hd.codigo_cie10 LIMIT 1) AS diagnostico_principal
    FROM vista_censo v
    ORDER BY v.ubicacion`);
  res.json(r);
}));

// ---------------------------------------------------------------------
// Camas (vista_ocupacion)
// ---------------------------------------------------------------------
api.get('/camas', envolver('ver las camas', async (req, res) => {
  const r = await leer(req.sesion.pool, `
    SELECT codigo_zona, ubicacion, piso, estado, paciente, fecha_ingreso
    FROM vista_ocupacion
    WHERE tipo = 'cama'
    ORDER BY piso, codigo_zona`);
  res.json(r);
}));

// ---------------------------------------------------------------------
// Panel de resumen (GROUP BY y tablas flotantes)
// ---------------------------------------------------------------------
api.get('/resumen', envolver('ver el resumen', async (req, res) => {
  const pool = req.sesion.pool;
  const [hosp, camas, pend, egresos, pisos, diagnosticos] = await Promise.all([
    leer(pool, 'SELECT COUNT(*) AS total FROM vista_censo'),
    leer(pool, `SELECT COUNT(*) AS total, CAST(SUM(estado = 'disponible') AS UNSIGNED) AS libres
                FROM vista_ocupacion WHERE tipo = 'cama'`),
    leer(pool, 'SELECT COALESCE(SUM(pendientes_abiertos), 0) AS total FROM vista_censo'),
    leer(pool, 'SELECT COUNT(*) AS total FROM egreso WHERE fecha_egreso = CURDATE()'),
    leer(pool, `
      SELECT pisos.piso, pisos.total_camas, pisos.ocupadas
      FROM (
        SELECT hab.piso, COUNT(*) AS total_camas, CAST(SUM(z.estado = 'ocupada') AS UNSIGNED) AS ocupadas
        FROM cama c
        JOIN zona_reposo z  ON z.codigo_zona     = c.codigo_zona
        JOIN habitacion hab ON hab.id_habitacion = z.id_habitacion
        GROUP BY hab.piso
      ) AS pisos
      ORDER BY pisos.piso`),
    leer(pool, `
      SELECT d.codigo_cie10, d.descripcion, COUNT(*) AS total
      FROM hospitalizacion_diagnostico hd
      JOIN hospitalizacion h ON h.id_hospitalizacion = hd.id_hospitalizacion
      JOIN diagnostico d     ON d.codigo_cie10       = hd.codigo_cie10
      WHERE h.estado = 'activa'
      GROUP BY d.codigo_cie10, d.descripcion
      ORDER BY total DESC, d.codigo_cie10`)
  ]);
  const uno = (r, campo = 'total') => (r.sinAcceso ? null : Number(r.datos[0][campo] ?? 0));
  res.json({
    hospitalizados: uno(hosp),
    camasLibres: uno(camas, 'libres'),
    camasTotal: uno(camas),
    pendientes: uno(pend),
    egresosHoy: uno(egresos),
    pisos,
    diagnosticos
  });
}));

// ---------------------------------------------------------------------
// Alertas (subselects en WHERE)
// ---------------------------------------------------------------------
api.get('/alertas', envolver('ver las alertas', async (req, res) => {
  const pool = req.sesion.pool;
  const [noEgreso, masas] = await Promise.all([
    leer(pool, `
      SELECT id_hospitalizacion, num_registro, paciente, ubicacion,
             pendientes_sin_cumplir AS pendientes,
             estudios_sin_resultado AS estudios,
             cirugias_sin_realizar  AS cirugias
      FROM vista_alertas_egreso
      ORDER BY paciente`),
    leer(pool, `
      SELECT v.id_masa, v.paciente, v.localizacion, v.tamano_cm3, v.fecha_deteccion,
             v.id_cirugia, v.fecha_cirugia
      FROM vista_masas_pendientes v
      WHERE v.naturaleza = 'maligna'
      ORDER BY v.paciente`)
  ]);
  res.json({ noEgreso, masas });
}));

// ---------------------------------------------------------------------
// Detalle de una hospitalización
// ---------------------------------------------------------------------
api.get('/hospitalizaciones/:id', envolver('ver este paciente', async (req, res) => {
  const pool = req.sesion.pool;
  const id = req.params.id;
  const info = await leer(pool, 'SELECT * FROM vista_censo WHERE id_hospitalizacion = ?', [id]);
  if (info.sinAcceso) return res.json({ sinAcceso: true });
  if (!info.datos.length) throw new ErrorApp(404, 'La hospitalización no existe o ya tiene egreso.', 'no_existe');
  const h = info.datos[0];
  const [diagnosticos, medicos, pendientes, estudios, cirugias, tratamientos] = await Promise.all([
    leer(pool, `SELECT hd.codigo_cie10, d.descripcion
                FROM hospitalizacion_diagnostico hd
                JOIN diagnostico d ON d.codigo_cie10 = hd.codigo_cie10
                WHERE hd.id_hospitalizacion = ?
                ORDER BY hd.codigo_cie10`, [id]),
    leer(pool, `
      SELECT mh.cedula_medico, CONCAT(p.nombres, ' ', p.apellidos) AS nombre, m.especialidad, m.cargo
      FROM medico_hospitalizacion mh
      JOIN medico m  ON m.cedula = mh.cedula_medico
      JOIN persona p ON p.cedula = mh.cedula_medico
      WHERE mh.id_hospitalizacion = ?
      ORDER BY nombre`, [id]),
    leer(pool, `SELECT id_pendiente, descripcion, fecha_registro, cumplido
                FROM pendiente WHERE id_hospitalizacion = ?
                ORDER BY cumplido, fecha_registro`, [id]),
    leer(pool, `SELECT id_estudio, tipo, descripcion, fecha_solicitud, estado
                FROM estudio WHERE id_hospitalizacion = ?
                ORDER BY estado DESC, fecha_solicitud`, [id]),
    leer(pool, `SELECT id_cirugia, fecha, descripcion, realizada
                FROM cirugia WHERE id_hospitalizacion = ?
                ORDER BY fecha`, [id]),
    leer(pool, `SELECT t.id_ciclo, t.fecha, TIME_FORMAT(t.hora_inicio, '%H:%i') AS hora_inicio,
                       TIME_FORMAT(t.hora_fin, '%H:%i') AS hora_fin, t.tipo_ciclo,
                       t.protocolo_quimioterapia, t.estado, t.codigo_silla,
                       s.id_seguimiento, s.fecha_salida, s.destino_salida,
                       (SELECT GROUP_CONCAT(ss.sintoma ORDER BY ss.sintoma SEPARATOR ',')
                          FROM seguimiento_sintoma ss WHERE ss.id_seguimiento = s.id_seguimiento) AS sintomas
                FROM tratamiento t
                LEFT JOIN seguimiento_post_cita s ON s.id_ciclo = t.id_ciclo
                WHERE t.cedula_paciente = ?
                ORDER BY t.fecha`, [h.cedula_paciente])
  ]);
  res.json({ info: h, diagnosticos, medicos, pendientes, estudios, cirugias, tratamientos });
}));

// ---------------------------------------------------------------------
// Opciones del formulario de hospitalizar
// ---------------------------------------------------------------------
api.get('/opciones/hospitalizar', envolver('hospitalizar pacientes', async (req, res) => {
  const pool = req.sesion.pool;
  let pacientes = await leer(pool, `
    SELECT pa.cedula, CONCAT(p.nombres, ' ', p.apellidos) AS nombre
    FROM paciente pa
    JOIN persona p ON p.cedula = pa.cedula
    WHERE pa.cedula NOT IN (SELECT cedula_paciente FROM hospitalizacion WHERE estado = 'activa')
    ORDER BY nombre`);
  if (pacientes.sinAcceso) {
    // Admisiones no ve la tabla hospitalizacion: se listan todos los pacientes.
    pacientes = await leer(pool, `
      SELECT pa.cedula, CONCAT(p.nombres, ' ', p.apellidos) AS nombre
      FROM paciente pa JOIN persona p ON p.cedula = pa.cedula
      ORDER BY nombre`);
  }
  const [diagnosticos, medicos, camas] = await Promise.all([
    leer(pool, 'SELECT codigo_cie10, descripcion FROM diagnostico ORDER BY codigo_cie10'),
    leer(pool, `SELECT m.cedula, CONCAT(p.nombres, ' ', p.apellidos) AS nombre, m.especialidad
                FROM medico m JOIN persona p ON p.cedula = m.cedula
                ORDER BY nombre`),
    leer(pool, `SELECT codigo_zona, piso, estado FROM vista_ocupacion
                WHERE tipo = 'cama' ORDER BY piso, codigo_zona`)
  ]);
  res.json({ pacientes, diagnosticos, medicos, camas });
}));

// ---------------------------------------------------------------------
// Acciones (DML y procedimientos)
// ---------------------------------------------------------------------
api.post('/hospitalizaciones', envolver('hospitalizar pacientes', async (req, res) => {
  const b = req.body;
  const conn = await req.sesion.pool.getConnection();
  try {
    await conn.query('CALL sp_hospitalizar(?, ?, ?, ?, ?, ?, ?, @id_hosp)', [
      b.cedulaPaciente, b.codigoCama, b.tipoIngreso, b.plan || null,
      b.codigoCie10, b.cedulaMedico, b.fechaIngreso || null
    ]);
    const [[fila]] = await conn.query('SELECT @id_hosp AS id');
    res.status(201).json({ id: fila.id });
  } finally {
    conn.release();
  }
}));

api.post('/hospitalizaciones/:id/egreso', envolver('dar egresos', async (req, res) => {
  const b = req.body;
  const conn = await req.sesion.pool.getConnection();
  try {
    await conn.query('CALL sp_dar_egreso(?, ?, ?, ?, @id_egreso)', [
      req.params.id, b.fechaEgreso || null, b.destino, b.condicion || null
    ]);
    const [[fila]] = await conn.query('SELECT @id_egreso AS id');
    res.status(201).json({ id: fila.id });
  } finally {
    conn.release();
  }
}));

api.delete('/hospitalizaciones/:id/medicos/:cedula', envolver('quitar médicos', async (req, res) => {
  const [r] = await req.sesion.pool.query(
    `DELETE FROM medico_hospitalizacion
      WHERE cedula_medico = ? AND id_hospitalizacion = ?`,
    [req.params.cedula, req.params.id]);
  res.json({ eliminados: r.affectedRows });
}));

api.patch('/pendientes/:id', envolver('marcar pendientes', async (req, res) => {
  const [r] = await req.sesion.pool.query(
    'UPDATE pendiente SET cumplido = 1 WHERE id_pendiente = ?', [req.params.id]);
  res.json({ actualizados: r.affectedRows });
}));

api.post('/pacientes', envolver('registrar pacientes', async (req, res) => {
  const b = req.body;
  if (!b.nn && !String(b.cedula || '').trim()) throw new ErrorApp(400, 'Escriba el número de documento.', 'datos');
  const conn = await req.sesion.pool.getConnection();
  try {
    // sp_registrar_paciente: cédula NULL registra un paciente sin identificar (NN).
    await conn.query('CALL sp_registrar_paciente(?, ?, ?, ?, ?, ?, ?, ?, @cedula)', [
      b.nn ? null : String(b.cedula).trim(),
      b.nn ? null : b.nombres || null,
      b.nn ? null : b.apellidos || null,
      b.nn ? null : b.fechaNacimiento || null,
      b.sexo || null, b.eps || null, b.tipoSangre || null, b.telefono || null
    ]);
    const [[fila]] = await conn.query('SELECT @cedula AS cedula');
    res.status(201).json({ cedula: fila.cedula });
  } finally {
    conn.release();
  }
}));

// ---------------------------------------------------------------------
// Pacientes registrados (datos administrativos)
// ---------------------------------------------------------------------
api.get('/pacientes', envolver('ver los pacientes', async (req, res) => {
  const r = await leer(req.sesion.pool, `
    SELECT pa.cedula, CONCAT(p.nombres, ' ', p.apellidos) AS nombre, p.sexo, p.fecha_nacimiento,
           pa.eps, pa.tipo_sangre,
           (SELECT GROUP_CONCAT(t.telefono ORDER BY t.telefono SEPARATOR ',')
              FROM persona_telefono t WHERE t.cedula = pa.cedula) AS telefonos
    FROM paciente pa
    JOIN persona p ON p.cedula = pa.cedula
    ORDER BY p.apellidos, p.nombres`);
  res.json(r);
}));

api.patch('/pacientes/:cedula', envolver('cambiar la EPS', async (req, res) => {
  const [r] = await req.sesion.pool.query('UPDATE paciente SET eps = ? WHERE cedula = ?',
    [req.body.eps || null, req.params.cedula]);
  res.json({ actualizados: r.affectedRows });
}));

api.delete('/pacientes/:cedula/telefonos/:telefono', envolver('eliminar teléfonos', async (req, res) => {
  const [r] = await req.sesion.pool.query('DELETE FROM persona_telefono WHERE cedula = ? AND telefono = ?',
    [req.params.cedula, req.params.telefono]);
  res.json({ eliminados: r.affectedRows });
}));

// ---------------------------------------------------------------------
// Traslado, diagnósticos, pendientes y ciclos
// ---------------------------------------------------------------------
api.post('/hospitalizaciones/:id/traslado', envolver('trasladar pacientes', async (req, res) => {
  await req.sesion.pool.query('CALL sp_trasladar_paciente(?, ?)', [req.params.id, req.body.cama]);
  res.json({ ok: true });
}));

api.delete('/hospitalizaciones/:id/diagnosticos/:cie', envolver('quitar diagnósticos', async (req, res) => {
  const [r] = await req.sesion.pool.query(
    'DELETE FROM hospitalizacion_diagnostico WHERE id_hospitalizacion = ? AND codigo_cie10 = ?',
    [req.params.id, req.params.cie]);
  res.json({ eliminados: r.affectedRows });
}));

api.delete('/pendientes/:id', envolver('eliminar pendientes', async (req, res) => {
  const [r] = await req.sesion.pool.query('DELETE FROM pendiente WHERE id_pendiente = ?', [req.params.id]);
  res.json({ eliminados: r.affectedRows });
}));

api.get('/opciones/ciclo', envolver('programar ciclos', async (req, res) => {
  const pool = req.sesion.pool;
  const [medicos, sillas, diagnosticos] = await Promise.all([
    leer(pool, `SELECT m.cedula, CONCAT(p.nombres, ' ', p.apellidos) AS nombre, m.especialidad
                FROM medico m JOIN persona p ON p.cedula = m.cedula
                WHERE m.cargo = 'especialista' ORDER BY nombre`),
    leer(pool, `SELECT codigo_zona, ubicacion, estado FROM vista_ocupacion
                WHERE tipo = 'silla' ORDER BY codigo_zona`),
    leer(pool, 'SELECT codigo_cie10, descripcion FROM diagnostico ORDER BY codigo_cie10')
  ]);
  res.json({ medicos, sillas, diagnosticos });
}));

api.post('/ciclos', envolver('programar ciclos', async (req, res) => {
  const b = req.body;
  const conn = await req.sesion.pool.getConnection();
  try {
    await conn.query('CALL sp_programar_ciclo(?, ?, ?, ?, ?, ?, ?, ?, ?, @id_ciclo)', [
      b.cedulaPaciente, b.cedulaMedico, b.codigoSilla, b.codigoCie10, b.fecha,
      b.horaInicio, b.horaFin, b.tipoCiclo || null, b.protocolo || null
    ]);
    const [[fila]] = await conn.query('SELECT @id_ciclo AS id');
    res.status(201).json({ id: fila.id });
  } finally {
    conn.release();
  }
}));

api.patch('/ciclos/:id', envolver('cambiar el estado de los ciclos', async (req, res) => {
  const estado = req.body.estado;
  if (!['aplicado', 'cancelado', 'programado'].includes(estado)) throw new ErrorApp(400, 'Estado no válido.', 'datos');
  const [r] = await req.sesion.pool.query('UPDATE tratamiento SET estado = ? WHERE id_ciclo = ?', [estado, req.params.id]);
  res.json({ actualizados: r.affectedRows });
}));

// ---------------------------------------------------------------------
// Agenda de quimioterapia (vista_agenda_quimio)
// ---------------------------------------------------------------------
api.get('/agenda', envolver('ver la agenda', async (req, res) => {
  const r = await leer(req.sesion.pool, `
    SELECT id_ciclo, fecha, TIME_FORMAT(hora_inicio, '%H:%i') AS hora_inicio,
           TIME_FORMAT(hora_fin, '%H:%i') AS hora_fin, silla, cedula_paciente, paciente,
           protocolo_quimioterapia, tipo_ciclo, codigo_cie10, medico
    FROM vista_agenda_quimio
    ORDER BY fecha, hora_inicio`);
  res.json(r);
}));

// ---------------------------------------------------------------------
// Atención clínica: médicos, pendientes, estudios y seguimiento
// ---------------------------------------------------------------------
// Siguiente código con prefijo (PEN-001, EST-001, SEG-001), como en 02_dml_app.sql.
async function siguienteId(conn, tabla, columna, prefijo) {
  const [[f]] = await conn.query(
    `SELECT CONCAT(?, LPAD(COALESCE(MAX(CAST(SUBSTRING(??, ?) AS UNSIGNED)), 0) + 1, 3, '0')) AS id FROM ??`,
    [prefijo, columna, prefijo.length + 1, tabla]);
  return f.id;
}

api.post('/hospitalizaciones/:id/medicos', envolver('asignar médicos', async (req, res) => {
  await req.sesion.pool.query(
    'INSERT INTO medico_hospitalizacion (cedula_medico, id_hospitalizacion) VALUES (?, ?)',
    [req.body.cedula, req.params.id]);
  res.status(201).json({ ok: true });
}));

api.get('/opciones/medicos', envolver('asignar médicos', async (req, res) => {
  res.json(await leer(req.sesion.pool, `
    SELECT m.cedula, CONCAT(p.nombres, ' ', p.apellidos) AS nombre, m.especialidad, m.cargo
    FROM medico m JOIN persona p ON p.cedula = m.cedula ORDER BY nombre`));
}));

api.post('/hospitalizaciones/:id/pendientes', envolver('agregar pendientes', async (req, res) => {
  const descripcion = String(req.body.descripcion || '').trim();
  if (!descripcion) throw new ErrorApp(400, 'Escriba el pendiente.', 'datos');
  const conn = await req.sesion.pool.getConnection();
  try {
    const id = await siguienteId(conn, 'pendiente', 'id_pendiente', 'PEN-');
    await conn.query(
      `INSERT INTO pendiente (id_pendiente, descripcion, fecha_registro, cumplido, id_hospitalizacion)
       VALUES (?, ?, CURDATE(), 0, ?)`, [id, descripcion, req.params.id]);
    res.status(201).json({ id });
  } finally {
    conn.release();
  }
}));

api.post('/hospitalizaciones/:id/estudios', envolver('solicitar estudios', async (req, res) => {
  const b = req.body;
  if (!String(b.descripcion || '').trim()) throw new ErrorApp(400, 'Describa el estudio.', 'datos');
  const conn = await req.sesion.pool.getConnection();
  try {
    const id = await siguienteId(conn, 'estudio', 'id_estudio', 'EST-');
    await conn.query(
      `INSERT INTO estudio (id_estudio, tipo, fecha_solicitud, descripcion, estado, cedula_paciente, id_hospitalizacion)
       VALUES (?, ?, CURDATE(), ?, 'pendiente', ?, ?)`,
      [id, b.tipo, b.descripcion.trim(), b.cedulaPaciente, req.params.id]);
    res.status(201).json({ id });
  } finally {
    conn.release();
  }
}));

api.patch('/estudios/:id', envolver('registrar resultados', async (req, res) => {
  const resultado = String(req.body.resultado || '').trim();
  if (!resultado) throw new ErrorApp(400, 'Escriba el resultado.', 'datos');
  const [r] = await req.sesion.pool.query(
    "UPDATE estudio SET estado = 'con_resultado', resultado = ? WHERE id_estudio = ?",
    [resultado, req.params.id]);
  res.json({ actualizados: r.affectedRows });
}));

api.post('/ciclos/:id/seguimiento', envolver('registrar seguimientos', async (req, res) => {
  const b = req.body;
  if (!b.fechaSalida || !b.destino) throw new ErrorApp(400, 'Indique la fecha y el destino de salida.', 'datos');
  const sintomas = [...new Set((b.sintomas || []).map((x) => String(x).trim().toLowerCase()).filter(Boolean))];
  const conn = await req.sesion.pool.getConnection();
  try {
    await conn.beginTransaction();
    const id = await siguienteId(conn, 'seguimiento_post_cita', 'id_seguimiento', 'SEG-');
    await conn.query(
      'INSERT INTO seguimiento_post_cita (id_seguimiento, fecha_salida, destino_salida, id_ciclo) VALUES (?, ?, ?, ?)',
      [id, b.fechaSalida, b.destino, req.params.id]);
    for (const s of sintomas) {
      await conn.query('INSERT INTO seguimiento_sintoma (id_seguimiento, sintoma) VALUES (?, ?)', [id, s]);
    }
    await conn.commit();
    res.status(201).json({ id });
  } catch (err) {
    await conn.rollback().catch(() => {});
    throw err;
  } finally {
    conn.release();
  }
}));

api.post('/seguimientos/:id/sintomas', envolver('registrar síntomas', async (req, res) => {
  const sintoma = String(req.body.sintoma || '').trim().toLowerCase();
  if (!sintoma) throw new ErrorApp(400, 'Escriba el síntoma.', 'datos');
  await req.sesion.pool.query('INSERT INTO seguimiento_sintoma (id_seguimiento, sintoma) VALUES (?, ?)',
    [req.params.id, sintoma]);
  res.status(201).json({ ok: true });
}));

api.delete('/seguimientos/:id/sintomas/:sintoma', envolver('eliminar síntomas', async (req, res) => {
  const [r] = await req.sesion.pool.query(
    'DELETE FROM seguimiento_sintoma WHERE id_seguimiento = ? AND sintoma = ?',
    [req.params.id, req.params.sintoma]);
  res.json({ eliminados: r.affectedRows });
}));

// Poner una cama en mantenimiento o devolverla a disponible.
api.patch('/camas/:codigo', envolver('cambiar el estado de las camas', async (req, res) => {
  const estado = req.body.estado;
  const desde = { mantenimiento: 'disponible', disponible: 'mantenimiento' }[estado];
  if (!desde) throw new ErrorApp(400, 'Estado no válido.', 'datos');
  const [r] = await req.sesion.pool.query(
    'UPDATE zona_reposo SET estado = ? WHERE codigo_zona = ? AND estado = ?',
    [estado, req.params.codigo, desde]);
  if (!r.affectedRows) throw new ErrorApp(409, `La cama no está ${desde === 'disponible' ? 'libre' : 'en mantenimiento'}. Actualice la página.`, 'estado');
  res.json({ ok: true });
}));
