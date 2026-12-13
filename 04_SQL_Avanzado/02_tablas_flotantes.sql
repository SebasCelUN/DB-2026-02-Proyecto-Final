-- =====================================================================
-- 04 SQL Avanzado · Tablas flotantes
-- 1. Tablas flotantes guardadas en la base (CREATE VIEW).
-- 2. Tablas flotantes dentro de una consulta (subconsulta en el FROM).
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

-- F3. Consulta sobre una tabla flotante guardada.
SELECT num_registro, ubicacion, paciente, dias_estancia, diagnosticos, puede_egresar
FROM vista_censo
ORDER BY dias_estancia DESC;
