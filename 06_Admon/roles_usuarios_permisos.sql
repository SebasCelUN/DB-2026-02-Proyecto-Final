-- ================================================================
-- 06 Admon · Roles, usuarios y permisos
--
--   rol_admin_plataforma      Administración de la plataforma: todos los permisos.
--   rol_coordinador_medico    Jefe del servicio: hereda rol_medico_especialista,
--                             asigna médicos, traslada pacientes y gestiona
--                             camas y sillas.
--   rol_medico_especialista   Hereda rol_medico_residente, ordena quimioterapia,
--                             corrige diagnósticos y da egresos.
--   rol_medico_residente      Registra la atención clínica.
--   rol_enfermeria            Pendientes, aplicación de ciclos, seguimiento post
--                             cita y estado de zonas.
--   rol_admisiones            Registro de pacientes, hospitalización y traslados,
--                             sin acceso a información clínica.
--   rol_auditor               Solo lectura.
--
-- El egreso solo se registra mediante sp_dar_egreso (GRANT EXECUTE);
-- ningún rol clínico tiene INSERT sobre la tabla egreso.
-- ==============================================

SET NAMES utf8mb4;  

USE `hospital`;
-- ------------------------------------------------------------------
-- 0. Eliminación previa
-- ---------------------------------------------------------------------
drop USER if EXISTS 'admin_ti'@'localhost',
'coord_oncologia'@'localhost','dr_gomez'@'localhost', 'dra_ruiz'@'localhost', 'enf_martinez'@'localhost',
 'admisiones_1'@'localhost','auditor_eps'@'localhost',
	'dr_rotante'@'localhost'; 

DROP ROLE IF EXISTS 'rol_admin_plataforma', 'rol_coordinador_medico', 'rol_medico_especialista',  
    'rol_medico_residente', 'rol_enfermeria','rol_admisiones','rol_auditor';
-- 1. Roles
create ROLE 'rol_admin_plataforma', 'rol_coordinador_medico', 'rol_medico_especialista',
   'rol_medico_residente', 'rol_enfermeria', 'rol_admisiones', 'rol_auditor';

-- -------------------------------------------------------------------
-- 2. Permisos de cada rol

-- 2.1 Administrador de la plataforma
grant ALL PRIVILEGES on hospital.* to 'rol_admin_plataforma' WITH grant OPTION;

-- 2.2 Auditor
grant select ON hospital.* to 'rol_auditor';

-- 2.3 Médico residente
GRANT SELECT ON hospital.* TO
   'rol_medico_residente';
GRANT INSERT on hospital.hospitalizacion_diagnostico to 'rol_medico_residente';
GRANT INSERT, UPDATE ON hospital.cirugia TO 'rol_medico_residente';

GRANT INSERT ON hospital.cirugia_procedimiento TO 'rol_medico_residente';   
grant INSERT ON hospital.cirugia_masa to 'rol_medico_residente';

GRANT INSERT ON hospital.medico_cirugia TO 'rol_medico_residente';
GRANT INSERT,UPDATE ON hospital.complicacion TO 'rol_medico_residente';
GRANT INSERT on hospital.complicacion_estudio to 'rol_medico_residente';
GRANT INSERT, update ON hospital.estudio TO 'rol_medico_residente';
grant INSERT on
   hospital.estudio_masa to 'rol_medico_residente';
GRANT INSERT, UPDATE ON hospital.masa TO 'rol_medico_residente';
grant INSERT, update on hospital.pendiente to 'rol_medico_residente';
GRANT EXECUTE ON PROCEDURE hospital.sp_hospitalizar TO 'rol_medico_residente';  
grant EXECUTE on FUNCTION hospital.fn_edad to
   'rol_medico_residente';

grant EXECUTE on FUNCTION hospital.fn_dias_estancia
to 'rol_medico_residente';
GRANT EXECUTE ON FUNCTION hospital.fn_dias_desde_inicio TO 'rol_medico_residente';
grant EXECUTE on FUNCTION hospital.fn_nombre_completo to   
    'rol_medico_residente';

GRANT EXECUTE ON FUNCTION hospital.fn_ubicacion TO
'rol_medico_residente';  
grant EXECUTE on FUNCTION hospital.fn_bloqueos_egreso to 'rol_medico_residente';
-- 2.4 Médico especialista (hereda residente)
GRANT 'rol_medico_residente' TO 'rol_medico_especialista';
GRANT INSERT, UPDATE on hospital.tratamiento to 'rol_medico_especialista';
GRANT DELETE ON hospital.hospitalizacion_diagnostico TO 'rol_medico_especialista';
grant EXECUTE on PROCEDURE hospital.sp_dar_egreso TO 'rol_medico_especialista';
GRANT EXECUTE ON PROCEDURE
      hospital.sp_programar_ciclo TO 'rol_medico_especialista';


-- 2.5 Coordinador médico (hereda especialista)
grant 'rol_medico_especialista' to 'rol_coordinador_medico';
grant INSERT, DELETE ON hospital.medico_hospitalizacion TO 'rol_coordinador_medico';
GRANT DELETE ON hospital.medico_cirugia TO 'rol_coordinador_medico';
grant DELETE on hospital.pendiente to 'rol_coordinador_medico';
GRANT UPDATE (estado) ON hospital.zona_reposo TO 'rol_coordinador_medico';  
grant EXECUTE on PROCEDURE hospital.sp_trasladar_paciente to
  'rol_coordinador_medico';

-- 2.6 Enfermería
GRANT select ON hospital.vista_censo to 'rol_enfermeria';
GRANT SELECT ON hospital.vista_ocupacion TO
   'rol_enfermeria';
GRANT SELECT ON
	hospital.vista_agenda_quimio TO 'rol_enfermeria';
GRANT SELECT ON hospital.vista_alertas_egreso TO 'rol_enfermeria';
GRANT select on hospital.persona TO 'rol_enfermeria';
GRANT SELECT ON hospital.paciente TO 'rol_enfermeria';
grant select on hospital.hospitalizacion to 'rol_enfermeria';
GRANT select on hospital.hospitalizacion_diagnostico to 'rol_enfermeria'; 
grant select on hospital.diagnostico TO 'rol_enfermeria';
grant select ON hospital.estudio TO 'rol_enfermeria';
grant select on hospital.tratamiento to 'rol_enfermeria';
grant select on hospital.zona_reposo to
    'rol_enfermeria';
GRANT SELECT ON hospital.cama TO 'rol_enfermeria';

GRANT SELECT ON hospital.silla TO 'rol_enfermeria';
GRANT SELECT ON hospital.habitacion TO 'rol_enfermeria';

grant select, INSERT,update on hospital.pendiente to 'rol_enfermeria';
GRANT select, INSERT, update on hospital.seguimiento_post_cita to 
        'rol_enfermeria';
grant SELECT, INSERT, DELETE on hospital.seguimiento_sintoma to 'rol_enfermeria';
grant update (estado) on hospital.zona_reposo to 'rol_enfermeria';
GRANT UPDATE (estado) ON hospital.tratamiento TO
  'rol_enfermeria';
-- 2.7 Admisiones
GRANT SELECT,INSERT,UPDATE ON hospital.persona TO 'rol_admisiones';
GRANT SELECT, INSERT, UPDATE ON hospital.paciente TO 'rol_admisiones';
grant select, INSERT, DELETE on  
   hospital.persona_telefono to 'rol_admisiones';
grant select ON hospital.vista_ocupacion TO 'rol_admisiones';
grant select on hospital.zona_reposo to 'rol_admisiones';
grant SELECT on hospital.cama to 'rol_admisiones';
GRANT SELECT ON hospital.habitacion TO 'rol_admisiones';
grant select on hospital.diagnostico to 'rol_admisiones';

GRANT select ON hospital.medico TO 'rol_admisiones';
grant EXECUTE ON PROCEDURE hospital.sp_hospitalizar TO 'rol_admisiones';
grant EXECUTE ON PROCEDURE
hospital.sp_registrar_paciente to
   'rol_admisiones';  
grant EXECUTE on PROCEDURE hospital.sp_trasladar_paciente to 'rol_admisiones';
-- 3. Usuarios
-- -------------------------------------------------------------
CREATE USER 'admin_ti'@'localhost' IDENTIFIED BY 'Admin#Clinica2026';   
CREATE USER 'coord_oncologia'@'localhost' IDENTIFIED BY 'Coord#Clinica2026';
CREATE USER 'dr_gomez'@'localhost' IDENTIFIED BY
'Espec#Clinica2026';
create USER 'dra_ruiz'@'localhost' IDENTIFIED BY 'Resid#Clinica2026';
create USER 'enf_martinez'@'localhost' IDENTIFIED BY
  'Enfer#Clinica2026';
CREATE USER 'admisiones_1'@'localhost' IDENTIFIED BY 'Admis#Clinica2026';
CREATE USER 'auditor_eps'@'localhost' IDENTIFIED BY 'Audit#Clinica2026';
grant 'rol_admin_plataforma' to 'admin_ti'@'localhost';
grant 'rol_coordinador_medico' to 'coord_oncologia'@'localhost';   
GRANT 'rol_medico_especialista' TO 'dr_gomez'@'localhost';
GRANT 'rol_medico_residente' TO 'dra_ruiz'@'localhost';
grant 'rol_enfermeria' to
      'enf_martinez'@'localhost';

grant 'rol_admisiones' to
    'admisiones_1'@'localhost';
grant 'rol_auditor' to 'auditor_eps'@'localhost';   

set DEFAULT ROLE ALL TO 'admin_ti'@'localhost',
   'coord_oncologia'@'localhost',
      'dr_gomez'@'localhost','dra_ruiz'@'localhost', 'enf_martinez'@'localhost', 'admisiones_1'@'localhost',
        'auditor_eps'@'localhost';

-- 4. Retiro de un usuario al terminar su rotación (REVOKE)
-- ---------------------------------------------------------
CREATE USER
 'dr_rotante'@'localhost' IDENTIFIED BY 'Rotan#Clinica2026';
GRANT 'rol_medico_residente' TO
'dr_rotante'@'localhost';

REVOKE 'rol_medico_residente' from 'dr_rotante'@'localhost';
alter USER 'dr_rotante'@'localhost' ACCOUNT LOCK;
drop USER 'dr_rotante'@'localhost';

-- Retiro de un permiso específico a un rol (referencia):
--   REVOKE DELETE ON hospital.seguimiento_sintoma FROM 'rol_enfermeria';

-- -----------------------------------------------
-- 5. Consulta de permisos (referencia)
-- ---------------------------------------------------------------
-- SHOW GRANTS FOR 'rol_medico_especialista';
-- SHOW GRANTS FOR 'dr_gomez'@'localhost' USING 'rol_medico_especialista';
-- SELECT user, host, account_locked FROM mysql.user WHERE host = 'localhost';
