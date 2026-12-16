-- ==========================================================
-- 06 Admon · Pruebas de permisos
-- Cada bloque se ejecuta conectado con el usuario indicado.
-- Credenciales en roles_usuarios_permisos.sql.
-- =====================================================================

USE `hospital`;

-- dra_ruiz · rol_medico_residente
-- -----------------------------------------------------------------------
-- PASA: consulta del censo.
SELECT num_registro, paciente, puede_egresar FROM vista_censo;
-- PASA: actualización de pendientes.
update pendiente set cumplido = 1  
WHERE id_pendiente = 'PEN-010';
update pendiente set cumplido = 0 where id_pendiente = 'PEN-010';

-- FALLA: eliminación de pendientes.
-- ERROR 1142 DELETE command denied ... for table 'pendiente'
delete from pendiente where id_pendiente = 'PEN-010';

-- FALLA: egreso.
-- ERROR 1370 execute command denied ... for routine 'hospital.sp_dar_egreso'
CALL sp_dar_egreso('HOS-0007', null, 'casa', 'Estable', @e);

-- FALLA: orden de quimioterapia.
-- ERROR 1142 INSERT command denied ... for table 'tratamiento'
insert into tratamiento (id_ciclo, fecha, hora_inicio,
   hora_fin,cedula_paciente, cedula_medico,
 codigo_silla, codigo_cie10) VALUES ('CIC-R01','2026-12-20', '08:00', '10:00',
        '52123456', '1020304050', '702-S1', 'C50.9');
-- FALLA: programación de ciclo mediante procedimiento.
-- ERROR 1370 execute command denied ... for routine 'hospital.sp_programar_ciclo'
CALL sp_programar_ciclo('52123456','1020304050','702-S1', 'C50.9', '2026-12-22', '08:00',
      '12:00','adyuvante',
'Paclitaxel semanal', @c);

-- FALLA: INSERT directo en egreso.
-- ERROR 1142 INSERT command denied ... for table 'egreso'
INSERT INTO egreso (id_egreso, fecha_egreso, destino, id_hospitalizacion) VALUES ('EGR-R01',
      CURDATE(), 'casa', 'HOS-0007');

-- dr_gomez · rol_medico_especialista
-- --------------------------------------------------------------
-- Permiso concedido; la regla RN5 rechaza el egreso.
-- ERROR 1644 RN5: no se puede dar egreso. Pendientes sin cumplir: 2, ...
CALL sp_dar_egreso('HOS-0005',NULL,'casa', 'Estable',@e);


-- PASA: orden de quimioterapia.
insert into tratamiento (id_ciclo, fecha, hora_inicio,
	hora_fin, estado, cedula_paciente, cedula_medico, codigo_silla, codigo_cie10) values
      ('CIC-E01', '2026-12-21', '08:00', '10:00',
  'programado', '52123456', '80111222',
 '702-S1', 'C50.9');
-- Reversión (como administrador): DELETE FROM tratamiento WHERE id_ciclo = 'CIC-E01';

-- FALLA: retiro de médicos de una hospitalización.
-- ERROR 1142 DELETE command denied ... for table 'medico_hospitalizacion'
delete from medico_hospitalizacion where
id_hospitalizacion = 'HOS-0012';

-- --------------------------------------------------------------
-- coord_oncologia · rol_coordinador_medico
-- --------------------------------------------------
-- PASA: asignación y retiro de médico.
INSERT INTO medico_hospitalizacion
	(cedula_medico,id_hospitalizacion) VALUES
  ('51777888','HOS-0010');
delete from medico_hospitalizacion where
    cedula_medico = '51777888' and
        id_hospitalizacion = 'HOS-0010';
-- PASA: cambio de estado de una cama.
UPDATE zona_reposo SET estado='mantenimiento' WHERE codigo_zona='901A';
UPDATE zona_reposo SET estado = 'disponible' WHERE codigo_zona = '901A';

-- ------------------------------------------------------------
-- enf_martinez · rol_enfermeria
-- PASA: pendiente cumplido.
UPDATE pendiente SET cumplido = 1 where id_pendiente = 'PEN-016';
UPDATE pendiente SET cumplido = 0 WHERE id_pendiente =   
   'PEN-016';   

-- FALLA: cambio de habitación de una cama (permiso solo sobre la columna estado).
-- ERROR 1143 UPDATE command denied ... for column 'id_habitacion'
update zona_reposo set id_habitacion='701' where codigo_zona = '901A';

-- FALLA: consulta de masas.
-- ERROR 1142 SELECT command denied ... for table 'masa'
select * from masa;

-- ---------------------------------
-- admisiones_1 · rol_admisiones
-- -----------------------------------------------------------------------
-- PASA: ocupación de camas.
SELECT codigo_zona, estado, paciente FROM vista_ocupacion WHERE
   tipo='cama';

-- FALLA: resultados de estudios.
-- ERROR 1142 SELECT command denied ... for table 'estudio'
SELECT descripcion, resultado FROM estudio;

-- FALLA: censo clínico.
-- ERROR 1142 SELECT command denied ... for table 'vista_censo'
SELECT * FROM vista_censo;

-- auditor_eps · rol_auditor
-- PASA: lectura.
SELECT COUNT(*) AS egresos FROM egreso;

-- FALLA: modificación.
-- ERROR 1142 UPDATE command denied ... for table 'pendiente'
UPDATE pendiente set cumplido = 1 where id_pendiente='PEN-006'; 
