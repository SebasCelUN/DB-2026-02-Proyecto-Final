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
    leer(pool, `SELECT COUNT(*) AS total, SUM(estado = 'disponible') AS libres
                FROM vista_ocupacion WHERE tipo = 'cama'`),
    leer(pool, 'SELECT COALESCE(SUM(pendientes_abiertos), 0) AS total FROM vista_censo'),
    leer(pool, 'SELECT COUNT(*) AS total FROM egreso WHERE fecha_egreso = CURDATE()'),
    leer(pool, `
      SELECT pisos.piso, pisos.total_camas, pisos.ocupadas
      FROM (
        SELECT hab.piso, COUNT(*) AS total_camas, SUM(z.estado = 'ocupada') AS ocupadas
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
      SELECT h.id_hospitalizacion,
             fn_nombre_completo(h.cedula_paciente) AS paciente,
             fn_ubicacion(h.codigo_cama)           AS ubicacion,
             (SELECT COUNT(*) FROM pendiente p WHERE p.id_hospitalizacion = h.id_hospitalizacion AND p.cumplido = 0)      AS pendientes,
             (SELECT COUNT(*) FROM estudio e   WHERE e.id_hospitalizacion = h.id_hospitalizacion AND e.estado = 'pendiente') AS estudios,
             (SELECT COUNT(*) FROM cirugia c   WHERE c.id_hospitalizacion = h.id_hospitalizacion AND c.realizada = 0)    AS cirugias
      FROM hospitalizacion h
      WHERE h.estado = 'activa'
        AND h.id_hospitalizacion IN (
              SELECT id_hospitalizacion FROM pendiente WHERE cumplido = 0
              UNION SELECT id_hospitalizacion FROM estudio WHERE estado = 'pendiente'
              UNION SELECT id_hospitalizacion FROM cirugia WHERE realizada = 0)
      ORDER BY paciente`),
    leer(pool, `
      SELECT m.id_masa, m.localizacion, m.estado_extraccion, m.fecha_deteccion,
             fn_nombre_completo(m.cedula_paciente) AS paciente,
             (SELECT h.id_hospitalizacion FROM hospitalizacion h
               WHERE h.cedula_paciente = m.cedula_paciente AND h.estado = 'activa' LIMIT 1) AS id_hospitalizacion
      FROM masa m
      WHERE m.naturaleza = 'maligna'
        AND m.estado_extraccion IN ('sin_extraer', 'extraida_parcial')
        AND m.id_masa NOT IN (
              SELECT cm.id_masa FROM cirugia_masa cm
              JOIN cirugia c ON c.id_cirugia = cm.id_cirugia
              WHERE c.realizada = 1)
      ORDER BY paciente`)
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
  const [medicos, pendientes, estudios, cirugias, tratamientos] = await Promise.all([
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
    leer(pool, `SELECT id_ciclo, fecha, TIME_FORMAT(hora_inicio, '%H:%i') AS hora_inicio,
                       TIME_FORMAT(hora_fin, '%H:%i') AS hora_fin, tipo_ciclo,
                       protocolo_quimioterapia, estado, codigo_silla
                FROM tratamiento WHERE cedula_paciente = ?
                ORDER BY fecha`, [h.cedula_paciente])
  ]);
  res.json({ info: h, medicos, pendientes, estudios, cirugias, tratamientos });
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
  const conn = await req.sesion.pool.getConnection();
  try {
    await conn.beginTransaction();
    let cedula;
    if (b.nn) {
      // El trigger trg_persona_nn genera la cédula NN-0001, NN-0002...
      await conn.query('INSERT INTO persona (cedula, sexo) VALUES (NULL, ?)', [b.sexo || null]);
      const [[fila]] = await conn.query(`
        SELECT cedula FROM persona WHERE cedula LIKE 'NN-%'
        ORDER BY CAST(SUBSTRING(cedula, 4) AS UNSIGNED) DESC LIMIT 1`);
      cedula = fila.cedula;
    } else {
      cedula = String(b.cedula || '').trim();
      if (!cedula) throw new ErrorApp(400, 'Escriba el número de documento.', 'datos');
      await conn.query(
        'INSERT INTO persona (cedula, nombres, apellidos, fecha_nacimiento, sexo) VALUES (?, ?, ?, ?, ?)',
        [cedula, b.nombres || null, b.apellidos || null, b.fechaNacimiento || null, b.sexo || null]);
    }
    await conn.query('INSERT INTO paciente (cedula, eps, tipo_sangre) VALUES (?, ?, ?)',
      [cedula, b.eps || null, b.tipoSangre || null]);
    if (b.telefono) {
      await conn.query('INSERT INTO persona_telefono (cedula, telefono) VALUES (?, ?)', [cedula, b.telefono]);
    }
    await conn.commit();
    res.status(201).json({ cedula });
  } catch (err) {
    await conn.rollback().catch(() => {});
    throw err;
  } finally {
    conn.release();
  }
}));
