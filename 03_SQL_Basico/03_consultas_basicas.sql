-- =====================================================================
-- 03 SQL Básico · Consultas básicas
-- SELECT sobre una tabla con WHERE, ORDER BY, LIKE, BETWEEN, IS NULL
-- y LIMIT.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- 1. Zonas de reposo disponibles
SELECT codigo_zona, id_habitacion, trendelenburg
FROM zona_reposo
WHERE estado = 'disponible'
ORDER BY id_habitacion, codigo_zona;

-- 2. Persona por cédula
SELECT cedula, nombres, apellidos, fecha_nacimiento, sexo
FROM persona
WHERE cedula = '52123456';

-- 3. Personas por apellido
SELECT cedula, nombres, apellidos
FROM persona
WHERE apellidos LIKE 'Ca%'
ORDER BY apellidos, nombres;

-- 4. Pacientes sin identificar (NN)
SELECT cedula, nombres, apellidos
FROM persona
WHERE cedula LIKE 'NN-%';

-- 5. Médicos especialistas ordenados por especialidad
SELECT cedula, registro_medico, especialidad
FROM medico
WHERE cargo = 'especialista'
ORDER BY especialidad;

-- 6. Estudios sin resultado
SELECT id_estudio, tipo, descripcion, fecha_solicitud
FROM estudio
WHERE estado = 'pendiente'
ORDER BY fecha_solicitud;

-- 7. Ciclos programados en un rango de fechas
SELECT id_ciclo, fecha, hora_inicio, hora_fin, codigo_silla, protocolo_quimioterapia
FROM tratamiento
WHERE estado = 'programado'
  AND fecha BETWEEN '2026-12-14' AND '2026-12-31'
ORDER BY fecha, hora_inicio;

-- 8. Estudios ambulatorios
SELECT id_estudio, descripcion, resultado
FROM estudio
WHERE id_hospitalizacion IS NULL;

-- 9. Las 5 masas de mayor tamaño
SELECT id_masa, localizacion, naturaleza, tamano_cm3
FROM masa
ORDER BY tamano_cm3 DESC
LIMIT 5;

-- 10. Cirugías programadas
SELECT id_cirugia, fecha, descripcion
FROM cirugia
WHERE realizada = 0
ORDER BY fecha;
