-- =====================================================================
-- 04 SQL AVANZADO · consultas_avanzadas.sql
--
-- Qué hace: consultas que usa la aplicación, agrupadas por tema:
--   A. JOIN               (unir varias tablas)
--   B. Tablas flotantes   (subconsulta dentro del FROM)
--   C. GROUP BY           (agrupar, contar, sumar; HAVING)
--   D. Subselects         (subconsulta en el WHERE o en el SELECT)
--   E. Otras formas de "tabla flotante": WITH (CTE) y tabla temporal
--
-- Cada consulta dice para qué la usa la app.
--
-- Sobre las subconsultas: la tabla flotante TAMBIÉN es una subconsulta.
-- Lo que cambia es dónde se escribe y, por eso, qué devuelve:
--   en el WHERE  -> una lista o un valor para FILTRAR       (sección D)
--   en el SELECT -> un valor por fila, una COLUMNA calculada (sección D)
--   en el FROM   -> una TABLA completa que se puede unir     (sección B)
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- =====================================================================
-- A. JOIN
-- =====================================================================

-- A1. Censo de hospitalizados (pantalla principal "Censo").
-- INNER JOIN de 5 tablas: solo salen filas que tienen pareja en todas.
SELECT h.num_registro,
       CONCAT(p.nombres, ' ', p.apellidos) AS paciente,
       pa.eps,
       hab.piso,
       h.codigo_cama,
       h.tipo_ingreso,
       h.fecha_ingreso
FROM hospitalizacion h
JOIN persona     p   ON p.cedula          = h.cedula_paciente
JOIN paciente    pa  ON pa.cedula         = h.cedula_paciente
JOIN zona_reposo z   ON z.codigo_zona     = h.codigo_cama
JOIN habitacion  hab ON hab.id_habitacion = z.id_habitacion
WHERE h.estado = 'activa'
ORDER BY hab.piso, h.codigo_cama;

-- A2. Mapa de camas (pantalla "Camas"): TODAS las camas, con su paciente
-- si lo tienen. LEFT JOIN: las camas vacías también salen, con NULL.
SELECT c.codigo_zona               AS cama,
       z.estado,
       h.num_registro,
       CONCAT(p.nombres, ' ', p.apellidos) AS paciente
FROM cama c
JOIN zona_reposo z          ON z.codigo_zona  = c.codigo_zona
LEFT JOIN hospitalizacion h ON h.codigo_cama  = c.codigo_zona AND h.estado = 'activa'
LEFT JOIN persona p         ON p.cedula       = h.cedula_paciente
ORDER BY c.codigo_zona;

-- A3. Detalle de cirugías (detalle de hospitalización): cada cirugía con
-- sus procedimientos y su equipo. JOIN a través de dos tablas puente N:M.
SELECT ci.id_cirugia,
       ci.fecha,
       IF(ci.realizada = 1, 'realizada', 'programada') AS estado,
       pr.nombre                            AS procedimiento,
       CONCAT(pm.nombres, ' ', pm.apellidos) AS medico,
       m.cargo
FROM cirugia ci
JOIN cirugia_procedimiento cp ON cp.id_cirugia           = ci.id_cirugia
JOIN procedimiento pr         ON pr.codigo_procedimiento = cp.codigo_procedimiento
JOIN medico_cirugia mc        ON mc.id_cirugia           = ci.id_cirugia
JOIN medico m                 ON m.cedula                = mc.cedula_medico
JOIN persona pm               ON pm.cedula               = m.cedula
ORDER BY ci.fecha, ci.id_cirugia;

-- A4. Agenda de quimioterapia del día (pantalla "Sillas").
SELECT t.hora_inicio, t.hora_fin, t.codigo_silla,
       CONCAT(pp.nombres, ' ', pp.apellidos) AS paciente,
       t.protocolo_quimioterapia,
       d.descripcion                         AS diagnostico,
       CONCAT(pm.nombres, ' ', pm.apellidos) AS medico_que_ordena,
       t.estado
FROM tratamiento t
JOIN persona pp     ON pp.cedula       = t.cedula_paciente
JOIN persona pm     ON pm.cedula       = t.cedula_medico   -- misma tabla, dos veces (alias)
JOIN diagnostico d  ON d.codigo_cie10  = t.codigo_cie10
WHERE t.fecha = '2026-12-01'
ORDER BY t.codigo_silla, t.hora_inicio;

-- =====================================================================
-- B. TABLAS FLOTANTES (subconsulta en el FROM, también llamada
--    "tabla derivada"). La subconsulta entre paréntesis produce una
--    tabla temporal sin nombre en la base: existe solo mientras corre
--    la consulta. Se le pone un alias (abiertos, est...) y se une como
--    cualquier otra tabla.
-- =====================================================================

-- B1. Censo con pendientes y estudios abiertos por paciente
-- (columna "Por hacer" del censo).
-- POR QUÉ HACE FALTA: si se unieran pendiente y estudio directamente a
-- hospitalizacion, cada pendiente se combinaría con cada estudio
-- (2 pendientes x 3 estudios = 6 filas) y los COUNT saldrían inflados.
-- Calculando cada conteo en su propia tabla flotante, cada una tiene
-- una sola fila por hospitalización y la unión es exacta.
SELECT h.num_registro,
       CONCAT(p.nombres, ' ', p.apellidos)  AS paciente,
       COALESCE(pen.abiertos, 0)            AS pendientes_abiertos,
       COALESCE(est.sin_resultado, 0)       AS estudios_sin_resultado
FROM hospitalizacion h
JOIN persona p ON p.cedula = h.cedula_paciente
LEFT JOIN (                                     -- tabla flotante 1
  SELECT id_hospitalizacion, COUNT(*) AS abiertos
  FROM pendiente
  WHERE cumplido = 0
  GROUP BY id_hospitalizacion
) AS pen ON pen.id_hospitalizacion = h.id_hospitalizacion
LEFT JOIN (                                     -- tabla flotante 2
  SELECT id_hospitalizacion, COUNT(*) AS sin_resultado
  FROM estudio
  WHERE estado = 'pendiente'
  GROUP BY id_hospitalizacion
) AS est ON est.id_hospitalizacion = h.id_hospitalizacion
WHERE h.estado = 'activa'
ORDER BY pendientes_abiertos + estudios_sin_resultado DESC;

-- B2. Porcentaje de ocupación por piso (panel de resumen).
-- La tabla flotante cuenta camas totales y ocupadas por piso; la
-- consulta de afuera calcula el porcentaje con esas columnas.
SELECT pisos.piso,
       pisos.total_camas,
       pisos.ocupadas,
       ROUND(100 * pisos.ocupadas / pisos.total_camas, 1) AS porcentaje_ocupacion
FROM (
  SELECT hab.piso,
         COUNT(*)                     AS total_camas,
         SUM(z.estado = 'ocupada')    AS ocupadas
  FROM cama c
  JOIN zona_reposo z  ON z.codigo_zona     = c.codigo_zona
  JOIN habitacion hab ON hab.id_habitacion = z.id_habitacion
  GROUP BY hab.piso
) AS pisos
ORDER BY pisos.piso;

-- =====================================================================
-- C. GROUP BY (agrupar filas y calcular por grupo; HAVING filtra grupos)
-- =====================================================================

-- C1. Hospitalizaciones por diagnóstico (panel de resumen).
SELECT d.codigo_cie10,
       d.descripcion,
       COUNT(*) AS hospitalizaciones
FROM hospitalizacion_diagnostico hd
JOIN diagnostico d ON d.codigo_cie10 = hd.codigo_cie10
GROUP BY d.codigo_cie10, d.descripcion
ORDER BY hospitalizaciones DESC, d.codigo_cie10;

-- C2. Ciclos de quimioterapia aplicados por mes y protocolo (panel).
SELECT DATE_FORMAT(fecha, '%Y-%m') AS mes,
       protocolo_quimioterapia,
       COUNT(*)                    AS ciclos
FROM tratamiento
WHERE estado = 'aplicado'
GROUP BY mes, protocolo_quimioterapia
ORDER BY mes, ciclos DESC;

-- C3. Carga de trabajo por médico: pacientes activos a cargo.
-- HAVING deja solo a los que tienen 2 o más (filtra GRUPOS, no filas).
SELECT CONCAT(p.nombres, ' ', p.apellidos) AS medico,
       m.cargo,
       COUNT(*)                            AS pacientes_activos
FROM medico_hospitalizacion mh
JOIN hospitalizacion h ON h.id_hospitalizacion = mh.id_hospitalizacion
JOIN medico m          ON m.cedula             = mh.cedula_medico
JOIN persona p         ON p.cedula             = m.cedula
WHERE h.estado = 'activa'
GROUP BY m.cedula, medico, m.cargo
HAVING COUNT(*) >= 2
ORDER BY pacientes_activos DESC;

-- C4. Síntomas más reportados después de la quimioterapia (seguimiento).
SELECT sintoma, COUNT(*) AS veces
FROM seguimiento_sintoma
GROUP BY sintoma
ORDER BY veces DESC;

-- C5. Estancia promedio, mínima y máxima por tipo de ingreso (egresados).
SELECT h.tipo_ingreso,
       COUNT(*)                                             AS egresos,
       ROUND(AVG(DATEDIFF(e.fecha_egreso, h.fecha_ingreso)), 1) AS estancia_promedio,
       MIN(DATEDIFF(e.fecha_egreso, h.fecha_ingreso))       AS minima,
       MAX(DATEDIFF(e.fecha_egreso, h.fecha_ingreso))       AS maxima
FROM hospitalizacion h
JOIN egreso e ON e.id_hospitalizacion = h.id_hospitalizacion
GROUP BY h.tipo_ingreso;

-- =====================================================================
-- D. SUBSELECTS (subconsultas en el WHERE o en el SELECT)
-- =====================================================================

-- D1. Alerta "no se puede dar egreso" (pantalla "Alertas"): la regla RN5
-- escrita como consulta. EXISTS devuelve verdadero si la subconsulta
-- encuentra al menos una fila.
SELECT h.num_registro,
       CONCAT(p.nombres, ' ', p.apellidos) AS paciente
FROM hospitalizacion h
JOIN persona p ON p.cedula = h.cedula_paciente
WHERE h.estado = 'activa'
  AND (   EXISTS (SELECT 1 FROM pendiente pe
                  WHERE pe.id_hospitalizacion = h.id_hospitalizacion AND pe.cumplido = 0)
       OR EXISTS (SELECT 1 FROM estudio es
                  WHERE es.id_hospitalizacion = h.id_hospitalizacion AND es.estado = 'pendiente')
       OR EXISTS (SELECT 1 FROM cirugia ci
                  WHERE ci.id_hospitalizacion = h.id_hospitalizacion AND ci.realizada = 0));

-- D2. Alerta "masas malignas sin extraer" de pacientes que NO tienen
-- ninguna cirugía programada para ellas (NOT IN con subconsulta).
SELECT m.id_masa, m.localizacion, m.tamano_cm3,
       CONCAT(p.nombres, ' ', p.apellidos) AS paciente
FROM masa m
JOIN persona p ON p.cedula = m.cedula_paciente
WHERE m.naturaleza = 'maligna'
  AND m.estado_extraccion = 'sin_extraer'
  AND m.id_masa NOT IN (SELECT id_masa FROM cirugia_masa);

-- D3. Pacientes con estancia mayor al promedio de los activos
-- (subconsulta que devuelve UN valor para comparar).
SELECT h.num_registro,
       CONCAT(p.nombres, ' ', p.apellidos)          AS paciente,
       DATEDIFF(CURDATE(), h.fecha_ingreso)         AS dias
FROM hospitalizacion h
JOIN persona p ON p.cedula = h.cedula_paciente
WHERE h.estado = 'activa'
  AND DATEDIFF(CURDATE(), h.fecha_ingreso) >
      (SELECT AVG(DATEDIFF(CURDATE(), fecha_ingreso))
       FROM hospitalizacion
       WHERE estado = 'activa');

-- D4. Cada hospitalización con su número de cirugías y de complicaciones
-- (subconsultas en el SELECT: una columna calculada por fila).
SELECT h.num_registro,
       h.estado,
       (SELECT COUNT(*) FROM cirugia ci
         WHERE ci.id_hospitalizacion = h.id_hospitalizacion)     AS cirugias,
       (SELECT COUNT(*) FROM complicacion co
         WHERE co.id_hospitalizacion = h.id_hospitalizacion)     AS complicaciones
FROM hospitalizacion h
ORDER BY h.num_registro;

-- D5. Médicos que también son pacientes (subconsulta con IN).
SELECT CONCAT(p.nombres, ' ', p.apellidos) AS persona, m.especialidad
FROM medico m
JOIN persona p ON p.cedula = m.cedula
WHERE m.cedula IN (SELECT cedula FROM paciente);

-- =====================================================================
-- E. OTRAS FORMAS DE "TABLA FLOTANTE"
-- Como el término no es estándar, se muestran también las otras dos
-- formas de crear una tabla de paso para una consulta. Ambas resuelven
-- el mismo caso B1.
-- =====================================================================

-- E1. WITH (CTE, "Common Table Expression"): la tabla flotante se escribe
-- ANTES del SELECT y con nombre, lo que la hace más fácil de leer.
WITH pen AS (
  SELECT id_hospitalizacion, COUNT(*) AS abiertos
  FROM pendiente
  WHERE cumplido = 0
  GROUP BY id_hospitalizacion
)
SELECT h.num_registro, COALESCE(pen.abiertos, 0) AS pendientes_abiertos
FROM hospitalizacion h
LEFT JOIN pen ON pen.id_hospitalizacion = h.id_hospitalizacion
WHERE h.estado = 'activa';

-- E2. Tabla temporal: existe mientras dure la conexión y la ve solo
-- quien la creó. Se borra sola al desconectarse (o con DROP).
DROP TEMPORARY TABLE IF EXISTS tmp_pendientes;
CREATE TEMPORARY TABLE tmp_pendientes AS
  SELECT id_hospitalizacion, COUNT(*) AS abiertos
  FROM pendiente
  WHERE cumplido = 0
  GROUP BY id_hospitalizacion;

SELECT h.num_registro, COALESCE(t.abiertos, 0) AS pendientes_abiertos
FROM hospitalizacion h
LEFT JOIN tmp_pendientes t ON t.id_hospitalizacion = h.id_hospitalizacion
WHERE h.estado = 'activa';

DROP TEMPORARY TABLE tmp_pendientes;
