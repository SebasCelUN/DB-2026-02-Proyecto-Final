-- =====================================================================
-- 03 SQL Básico · DML de la aplicación
-- Sentencias INSERT, UPDATE, DELETE y CALL que ejecuta la aplicación.
-- En la aplicación los valores se envían como parámetros (?); aquí se
-- usan variables (@) para ejecutar la secuencia completa: registro,
-- hospitalización, atención y egreso de un paciente.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- ---------------------------------------------------------------------
-- 1. Registrar paciente
-- ---------------------------------------------------------------------
SET @cedula   = '1015432198';
SET @nombres  = 'María Fernanda';
SET @apellidos= 'López Guerrero';
SET @nac      = '1979-05-17';
SET @sexo     = 'F';
SET @eps      = 'Sura';
SET @sangre   = 'A+';
SET @telefono = '3216549870';

START TRANSACTION;
INSERT INTO persona (cedula, nombres, apellidos, fecha_nacimiento, sexo)
VALUES (@cedula, @nombres, @apellidos, @nac, @sexo);

INSERT INTO paciente (cedula, eps, tipo_sangre)
VALUES (@cedula, @eps, @sangre);

INSERT INTO persona_telefono (cedula, telefono)
VALUES (@cedula, @telefono);
COMMIT;

-- ---------------------------------------------------------------------
-- 2. Registrar paciente sin identificar (NN)
-- ---------------------------------------------------------------------
START TRANSACTION;
INSERT INTO persona (cedula, sexo) VALUES (NULL, 'F');
SET @cedula_nn = (SELECT MAX(cedula) FROM persona WHERE cedula LIKE 'NN-%');
INSERT INTO paciente (cedula) VALUES (@cedula_nn);
COMMIT;

-- ---------------------------------------------------------------------
-- 3. Hospitalizar
-- ---------------------------------------------------------------------
CALL sp_hospitalizar(@cedula, '901A', 'cirugia', 'Mastectomía parcial derecha',
                     'C50.9', '52333444', NULL, @id_hosp);
SELECT @id_hosp AS hospitalizacion_creada;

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
-- 8. Solicitar estudio
-- ---------------------------------------------------------------------
SET @id_estudio = (SELECT CONCAT('EST-', LPAD(COALESCE(MAX(CAST(SUBSTRING(id_estudio, 5) AS UNSIGNED)), 0) + 1, 3, '0'))
                   FROM estudio);
INSERT INTO estudio (id_estudio, tipo, fecha_solicitud, descripcion, estado, cedula_paciente, id_hospitalizacion)
VALUES (@id_estudio, 'laboratorio', CURDATE(), 'Hemograma y tiempos de coagulación', 'pendiente', @cedula, @id_hosp);

-- ---------------------------------------------------------------------
-- Egreso con pendientes abiertos: rechazado por RN5.
-- ---------------------------------------------------------------------
-- CALL sp_dar_egreso(@id_hosp, NULL, 'casa', 'Estable', @id_egreso);

-- ---------------------------------------------------------------------
-- 9. Marcar pendiente cumplido
-- ---------------------------------------------------------------------
UPDATE pendiente
   SET cumplido = 1
 WHERE id_pendiente = @id_pendiente;

-- ---------------------------------------------------------------------
-- 10. Registrar resultado de estudio
-- ---------------------------------------------------------------------
UPDATE estudio
   SET estado = 'con_resultado',
       resultado = 'Hb 12.9 g/dL, plaquetas y tiempos de coagulación normales'
 WHERE id_estudio = @id_estudio;

-- ---------------------------------------------------------------------
-- 11. Dar egreso
-- ---------------------------------------------------------------------
CALL sp_dar_egreso(@id_hosp, NULL, 'casa', 'Estable, sin complicaciones', @id_egreso);
SELECT @id_egreso AS egreso_creado;

-- ---------------------------------------------------------------------
-- 12. Programar ciclo de quimioterapia
-- ---------------------------------------------------------------------
SET @id_ciclo = (SELECT CONCAT('CIC-', LPAD(COALESCE(MAX(CAST(SUBSTRING(id_ciclo, 5) AS UNSIGNED)), 0) + 1, 3, '0'))
                 FROM tratamiento);
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, tipo_ciclo, protocolo_quimioterapia, estado,
                         cedula_paciente, cedula_medico, codigo_silla, codigo_cie10)
VALUES (@id_ciclo, '2026-12-22', '08:00', '12:00', 'adyuvante', 'AC (doxorrubicina + ciclofosfamida)', 'programado',
        @cedula, '80111222', '702-S1', 'C50.9');

-- ---------------------------------------------------------------------
-- 13. Cancelar ciclo
-- ---------------------------------------------------------------------
UPDATE tratamiento
   SET estado = 'cancelado'
 WHERE id_ciclo = @id_ciclo;

-- ---------------------------------------------------------------------
-- 14. Poner cama en mantenimiento
-- ---------------------------------------------------------------------
UPDATE zona_reposo
   SET estado = 'mantenimiento'
 WHERE codigo_zona = '901A'
   AND estado = 'disponible';

-- ---------------------------------------------------------------------
-- 15. Eliminar teléfono
-- ---------------------------------------------------------------------
DELETE FROM persona_telefono
 WHERE cedula = @cedula
   AND telefono = @telefono;
