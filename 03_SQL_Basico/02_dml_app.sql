-- =====================================================================
-- 03 SQL BÁSICO · 02_dml_app.sql
--
-- Qué hace: reúne el SQL REAL que ejecuta la aplicación en cada acción
-- (DML: INSERT, UPDATE, DELETE, y CALL a procedimientos).
--
-- En el código de la app los valores llegan como parámetros "?":
--     INSERT INTO pendiente (...) VALUES (?, ?, ?, 0, ?);
-- Los datos del formulario se envían APARTE de la sentencia, lo que
-- evita la inyección SQL. Aquí, para poder ejecutarlo en Workbench, esos
-- "?" se reemplazan por variables (@...), con la misma sentencia.
--
-- Este archivo es una DEMOSTRACIÓN que cuenta una historia completa con
-- un paciente nuevo: registro -> hospitalización -> atención -> egreso.
-- Se puede ejecutar completo sobre la base recién instalada.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- ---------------------------------------------------------------------
-- Acción 1 · Registrar paciente  (pantalla "Pacientes" -> botón "Nuevo")
-- INSERT en persona, paciente y persona_telefono, en una transacción.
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
-- Acción 2 · Registrar paciente sin identificar (NN)
-- Se envía sin cédula: el trigger trg_persona_nn genera NN-0002.
-- ---------------------------------------------------------------------
START TRANSACTION;
INSERT INTO persona (cedula, sexo) VALUES (NULL, 'F');
SET @cedula_nn = (SELECT MAX(cedula) FROM persona WHERE cedula LIKE 'NN-%');
INSERT INTO paciente (cedula) VALUES (@cedula_nn);
COMMIT;

-- ---------------------------------------------------------------------
-- Acción 3 · Hospitalizar  (pantalla "Camas" -> botón "Hospitalizar")
-- Un CALL al procedimiento: inserta la hospitalización, su diagnóstico
-- y su médico, y marca la cama ocupada. Los triggers revisan RN2 y RN3.
-- ---------------------------------------------------------------------
CALL sp_hospitalizar(@cedula, '901A', 'cirugia', 'Mastectomía parcial derecha',
                     'C50.9', '52333444', NULL, @id_hosp);
SELECT @id_hosp AS hospitalizacion_creada;

-- ---------------------------------------------------------------------
-- Acción 4 · Asignar otro médico  (detalle de hospitalización -> "Agregar médico")
-- ---------------------------------------------------------------------
INSERT INTO medico_hospitalizacion (cedula_medico, id_hospitalizacion)
VALUES ('1019876543', @id_hosp);

-- ---------------------------------------------------------------------
-- Acción 5 · Quitar un médico  (detalle de hospitalización -> "Quitar")
-- DML: DELETE
-- ---------------------------------------------------------------------
DELETE FROM medico_hospitalizacion
 WHERE cedula_medico = '1019876543'
   AND id_hospitalizacion = @id_hosp;

-- ---------------------------------------------------------------------
-- Acción 6 · Agregar diagnóstico  (detalle -> "Agregar diagnóstico")
-- ---------------------------------------------------------------------
INSERT INTO hospitalizacion_diagnostico (id_hospitalizacion, codigo_cie10)
VALUES (@id_hosp, 'R52.9');

-- ---------------------------------------------------------------------
-- Acción 7 · Registrar un pendiente  (detalle -> "Nuevo pendiente")
-- El id se genera con el siguiente número disponible.
-- ---------------------------------------------------------------------
SET @id_pendiente = (SELECT CONCAT('PEN-', LPAD(COALESCE(MAX(CAST(SUBSTRING(id_pendiente, 5) AS UNSIGNED)), 0) + 1, 3, '0'))
                     FROM pendiente);
INSERT INTO pendiente (id_pendiente, descripcion, fecha_registro, cumplido, id_hospitalizacion)
VALUES (@id_pendiente, 'Valoración preanestésica', CURDATE(), 0, @id_hosp);

-- ---------------------------------------------------------------------
-- Acción 8 · Solicitar un estudio  (detalle -> "Solicitar estudio")
-- ---------------------------------------------------------------------
SET @id_estudio = (SELECT CONCAT('EST-', LPAD(COALESCE(MAX(CAST(SUBSTRING(id_estudio, 5) AS UNSIGNED)), 0) + 1, 3, '0'))
                   FROM estudio);
INSERT INTO estudio (id_estudio, tipo, fecha_solicitud, descripcion, estado, cedula_paciente, id_hospitalizacion)
VALUES (@id_estudio, 'laboratorio', CURDATE(), 'Hemograma y tiempos de coagulación', 'pendiente', @cedula, @id_hosp);

-- ---------------------------------------------------------------------
-- Intento de egreso ANTES de tiempo: sp_dar_egreso lo rechaza (RN5)
-- con el mensaje "RN5: no se puede dar egreso. Pendientes sin cumplir: 1,
-- estudios sin resultado: 1, cirugías sin realizar: 0."
-- (Comentado para que el archivo se pueda ejecutar completo.)
-- ---------------------------------------------------------------------
-- CALL sp_dar_egreso(@id_hosp, NULL, 'casa', 'Estable', @id_egreso);

-- ---------------------------------------------------------------------
-- Acción 9 · Marcar pendiente cumplido  (lista de pendientes -> casilla)
-- DML: UPDATE
-- ---------------------------------------------------------------------
UPDATE pendiente
   SET cumplido = 1
 WHERE id_pendiente = @id_pendiente;

-- ---------------------------------------------------------------------
-- Acción 10 · Registrar resultado de un estudio  (estudios -> "Resultado")
-- El CHECK chk_estudio_resultado exige el texto si queda "con_resultado".
-- ---------------------------------------------------------------------
UPDATE estudio
   SET estado = 'con_resultado',
       resultado = 'Hb 12.9 g/dL, plaquetas y tiempos de coagulación normales'
 WHERE id_estudio = @id_estudio;

-- ---------------------------------------------------------------------
-- Acción 11 · Dar egreso  (detalle -> botón "Dar egreso")
-- Ahora sí: no quedan bloqueos. El procedimiento crea el egreso, cierra
-- la hospitalización y deja la cama disponible.
-- ---------------------------------------------------------------------
CALL sp_dar_egreso(@id_hosp, NULL, 'casa', 'Estable, sin complicaciones', @id_egreso);
SELECT @id_egreso AS egreso_creado;

-- ---------------------------------------------------------------------
-- Acción 12 · Programar ciclo de quimioterapia  (pantalla "Sillas" -> "Programar")
-- El trigger revisa RN1 (cruces de horario) y RN3 (mantenimiento).
-- ---------------------------------------------------------------------
SET @id_ciclo = (SELECT CONCAT('CIC-', LPAD(COALESCE(MAX(CAST(SUBSTRING(id_ciclo, 5) AS UNSIGNED)), 0) + 1, 3, '0'))
                 FROM tratamiento);
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, tipo_ciclo, protocolo_quimioterapia, estado,
                         cedula_paciente, cedula_medico, codigo_silla, codigo_cie10)
VALUES (@id_ciclo, '2026-12-22', '08:00', '12:00', 'adyuvante', 'AC (doxorrubicina + ciclofosfamida)', 'programado',
        @cedula, '80111222', '702-S1', 'C50.9');

-- ---------------------------------------------------------------------
-- Acción 13 · Cancelar un ciclo  (pantalla "Sillas" -> "Cancelar")
-- ---------------------------------------------------------------------
UPDATE tratamiento
   SET estado = 'cancelado'
 WHERE id_ciclo = @id_ciclo;

-- ---------------------------------------------------------------------
-- Acción 14 · Poner una cama en mantenimiento  (pantalla "Camas")
-- Solo se permite si está disponible.
-- ---------------------------------------------------------------------
UPDATE zona_reposo
   SET estado = 'mantenimiento'
 WHERE codigo_zona = '901A'
   AND estado = 'disponible';

-- ---------------------------------------------------------------------
-- Acción 15 · Borrar un teléfono mal escrito  (ficha del paciente)
-- DML: DELETE
-- ---------------------------------------------------------------------
DELETE FROM persona_telefono
 WHERE cedula = @cedula
   AND telefono = @telefono;
