-- =====================================================================
-- 03 SQL Básico · DML de la aplicación
-- Sentencias INSERT, UPDATE, DELETE y CALL que ejecuta la aplicación.
-- En la aplicación los valores se envían como parámetros (?); aquí se
-- usan variables (@) para ejecutar la secuencia completa: registro,
-- hospitalización, atención, egreso y quimioterapia de un paciente.
--
--   INSERT: 3, 4, 6, 7, 8, 9, 16, 17
--   UPDATE: 11, 12, 15, 16, 19, 20
--   DELETE: 5, 10, 18, 21, 22
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- ---------------------------------------------------------------------
-- 1. Registrar paciente
-- ---------------------------------------------------------------------
CALL sp_registrar_paciente('1015432198', 'María Fernanda', 'López Guerrero', '1979-05-17',
                           'F', 'Sura', 'A+', '3216549870', @cedula);

-- ---------------------------------------------------------------------
-- 2. Registrar paciente sin identificar (NN)
-- ---------------------------------------------------------------------
CALL sp_registrar_paciente(NULL, NULL, NULL, NULL, 'F', NULL, NULL, NULL, @cedula_nn);

-- ---------------------------------------------------------------------
-- 3. Agregar teléfono
-- ---------------------------------------------------------------------
INSERT INTO persona_telefono (cedula, telefono)
VALUES (@cedula, '6012345678');

-- ---------------------------------------------------------------------
-- Hospitalizar
-- ---------------------------------------------------------------------
CALL sp_hospitalizar(@cedula, '901A', 'cirugia', 'Mastectomía parcial derecha',
                     'C50.9', '52333444', NULL, @id_hosp);

-- ---------------------------------------------------------------------
-- 4. Asignar médico
-- ---------------------------------------------------------------------
INSERT INTO medico_hospitalizacion (cedula_medico, id_hospitalizacion)
VALUES ('1019876543', @id_hosp);

-- ---------------------------------------------------------------------
-- 5. Quitar médico
-- ---------------------------------------------------------------------
DELETE FROM medico_hospitalizacion
 WHERE cedula_medico = '1019876543'
   AND id_hospitalizacion = @id_hosp;

-- ---------------------------------------------------------------------
-- 6. Agregar diagnóstico
-- ---------------------------------------------------------------------
INSERT INTO hospitalizacion_diagnostico (id_hospitalizacion, codigo_cie10)
VALUES (@id_hosp, 'R52.9');

-- ---------------------------------------------------------------------
-- 7. Registrar pendiente
-- ---------------------------------------------------------------------
SET @id_pendiente = (SELECT CONCAT('PEN-', LPAD(COALESCE(MAX(CAST(SUBSTRING(id_pendiente, 5) AS UNSIGNED)), 0) + 1, 3, '0'))
                     FROM pendiente);
INSERT INTO pendiente (id_pendiente, descripcion, fecha_registro, cumplido, id_hospitalizacion)
VALUES (@id_pendiente, 'Valoración preanestésica', CURDATE(), 0, @id_hosp);

-- ---------------------------------------------------------------------
-- 8. Registrar pendiente (registro duplicado)
-- ---------------------------------------------------------------------
SET @id_pendiente_dup = (SELECT CONCAT('PEN-', LPAD(COALESCE(MAX(CAST(SUBSTRING(id_pendiente, 5) AS UNSIGNED)), 0) + 1, 3, '0'))
                         FROM pendiente);
INSERT INTO pendiente (id_pendiente, descripcion, fecha_registro, cumplido, id_hospitalizacion)
VALUES (@id_pendiente_dup, 'Valoración preanestésica', CURDATE(), 0, @id_hosp);

-- ---------------------------------------------------------------------
-- 9. Solicitar estudio
-- ---------------------------------------------------------------------
SET @id_estudio = (SELECT CONCAT('EST-', LPAD(COALESCE(MAX(CAST(SUBSTRING(id_estudio, 5) AS UNSIGNED)), 0) + 1, 3, '0'))
                   FROM estudio);
INSERT INTO estudio (id_estudio, tipo, fecha_solicitud, descripcion, estado, cedula_paciente, id_hospitalizacion)
VALUES (@id_estudio, 'laboratorio', CURDATE(), 'Hemograma y tiempos de coagulación', 'pendiente', @cedula, @id_hosp);

-- ---------------------------------------------------------------------
-- 10. Eliminar pendiente duplicado
-- ---------------------------------------------------------------------
DELETE FROM pendiente
 WHERE id_pendiente = @id_pendiente_dup;

-- ---------------------------------------------------------------------
-- 11. Marcar pendiente cumplido
-- ---------------------------------------------------------------------
UPDATE pendiente
   SET cumplido = 1
 WHERE id_pendiente = @id_pendiente;

-- ---------------------------------------------------------------------
-- 12. Registrar resultado de estudio
-- ---------------------------------------------------------------------
UPDATE estudio
   SET estado = 'con_resultado',
       resultado = 'Hb 12.9 g/dL, plaquetas y tiempos de coagulación normales'
 WHERE id_estudio = @id_estudio;

-- ---------------------------------------------------------------------
-- 13. Trasladar paciente de cama
-- ---------------------------------------------------------------------
CALL sp_trasladar_paciente(@id_hosp, '803B');

-- ---------------------------------------------------------------------
-- 14. Dar egreso
-- ---------------------------------------------------------------------
CALL sp_dar_egreso(@id_hosp, NULL, 'casa', 'Estable, sin complicaciones', @id_egreso);

-- ---------------------------------------------------------------------
-- 15. Poner cama en mantenimiento
-- ---------------------------------------------------------------------
UPDATE zona_reposo
   SET estado = 'mantenimiento'
 WHERE codigo_zona = '901A'
   AND estado = 'disponible';

-- ---------------------------------------------------------------------
-- Programar ciclo de quimioterapia
-- ---------------------------------------------------------------------
CALL sp_programar_ciclo(@cedula, '80111222', '702-S1', 'C50.9',
                        '2026-12-22', '08:00', '12:00', 'adyuvante',
                        'AC (doxorrubicina + ciclofosfamida)', @id_ciclo);

-- ---------------------------------------------------------------------
-- 16. Registrar seguimiento post cita
-- ---------------------------------------------------------------------
UPDATE tratamiento SET estado = 'aplicado' WHERE id_ciclo = @id_ciclo;

SET @id_seguimiento = (SELECT CONCAT('SEG-', LPAD(COALESCE(MAX(CAST(SUBSTRING(id_seguimiento, 5) AS UNSIGNED)), 0) + 1, 3, '0'))
                       FROM seguimiento_post_cita);
INSERT INTO seguimiento_post_cita (id_seguimiento, fecha_salida, destino_salida, id_ciclo)
VALUES (@id_seguimiento, '2026-12-22', 'casa', @id_ciclo);

-- ---------------------------------------------------------------------
-- 17. Registrar síntomas
-- ---------------------------------------------------------------------
INSERT INTO seguimiento_sintoma (id_seguimiento, sintoma)
VALUES (@id_seguimiento, 'náuseas'),
       (@id_seguimiento, 'fatiga'),
       (@id_seguimiento, 'dolor');

-- ---------------------------------------------------------------------
-- 18. Eliminar síntoma mal registrado
-- ---------------------------------------------------------------------
DELETE FROM seguimiento_sintoma
 WHERE id_seguimiento = @id_seguimiento
   AND sintoma = 'dolor';

-- ---------------------------------------------------------------------
-- 19. Cancelar ciclo
-- ---------------------------------------------------------------------
CALL sp_programar_ciclo(@cedula, '80111222', '702-S1', 'C50.9',
                        '2027-01-12', '08:00', '12:00', 'adyuvante',
                        'AC (doxorrubicina + ciclofosfamida)', @id_ciclo_2);

UPDATE tratamiento
   SET estado = 'cancelado'
 WHERE id_ciclo = @id_ciclo_2;

-- ---------------------------------------------------------------------
-- 20. Actualizar datos del paciente
-- ---------------------------------------------------------------------
UPDATE paciente
   SET eps = 'Compensar'
 WHERE cedula = @cedula;

-- ---------------------------------------------------------------------
-- 21. Eliminar diagnóstico mal asignado
-- ---------------------------------------------------------------------
DELETE FROM hospitalizacion_diagnostico
 WHERE id_hospitalizacion = @id_hosp
   AND codigo_cie10 = 'R52.9';

-- ---------------------------------------------------------------------
-- 22. Eliminar teléfono
-- ---------------------------------------------------------------------
DELETE FROM persona_telefono
 WHERE cedula = @cedula
   AND telefono = '6012345678';
