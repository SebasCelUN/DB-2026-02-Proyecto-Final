-- =====================================================================
-- 04 SQL Avanzado · Tablas flotantes
-- 1. Tablas flotantes guardadas en la base (CREATE VIEW): 5.
-- 2. Tablas flotantes dentro de una consulta (subconsulta en el FROM): 5.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- =====================================================================
-- 1. Tablas flotantes guardadas (vistas)
-- =====================================================================

-- vista_censo: hospitalizaciones activas con paciente, ubicación,
-- diagnósticos, médicos, pendientes abiertos y si puede egresar.
-- Diagnósticos, médicos y pendientes se calculan en tablas flotantes
-- separadas para que cada una aporte una sola fila por hospitalización.
CREATE OR REPLACE VIEW vista_censo AS
SELECT
  h.id_hospitalizacion,
  h.num_registro,
  fn_ubicacion(h.codigo_cama)                  AS ubicacion,
  h.cedula_paciente,
  fn_nombre_completo(h.cedula_paciente)        AS paciente,
  fn_edad(p.fecha_nacimiento)                  AS edad,
  pa.eps,
  h.tipo_ingreso,
  h.plan,
  h.fecha_ingreso,
  fn_dias_estancia(h.id_hospitalizacion)       AS dias_estancia,
  dx.diagnosticos,
  md.medicos,
  COALESCE(pe.pendientes_abiertos, 0)          AS pendientes_abiertos,
  fn_bloqueos_egreso(h.id_hospitalizacion) = 0 AS puede_egresar
FROM hospitalizacion h
JOIN persona  p  ON p.cedula  = h.cedula_paciente
JOIN paciente pa ON pa.cedula = h.cedula_paciente
LEFT JOIN (
  SELECT id_hospitalizacion,
         GROUP_CONCAT(codigo_cie10 ORDER BY codigo_cie10 SEPARATOR ', ') AS diagnosticos
  FROM hospitalizacion_diagnostico
  GROUP BY id_hospitalizacion
) dx ON dx.id_hospitalizacion = h.id_hospitalizacion
LEFT JOIN (
  SELECT mh.id_hospitalizacion,
         GROUP_CONCAT(fn_nombre_completo(mh.cedula_medico) ORDER BY mh.cedula_medico SEPARATOR ', ') AS medicos
  FROM medico_hospitalizacion mh
  GROUP BY mh.id_hospitalizacion
) md ON md.id_hospitalizacion = h.id_hospitalizacion
LEFT JOIN (
  SELECT id_hospitalizacion, COUNT(*) AS pendientes_abiertos
  FROM pendiente
  WHERE cumplido = 0
  GROUP BY id_hospitalizacion
) pe ON pe.id_hospitalizacion = h.id_hospitalizacion
WHERE h.estado = 'activa';

-- vista_ocupacion: estado de cada cama y silla, sin datos clínicos.
CREATE OR REPLACE VIEW vista_ocupacion AS
SELECT
  z.codigo_zona,
  IF(c.codigo_zona IS NOT NULL, 'cama', 'silla') AS tipo,
  fn_ubicacion(z.codigo_zona)                    AS ubicacion,
  hab.piso,
  z.estado,
  h.num_registro,
  fn_nombre_completo(h.cedula_paciente)          AS paciente,
  h.fecha_ingreso
FROM zona_reposo z
JOIN habitacion hab ON hab.id_habitacion = z.id_habitacion
LEFT JOIN cama c    ON c.codigo_zona     = z.codigo_zona
LEFT JOIN hospitalizacion h
       ON h.codigo_cama = z.codigo_zona AND h.estado = 'activa';

-- vista_agenda_quimio: ciclos programados con paciente, silla y médico.
CREATE OR REPLACE VIEW vista_agenda_quimio AS
SELECT
  t.id_ciclo,
  t.fecha,
  t.hora_inicio,
  t.hora_fin,
  fn_ubicacion(t.codigo_silla)          AS silla,
  t.cedula_paciente,
  fn_nombre_completo(t.cedula_paciente) AS paciente,
  t.protocolo_quimioterapia,
  t.tipo_ciclo,
  t.codigo_cie10,
  fn_nombre_completo(t.cedula_medico)   AS medico
FROM tratamiento t
WHERE t.estado = 'programado';

-- vista_alertas_egreso: hospitalizaciones activas con lo que falta para
-- el egreso (RN5).
CREATE OR REPLACE VIEW vista_alertas_egreso AS
SELECT
  h.id_hospitalizacion,
  h.num_registro,
  fn_nombre_completo(h.cedula_paciente) AS paciente,
  fn_ubicacion(h.codigo_cama)           AS ubicacion,
  COALESCE(pe.total, 0)                 AS pendientes_sin_cumplir,
  COALESCE(es.total, 0)                 AS estudios_sin_resultado,
  COALESCE(ci.total, 0)                 AS cirugias_sin_realizar
FROM hospitalizacion h
LEFT JOIN (
  SELECT id_hospitalizacion, COUNT(*) AS total
  FROM pendiente WHERE cumplido = 0
  GROUP BY id_hospitalizacion
) pe ON pe.id_hospitalizacion = h.id_hospitalizacion
LEFT JOIN (
  SELECT id_hospitalizacion, COUNT(*) AS total
  FROM estudio WHERE estado = 'pendiente'
  GROUP BY id_hospitalizacion
) es ON es.id_hospitalizacion = h.id_hospitalizacion
LEFT JOIN (
  SELECT id_hospitalizacion, COUNT(*) AS total
  FROM cirugia WHERE realizada = 0
  GROUP BY id_hospitalizacion
) ci ON ci.id_hospitalizacion = h.id_hospitalizacion
WHERE h.estado = 'activa'
  AND COALESCE(pe.total, 0) + COALESCE(es.total, 0) + COALESCE(ci.total, 0) > 0;

-- vista_masas_pendientes: masas sin extraer con su cirugía programada, si existe.
CREATE OR REPLACE VIEW vista_masas_pendientes AS
SELECT
  m.id_masa,
  fn_nombre_completo(m.cedula_paciente) AS paciente,
  m.localizacion,
  m.naturaleza,
  m.tamano_cm3,
  m.fecha_deteccion,
  ci.id_cirugia,
  ci.fecha                              AS fecha_cirugia
FROM masa m
LEFT JOIN cirugia_masa cm ON cm.id_masa    = m.id_masa
LEFT JOIN cirugia ci      ON ci.id_cirugia = cm.id_cirugia AND ci.realizada = 0
WHERE m.estado_extraccion = 'sin_extraer';

-- =====================================================================
-- 2. Tablas flotantes dentro de una consulta
-- =====================================================================

-- F1. Pendientes y estudios abiertos por paciente hospitalizado.
SELECT h.num_registro,
       fn_nombre_completo(h.cedula_paciente) AS paciente,
       COALESCE(pen.abiertos, 0)             AS pendientes_abiertos,
       COALESCE(est.sin_resultado, 0)        AS estudios_sin_resultado
FROM hospitalizacion h
LEFT JOIN (
  SELECT id_hospitalizacion, COUNT(*) AS abiertos
  FROM pendiente
  WHERE cumplido = 0
  GROUP BY id_hospitalizacion
) AS pen ON pen.id_hospitalizacion = h.id_hospitalizacion
LEFT JOIN (
  SELECT id_hospitalizacion, COUNT(*) AS sin_resultado
  FROM estudio
  WHERE estado = 'pendiente'
  GROUP BY id_hospitalizacion
) AS est ON est.id_hospitalizacion = h.id_hospitalizacion
WHERE h.estado = 'activa'
ORDER BY pendientes_abiertos + estudios_sin_resultado DESC;

-- F2. Porcentaje de ocupación de camas por piso.
SELECT pisos.piso,
       pisos.total_camas,
       pisos.ocupadas,
       ROUND(100 * pisos.ocupadas / pisos.total_camas, 1) AS porcentaje_ocupacion
FROM (
  SELECT hab.piso,
         COUNT(*)                  AS total_camas,
         SUM(z.estado = 'ocupada') AS ocupadas
  FROM cama c
  JOIN zona_reposo z  ON z.codigo_zona     = c.codigo_zona
  JOIN habitacion hab ON hab.id_habitacion = z.id_habitacion
  GROUP BY hab.piso
) AS pisos
ORDER BY pisos.piso;

-- F3. Último ciclo aplicado de cada paciente.
SELECT fn_nombre_completo(t.cedula_paciente) AS paciente,
       t.fecha                               AS ultimo_ciclo,
       t.protocolo_quimioterapia
FROM tratamiento t
JOIN (
  SELECT cedula_paciente, MAX(fecha) AS fecha
  FROM tratamiento
  WHERE estado = 'aplicado'
  GROUP BY cedula_paciente
) AS ult ON ult.cedula_paciente = t.cedula_paciente AND ult.fecha = t.fecha
WHERE t.estado = 'aplicado'
ORDER BY ultimo_ciclo DESC;

-- F4. Actividad de cada médico: hospitalizaciones y cirugías.
SELECT fn_nombre_completo(m.cedula)       AS medico,
       m.especialidad,
       COALESCE(hos.total, 0)             AS hospitalizaciones,
       COALESCE(cir.total, 0)             AS cirugias
FROM medico m
LEFT JOIN (
  SELECT cedula_medico, COUNT(*) AS total
  FROM medico_hospitalizacion
  GROUP BY cedula_medico
) AS hos ON hos.cedula_medico = m.cedula
LEFT JOIN (
  SELECT cedula_medico, COUNT(*) AS total
  FROM medico_cirugia
  GROUP BY cedula_medico
) AS cir ON cir.cedula_medico = m.cedula
ORDER BY hospitalizaciones DESC;

-- F5. Estancia promedio por diagnóstico en hospitalizaciones con egreso.
SELECT d.codigo_cie10,
       d.descripcion,
       ROUND(AVG(est.dias), 1) AS estancia_promedio
FROM (
  SELECT h.id_hospitalizacion,
         DATEDIFF(e.fecha_egreso, h.fecha_ingreso) AS dias
  FROM hospitalizacion h
  JOIN egreso e ON e.id_hospitalizacion = h.id_hospitalizacion
) AS est
JOIN hospitalizacion_diagnostico hd ON hd.id_hospitalizacion = est.id_hospitalizacion
JOIN diagnostico d                  ON d.codigo_cie10        = hd.codigo_cie10
GROUP BY d.codigo_cie10, d.descripcion
ORDER BY estancia_promedio DESC;
