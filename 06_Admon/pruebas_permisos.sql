-- =====================================================================
-- 06 ADMON · pruebas_permisos.sql
--
-- Qué hace: demuestra que cada rol puede hacer lo suyo y NADA MÁS.
--
-- Cómo usarlo: cada bloque se ejecuta CONECTADO COMO ESE USUARIO.
--   * En Workbench: crear una conexión nueva con ese usuario y contraseña
--     (Database -> Manage Connections -> New), abrirla y pegar el bloque.
--   * En la terminal:  mysql -u dra_ruiz -p hospital
--
-- Usuarios y contraseñas de demostración: ver roles_usuarios_permisos.sql.
-- Para ver los permisos de cualquiera (como root):
--   SHOW GRANTS FOR 'dra_ruiz'@'localhost' USING 'rol_medico_residente';
-- =====================================================================

USE `hospital`;

-- ---------------------------------------------------------------------
-- dra_ruiz · rol_medico_residente
-- ---------------------------------------------------------------------
-- PASA: puede consultar el censo.
SELECT num_registro, paciente, puede_egresar FROM vista_censo;

-- PASA: puede actualizar pendientes (aquí se marca y se desmarca).
UPDATE pendiente SET cumplido = 1 WHERE id_pendiente = 'PEN-010';
UPDATE pendiente SET cumplido = 0 WHERE id_pendiente = 'PEN-010';

-- FALLA: no puede borrar pendientes (el registro clínico no se borra).
-- ERROR 1142 DELETE command denied ... for table 'pendiente'
DELETE FROM pendiente WHERE id_pendiente = 'PEN-010';

-- FALLA: no puede dar egreso.
-- ERROR 1370 execute command denied ... for routine 'hospital.sp_dar_egreso'
CALL sp_dar_egreso('HOS-0007', NULL, 'casa', 'Estable', @e);

-- FALLA: no puede ordenar quimioterapia.
-- ERROR 1142 INSERT command denied ... for table 'tratamiento'
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, cedula_paciente, cedula_medico, codigo_silla, codigo_cie10)
VALUES ('CIC-R01', '2026-12-20', '08:00', '10:00', '52123456', '1020304050', '702-S1', 'C50.9');

-- FALLA: tampoco puede saltarse el procedimiento escribiendo en egreso.
-- ERROR 1142 INSERT command denied ... for table 'egreso'
INSERT INTO egreso (id_egreso, fecha_egreso, destino, id_hospitalizacion)
VALUES ('EGR-R01', CURDATE(), 'casa', 'HOS-0007');

-- ---------------------------------------------------------------------
-- dr_gomez · rol_medico_especialista (hereda todo lo del residente)
-- ---------------------------------------------------------------------
-- PASA el permiso, pero la regla RN5 lo detiene (la base protege el dato
-- aunque el usuario tenga permiso).
-- ERROR 1644 RN5: no se puede dar egreso. Pendientes sin cumplir: 2, ...
CALL sp_dar_egreso('HOS-0005', NULL, 'casa', 'Estable', @e);

-- PASA: sí puede ordenar quimioterapia.
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, estado, cedula_paciente, cedula_medico, codigo_silla, codigo_cie10)
VALUES ('CIC-E01', '2026-12-21', '08:00', '10:00', 'programado', '52123456', '80111222', '702-S1', 'C50.9');
-- (Para dejar la base como estaba, como root: DELETE FROM tratamiento WHERE id_ciclo = 'CIC-E01';)

-- FALLA: no puede quitar médicos de una hospitalización (eso es del coordinador).
-- ERROR 1142 DELETE command denied ... for table 'medico_hospitalizacion'
DELETE FROM medico_hospitalizacion WHERE id_hospitalizacion = 'HOS-0012';

-- ---------------------------------------------------------------------
-- coord_oncologia · rol_coordinador_medico (hereda al especialista)
-- ---------------------------------------------------------------------
-- PASA: asigna un médico a una hospitalización.
INSERT INTO medico_hospitalizacion (cedula_medico, id_hospitalizacion) VALUES ('51777888', 'HOS-0010');
-- PASA: y lo quita.
DELETE FROM medico_hospitalizacion WHERE cedula_medico = '51777888' AND id_hospitalizacion = 'HOS-0010';
-- PASA: cambia el estado de una cama (permiso solo sobre la columna estado).
UPDATE zona_reposo SET estado = 'mantenimiento' WHERE codigo_zona = '901A';
UPDATE zona_reposo SET estado = 'disponible'    WHERE codigo_zona = '901A';

-- ---------------------------------------------------------------------
-- enf_martinez · rol_enfermeria
-- ---------------------------------------------------------------------
-- PASA: marca un pendiente como cumplido.
UPDATE pendiente SET cumplido = 1 WHERE id_pendiente = 'PEN-016';
UPDATE pendiente SET cumplido = 0 WHERE id_pendiente = 'PEN-016';

-- FALLA: puede cambiar el estado de una cama, pero NO moverla de habitación.
-- ERROR 1143 UPDATE command denied ... for column 'id_habitacion'
UPDATE zona_reposo SET id_habitacion = '701' WHERE codigo_zona = '901A';

-- FALLA: no ve las masas (información que no necesita).
-- ERROR 1142 SELECT command denied ... for table 'masa'
SELECT * FROM masa;

-- ---------------------------------------------------------------------
-- admisiones_1 · rol_admisiones
-- ---------------------------------------------------------------------
-- PASA: ve la ocupación de camas sin datos clínicos.
SELECT codigo_zona, estado, paciente FROM vista_ocupacion WHERE tipo = 'cama';

-- FALLA: no ve resultados de estudios (historia clínica reservada).
-- ERROR 1142 SELECT command denied ... for table 'estudio'
SELECT descripcion, resultado FROM estudio;

-- FALLA: no ve el censo clínico (diagnósticos).
-- ERROR 1142 SELECT command denied ... for table 'vista_censo'
SELECT * FROM vista_censo;

-- ---------------------------------------------------------------------
-- auditor_eps · rol_auditor
-- ---------------------------------------------------------------------
-- PASA: lee todo.
SELECT COUNT(*) AS egresos FROM egreso;

-- FALLA: no puede modificar nada.
-- ERROR 1142 UPDATE command denied ... for table 'pendiente'
UPDATE pendiente SET cumplido = 1 WHERE id_pendiente = 'PEN-006';
