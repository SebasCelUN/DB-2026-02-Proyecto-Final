-- ================================================================
-- 03 SQL Básico · Consultas básicas
-- SELECT sobre una tabla con WHERE, ORDER BY, LIKE, BETWEEN, IS NULL
-- y LIMIT.

SET NAMES utf8mb4;  

USE `hospital`;
-- 1. Zonas de reposo disponibles
select codigo_zona,id_habitacion, trendelenburg from zona_reposo
  WHERE estado = 'disponible' ORDER BY id_habitacion,codigo_zona;

-- 2. Persona por cédula
SELECT cedula, nombres, apellidos, fecha_nacimiento, sexo FROM persona WHERE cedula = '52123456'; 
-- 3. Personas por apellido
SELECT cedula, nombres, apellidos FROM persona WHERE apellidos LIKE 'Ca%' ORDER BY apellidos, nombres;
-- 4. Pacientes sin identificar (NN)
select cedula, nombres, apellidos FROM persona where
	cedula like 'NN-%';

-- 5. Médicos especialistas ordenados por especialidad
select cedula, registro_medico, especialidad from medico where
  cargo = 'especialista' order by especialidad;  

-- 6. Estudios sin resultado
SELECT id_estudio,tipo, descripcion, fecha_solicitud from estudio
   where estado = 'pendiente' ORDER BY fecha_solicitud;

-- 7. Ciclos programados en un rango de fechas
select id_ciclo, fecha, hora_inicio,
        hora_fin, codigo_silla,
	protocolo_quimioterapia from tratamiento where estado = 'programado' and
  fecha between '2026-12-14' and
    '2026-12-31' order by fecha, hora_inicio;

-- 8. Estudios ambulatorios
SELECT id_estudio, descripcion, resultado from
      estudio WHERE id_hospitalizacion is
  null;


-- 9. Las 5 masas de mayor tamaño
SELECT id_masa, localizacion, naturaleza, tamano_cm3 from masa order by tamano_cm3 DESC limit 5;
-- 10. Cirugías programadas
SELECT id_cirugia,fecha, descripcion FROM cirugia WHERE realizada = 0 ORDER BY fecha;
