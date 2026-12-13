-- =====================================================================
-- 03 SQL BÁSICO · 03_consultas_basicas.sql
--
-- Qué hace: consultas básicas sobre UNA sola tabla:
-- SELECT con WHERE, ORDER BY, LIKE, BETWEEN, IN, IS NULL, LIMIT
-- y funciones simples. Cada una dice en qué parte de la app se usa.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- 1. Zonas de reposo disponibles (pantallas "Camas" y "Sillas")
SELECT codigo_zona, id_habitacion, trendelenburg
FROM zona_reposo
WHERE estado = 'disponible'
ORDER BY id_habitacion, codigo_zona;

-- 2. Buscar un paciente por cédula (buscador de la app)
SELECT cedula, nombres, apellidos, fecha_nacimiento, sexo
FROM persona
WHERE cedula = '52123456';

-- 3. Buscar personas por apellido (buscador por texto, LIKE)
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

-- 6. Estudios que aún no tienen resultado, del más antiguo al más nuevo
SELECT id_estudio, tipo, descripcion, fecha_solicitud
FROM estudio
WHERE estado = 'pendiente'
ORDER BY fecha_solicitud;

-- 7. Ciclos de quimioterapia programados en un rango de fechas (agenda)
SELECT id_ciclo, fecha, hora_inicio, hora_fin, codigo_silla, protocolo_quimioterapia
FROM tratamiento
WHERE estado = 'programado'
  AND fecha BETWEEN '2026-12-14' AND '2026-12-31'
ORDER BY fecha, hora_inicio;

-- 8. Estudios ambulatorios (los que no pertenecen a una hospitalización)
SELECT id_estudio, descripcion, resultado
FROM estudio
WHERE id_hospitalizacion IS NULL;

-- 9. Las 5 masas más grandes registradas
SELECT id_masa, localizacion, naturaleza, tamano_cm3
FROM masa
ORDER BY tamano_cm3 DESC
LIMIT 5;

-- 10. Cirugías programadas que todavía no se han realizado
SELECT id_cirugia, fecha, descripcion
FROM cirugia
WHERE realizada = 0
ORDER BY fecha;
