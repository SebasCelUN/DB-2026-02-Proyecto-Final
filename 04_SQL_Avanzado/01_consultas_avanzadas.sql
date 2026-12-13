-- =====================================================================
-- 04 SQL Avanzado · JOIN, GROUP BY y subselects
-- Las tablas flotantes están en 02_tablas_flotantes.sql.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- =====================================================================
-- JOIN
-- =====================================================================

-- J1. Censo de hospitalizados (INNER JOIN de cinco tablas).
SELECT h.num_registro,
       fn_nombre_completo(h.cedula_paciente) AS paciente,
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

-- J2. Mapa de camas con su paciente actual (LEFT JOIN: incluye camas vacías).
SELECT c.codigo_zona AS cama,
       z.estado,
       h.num_registro,
       fn_nombre_completo(h.cedula_paciente) AS paciente
FROM cama c
JOIN zona_reposo z          ON z.codigo_zona = c.codigo_zona
LEFT JOIN hospitalizacion h ON h.codigo_cama = c.codigo_zona AND h.estado = 'activa'
ORDER BY c.codigo_zona;

-- J3. Cirugías con sus procedimientos y equipo médico (tablas puente N:M).
SELECT ci.id_cirugia,
       ci.fecha,
       IF(ci.realizada = 1, 'realizada', 'programada') AS estado,
       pr.nombre                           AS procedimiento,
       fn_nombre_completo(m.cedula)        AS medico,
       m.cargo
FROM cirugia ci
JOIN cirugia_procedimiento cp ON cp.id_cirugia           = ci.id_cirugia
JOIN procedimiento pr         ON pr.codigo_procedimiento = cp.codigo_procedimiento
JOIN medico_cirugia mc        ON mc.id_cirugia           = ci.id_cirugia
JOIN medico m                 ON m.cedula                = mc.cedula_medico
ORDER BY ci.fecha, ci.id_cirugia;

-- J4. Agenda de quimioterapia de un día.
SELECT t.hora_inicio,
       t.hora_fin,
       t.codigo_silla,
       fn_nombre_completo(t.cedula_paciente) AS paciente,
       t.protocolo_quimioterapia,
       d.descripcion                         AS diagnostico,
       fn_nombre_completo(t.cedula_medico)   AS medico_que_ordena,
       t.estado
FROM tratamiento t
JOIN diagnostico d ON d.codigo_cie10 = t.codigo_cie10
WHERE t.fecha = '2026-12-01'
ORDER BY t.codigo_silla, t.hora_inicio;

-- J5. Historial de estudios por paciente, con la hospitalización si aplica.
SELECT fn_nombre_completo(e.cedula_paciente) AS paciente,
       e.fecha_solicitud,
       e.tipo,
       e.descripcion,
       e.estado,
       COALESCE(h.num_registro, 'Ambulatorio') AS hospitalizacion
FROM estudio e
JOIN paciente pa             ON pa.cedula             = e.cedula_paciente
LEFT JOIN hospitalizacion h  ON h.id_hospitalizacion  = e.id_hospitalizacion
ORDER BY paciente, e.fecha_solicitud;

-- J6. Masas con los estudios que las evaluaron.
SELECT m.id_masa,
       fn_nombre_completo(m.cedula_paciente) AS paciente,
       m.localizacion,
       m.naturaleza,
       e.descripcion AS estudio,
       e.resultado
FROM masa m
JOIN estudio_masa em ON em.id_masa    = m.id_masa
JOIN estudio e       ON e.id_estudio  = em.id_estudio
ORDER BY m.id_masa, e.fecha_solicitud;

-- =====================================================================
-- GROUP BY
-- =====================================================================

-- G1. Hospitalizaciones por diagnóstico.
SELECT d.codigo_cie10,
       d.descripcion,
       COUNT(*) AS hospitalizaciones
FROM hospitalizacion_diagnostico hd
JOIN diagnostico d ON d.codigo_cie10 = hd.codigo_cie10
GROUP BY d.codigo_cie10, d.descripcion
ORDER BY hospitalizaciones DESC, d.codigo_cie10;

-- G2. Ciclos aplicados por mes y protocolo.
SELECT DATE_FORMAT(fecha, '%Y-%m') AS mes,
       protocolo_quimioterapia,
       COUNT(*)                    AS ciclos
FROM tratamiento
WHERE estado = 'aplicado'
GROUP BY mes, protocolo_quimioterapia
ORDER BY mes, ciclos DESC;

-- G3. Médicos con dos o más pacientes activos (GROUP BY con HAVING).
SELECT fn_nombre_completo(m.cedula) AS medico,
       m.cargo,
       COUNT(*)                     AS pacientes_activos
FROM medico_hospitalizacion mh
JOIN hospitalizacion h ON h.id_hospitalizacion = mh.id_hospitalizacion
JOIN medico m          ON m.cedula             = mh.cedula_medico
WHERE h.estado = 'activa'
GROUP BY m.cedula, m.cargo
HAVING COUNT(*) >= 2
ORDER BY pacientes_activos DESC;

-- G4. Síntomas más reportados después de la quimioterapia.
SELECT sintoma, COUNT(*) AS veces
FROM seguimiento_sintoma
GROUP BY sintoma
ORDER BY veces DESC;

-- G5. Estancia promedio, mínima y máxima por tipo de ingreso.
SELECT h.tipo_ingreso,
       COUNT(*)                                                 AS egresos,
       ROUND(AVG(DATEDIFF(e.fecha_egreso, h.fecha_ingreso)), 1) AS estancia_promedio,
       MIN(DATEDIFF(e.fecha_egreso, h.fecha_ingreso))           AS minima,
       MAX(DATEDIFF(e.fecha_egreso, h.fecha_ingreso))           AS maxima
FROM hospitalizacion h
JOIN egreso e ON e.id_hospitalizacion = h.id_hospitalizacion
GROUP BY h.tipo_ingreso;

-- =====================================================================
-- SUBSELECTS
-- =====================================================================

-- S1. Hospitalizaciones que no pueden egresar (RN5), con EXISTS.
SELECT h.num_registro,
       fn_nombre_completo(h.cedula_paciente) AS paciente
FROM hospitalizacion h
WHERE h.estado = 'activa'
  AND (   EXISTS (SELECT 1 FROM pendiente pe
                  WHERE pe.id_hospitalizacion = h.id_hospitalizacion AND pe.cumplido = 0)
       OR EXISTS (SELECT 1 FROM estudio es
                  WHERE es.id_hospitalizacion = h.id_hospitalizacion AND es.estado = 'pendiente')
       OR EXISTS (SELECT 1 FROM cirugia ci
                  WHERE ci.id_hospitalizacion = h.id_hospitalizacion AND ci.realizada = 0));

-- S2. Masas malignas sin extraer y sin cirugía asignada (NOT IN).
SELECT m.id_masa,
       m.localizacion,
       m.tamano_cm3,
       fn_nombre_completo(m.cedula_paciente) AS paciente
FROM masa m
WHERE m.naturaleza = 'maligna'
  AND m.estado_extraccion = 'sin_extraer'
  AND m.id_masa NOT IN (SELECT id_masa FROM cirugia_masa);

-- S3. Pacientes con estancia mayor al promedio de los hospitalizados.
SELECT h.num_registro,
       fn_nombre_completo(h.cedula_paciente)  AS paciente,
       DATEDIFF(CURDATE(), h.fecha_ingreso)   AS dias
FROM hospitalizacion h
WHERE h.estado = 'activa'
  AND DATEDIFF(CURDATE(), h.fecha_ingreso) >
      (SELECT AVG(DATEDIFF(CURDATE(), fecha_ingreso))
       FROM hospitalizacion
       WHERE estado = 'activa');

-- S4. Número de cirugías y complicaciones por hospitalización
--     (subselects en el SELECT).
SELECT h.num_registro,
       h.estado,
       (SELECT COUNT(*) FROM cirugia ci
         WHERE ci.id_hospitalizacion = h.id_hospitalizacion) AS cirugias,
       (SELECT COUNT(*) FROM complicacion co
         WHERE co.id_hospitalizacion = h.id_hospitalizacion) AS complicaciones
FROM hospitalizacion h
ORDER BY h.num_registro;

-- S5. Médicos que también son pacientes (IN).
SELECT fn_nombre_completo(m.cedula) AS persona,
       m.especialidad
FROM medico m
WHERE m.cedula IN (SELECT cedula FROM paciente);
