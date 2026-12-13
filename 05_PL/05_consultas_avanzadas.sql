-- =====================================================================
-- 05 PL · Consultas avanzadas
-- Consultas que usan las funciones almacenadas y la concatenación.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- P1. Pacientes con nombre completo y edad.
SELECT p.cedula,
       fn_nombre_completo(p.cedula) AS paciente,
       fn_edad(per.fecha_nacimiento) AS edad,
       p.eps,
       p.tipo_sangre
FROM paciente p
JOIN persona per ON per.cedula = p.cedula
ORDER BY edad DESC;

-- P2. Hospitalizaciones activas con ubicación, días de estancia y
--     número de bloqueos para el egreso.
SELECT h.num_registro,
       fn_ubicacion(h.codigo_cama)             AS ubicacion,
       fn_nombre_completo(h.cedula_paciente)   AS paciente,
       fn_dias_estancia(h.id_hospitalizacion)  AS dias_estancia,
       fn_bloqueos_egreso(h.id_hospitalizacion) AS bloqueos_egreso
FROM hospitalizacion h
WHERE h.estado = 'activa'
ORDER BY dias_estancia DESC;

-- P3. Hospitalizaciones listas para egreso (función en el WHERE).
SELECT h.num_registro,
       fn_nombre_completo(h.cedula_paciente) AS paciente,
       fn_ubicacion(h.codigo_cama)           AS ubicacion
FROM hospitalizacion h
WHERE h.estado = 'activa'
  AND fn_bloqueos_egreso(h.id_hospitalizacion) = 0;

-- P4. Historial de quimioterapia por paciente: días desde cada ciclo y
--     síntomas reportados en una sola columna (GROUP_CONCAT).
SELECT fn_nombre_completo(t.cedula_paciente)      AS paciente,
       t.id_ciclo,
       t.fecha,
       fn_dias_desde_inicio(t.fecha)              AS dias_desde_ciclo,
       fn_ubicacion(t.codigo_silla)               AS silla,
       t.protocolo_quimioterapia,
       GROUP_CONCAT(ss.sintoma ORDER BY ss.sintoma SEPARATOR ', ') AS sintomas
FROM tratamiento t
LEFT JOIN seguimiento_post_cita sp ON sp.id_ciclo       = t.id_ciclo
LEFT JOIN seguimiento_sintoma ss   ON ss.id_seguimiento = sp.id_seguimiento
WHERE t.estado = 'aplicado'
GROUP BY t.id_ciclo
ORDER BY paciente, t.fecha;

-- P5. Ficha de contacto: nombre, edad y teléfonos en una sola línea.
SELECT CONCAT(fn_nombre_completo(p.cedula), ' (', COALESCE(fn_edad(p.fecha_nacimiento), '?'), ' años) - Tel: ',
              GROUP_CONCAT(t.telefono SEPARATOR ' / ')) AS contacto
FROM persona p
JOIN persona_telefono t ON t.cedula = p.cedula
GROUP BY p.cedula;
