-- =====================================================================
-- 05 PL · 05_vistas.sql  (consultas avanzadas guardadas)
--
-- Qué hace: crea vistas. Una vista es una consulta GUARDADA CON NOMBRE
-- dentro de la base. Después se consulta como si fuera una tabla:
--     SELECT * FROM vista_censo;
-- No guarda datos propios: cada vez que se consulta, ejecuta su SELECT
-- sobre los datos actuales.
--
-- Diferencia con una tabla flotante (ver 04_SQL_Avanzado): la tabla
-- flotante es una subconsulta escrita dentro del FROM que existe solo
-- mientras corre la consulta; la vista queda guardada para siempre.
--
-- Estas vistas reúnen lo visto en PL: usan las funciones (incluidas las
-- de concatenación), GROUP_CONCAT y tablas flotantes.
-- También sirven para Admon: a un rol se le puede dar permiso sobre la
-- vista sin darle permiso sobre las tablas que hay detrás.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- ---------------------------------------------------------------------
-- vista_censo: el "censo" diario de pacientes hospitalizados.
-- Una fila por hospitalización activa, con paciente, ubicación,
-- diagnósticos, médicos y cuántas cosas le faltan para poder egresar.
--
-- Diagnósticos, médicos y pendientes se calculan cada uno en su propia
-- tabla flotante (subconsulta en el FROM) y luego se unen. Si se unieran
-- las tablas directamente, las filas se multiplicarían (3 diagnósticos
-- x 2 médicos = 6 filas) y los conteos saldrían mal.
-- ---------------------------------------------------------------------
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
-- tabla flotante 1: diagnósticos concatenados
LEFT JOIN (
  SELECT id_hospitalizacion,
         GROUP_CONCAT(codigo_cie10 ORDER BY codigo_cie10 SEPARATOR ', ') AS diagnosticos
  FROM hospitalizacion_diagnostico
  GROUP BY id_hospitalizacion
) dx ON dx.id_hospitalizacion = h.id_hospitalizacion
-- tabla flotante 2: médicos tratantes concatenados
LEFT JOIN (
  SELECT mh.id_hospitalizacion,
         GROUP_CONCAT(CONCAT(pm.nombres, ' ', pm.apellidos) ORDER BY pm.apellidos SEPARATOR ', ') AS medicos
  FROM medico_hospitalizacion mh
  JOIN persona pm ON pm.cedula = mh.cedula_medico
  GROUP BY mh.id_hospitalizacion
) md ON md.id_hospitalizacion = h.id_hospitalizacion
-- tabla flotante 3: pendientes sin cumplir
LEFT JOIN (
  SELECT id_hospitalizacion, COUNT(*) AS pendientes_abiertos
  FROM pendiente
  WHERE cumplido = 0
  GROUP BY id_hospitalizacion
) pe ON pe.id_hospitalizacion = h.id_hospitalizacion
WHERE h.estado = 'activa';

-- ---------------------------------------------------------------------
-- vista_ocupacion: estado de cada cama y silla SIN datos clínicos.
-- Pensada para Admisiones: puede ver quién ocupa cada cama, pero no
-- diagnósticos ni resultados (la historia clínica es reservada).
-- ---------------------------------------------------------------------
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
