-- =====================================================================
-- 06 ADMON · roles_usuarios_permisos.sql
--
-- Qué hace: crea los ROLES, los USUARIOS y los PERMISOS de la base.
--
-- Conceptos:
--   Usuario  = cuenta para conectarse a MySQL (no es una fila de una tabla).
--   Permiso  = qué puede hacer una cuenta: SELECT, INSERT, UPDATE, DELETE,
--              EXECUTE (ejecutar un procedimiento), etc. Se da con GRANT y
--              se quita con REVOKE.
--   Rol      = un paquete de permisos con nombre. Se le da el rol al
--              usuario y este recibe todos sus permisos. Si cambia el rol,
--              cambia para todos los usuarios que lo tienen.
--
-- Jerarquía (basada en cómo funciona un servicio de oncología en Colombia):
--
--   rol_admin_plataforma      TI / DBA: todo, incluso dar permisos.
--   rol_coordinador_medico    Jefe del servicio. HEREDA al especialista y
--                             además asigna médicos y gestiona camas.
--   rol_medico_especialista   Oncólogo o cirujano. HEREDA al residente y
--                             además ordena quimioterapia y da egresos.
--   rol_medico_residente      Trabaja bajo supervisión: registra la
--                             atención, pero NO ordena quimio ni da egresos.
--   rol_enfermeria            Pendientes, seguimiento post quimio, estado
--                             de camas y sillas.
--   rol_admisiones            Registra pacientes y los hospitaliza. NO ve
--                             estudios ni resultados (historia clínica
--                             reservada).
--   rol_auditor               Auditoría médica / EPS: solo lectura.
--
-- Clave del diseño: NINGÚN rol clínico puede escribir directamente en la
-- tabla egreso. El egreso solo se hace ejecutando sp_dar_egreso
-- (GRANT EXECUTE), que valida la regla RN5. Lo mismo con sp_hospitalizar.
-- Esto funciona porque los procedimientos se ejecutan con los permisos de
-- quien los creó (SQL SECURITY DEFINER), no con los del usuario.
--
-- Contraseñas: son de DEMOSTRACIÓN para el entorno local. En un entorno
-- real cada persona tendría su propio usuario y contraseña segura.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- ---------------------------------------------------------------------
-- 0. Limpieza (para poder ejecutar este archivo varias veces)
-- ---------------------------------------------------------------------
DROP USER IF EXISTS
  'admin_ti'@'localhost',
  'coord_oncologia'@'localhost',
  'dr_gomez'@'localhost',
  'dra_ruiz'@'localhost',
  'enf_martinez'@'localhost',
  'admisiones_1'@'localhost',
  'auditor_eps'@'localhost',
  'dr_rotante'@'localhost';

DROP ROLE IF EXISTS
  'rol_admin_plataforma',
  'rol_coordinador_medico',
  'rol_medico_especialista',
  'rol_medico_residente',
  'rol_enfermeria',
  'rol_admisiones',
  'rol_auditor';

-- ---------------------------------------------------------------------
-- 1. Roles
-- ---------------------------------------------------------------------
CREATE ROLE
  'rol_admin_plataforma',
  'rol_coordinador_medico',
  'rol_medico_especialista',
  'rol_medico_residente',
  'rol_enfermeria',
  'rol_admisiones',
  'rol_auditor';

-- ---------------------------------------------------------------------
-- 2. Permisos de cada rol
-- ---------------------------------------------------------------------

-- 2.1 Administrador de la plataforma: todo sobre la base, y puede
--     pasar sus permisos a otros (WITH GRANT OPTION).
GRANT ALL PRIVILEGES ON hospital.* TO 'rol_admin_plataforma' WITH GRANT OPTION;

-- 2.2 Auditor: solo lectura de todo.
GRANT SELECT ON hospital.* TO 'rol_auditor';

-- 2.3 Médico residente (base de la jerarquía médica)
GRANT SELECT ON hospital.* TO 'rol_medico_residente';
GRANT INSERT                 ON hospital.hospitalizacion_diagnostico TO 'rol_medico_residente';
GRANT INSERT, UPDATE         ON hospital.cirugia                     TO 'rol_medico_residente';
GRANT INSERT                 ON hospital.cirugia_procedimiento       TO 'rol_medico_residente';
GRANT INSERT                 ON hospital.cirugia_masa                TO 'rol_medico_residente';
GRANT INSERT                 ON hospital.medico_cirugia              TO 'rol_medico_residente';
GRANT INSERT, UPDATE         ON hospital.complicacion                TO 'rol_medico_residente';
GRANT INSERT                 ON hospital.complicacion_estudio        TO 'rol_medico_residente';
GRANT INSERT, UPDATE         ON hospital.estudio                     TO 'rol_medico_residente';
GRANT INSERT                 ON hospital.estudio_masa                TO 'rol_medico_residente';
GRANT INSERT, UPDATE         ON hospital.masa                        TO 'rol_medico_residente';
GRANT INSERT, UPDATE         ON hospital.pendiente                   TO 'rol_medico_residente';
GRANT EXECUTE ON PROCEDURE hospital.sp_hospitalizar                  TO 'rol_medico_residente';
GRANT EXECUTE ON FUNCTION  hospital.fn_edad                          TO 'rol_medico_residente';
GRANT EXECUTE ON FUNCTION  hospital.fn_dias_estancia                 TO 'rol_medico_residente';
GRANT EXECUTE ON FUNCTION  hospital.fn_dias_desde_inicio             TO 'rol_medico_residente';
GRANT EXECUTE ON FUNCTION  hospital.fn_nombre_completo               TO 'rol_medico_residente';
GRANT EXECUTE ON FUNCTION  hospital.fn_ubicacion                     TO 'rol_medico_residente';
GRANT EXECUTE ON FUNCTION  hospital.fn_bloqueos_egreso               TO 'rol_medico_residente';

-- 2.4 Médico especialista = todo lo del residente + ordenar quimioterapia
--     + dar egreso. Un rol puede recibir otro rol: así se arma la jerarquía.
GRANT 'rol_medico_residente' TO 'rol_medico_especialista';
GRANT INSERT, UPDATE         ON hospital.tratamiento    TO 'rol_medico_especialista';
GRANT EXECUTE ON PROCEDURE hospital.sp_dar_egreso       TO 'rol_medico_especialista';

-- 2.5 Coordinador médico = todo lo del especialista + asignar y quitar
--     médicos + cambiar el estado de camas y sillas.
GRANT 'rol_medico_especialista' TO 'rol_coordinador_medico';
GRANT INSERT, DELETE         ON hospital.medico_hospitalizacion TO 'rol_coordinador_medico';
GRANT DELETE                 ON hospital.medico_cirugia         TO 'rol_coordinador_medico';
GRANT UPDATE (estado)        ON hospital.zona_reposo            TO 'rol_coordinador_medico';

-- 2.6 Enfermería: ve lo necesario para el cuidado, gestiona pendientes,
--     seguimiento post quimioterapia y el estado de camas y sillas.
--     UPDATE (estado) es un permiso por COLUMNA: solo puede cambiar esa.
GRANT SELECT ON hospital.vista_censo                 TO 'rol_enfermeria';
GRANT SELECT ON hospital.vista_ocupacion             TO 'rol_enfermeria';
GRANT SELECT ON hospital.persona                     TO 'rol_enfermeria';
GRANT SELECT ON hospital.paciente                    TO 'rol_enfermeria';
GRANT SELECT ON hospital.hospitalizacion             TO 'rol_enfermeria';
GRANT SELECT ON hospital.hospitalizacion_diagnostico TO 'rol_enfermeria';
GRANT SELECT ON hospital.diagnostico                 TO 'rol_enfermeria';
GRANT SELECT ON hospital.estudio                     TO 'rol_enfermeria';
GRANT SELECT ON hospital.tratamiento                 TO 'rol_enfermeria';
GRANT SELECT ON hospital.zona_reposo                 TO 'rol_enfermeria';
GRANT SELECT ON hospital.cama                        TO 'rol_enfermeria';
GRANT SELECT ON hospital.silla                       TO 'rol_enfermeria';
GRANT SELECT ON hospital.habitacion                  TO 'rol_enfermeria';
GRANT SELECT, INSERT, UPDATE ON hospital.pendiente             TO 'rol_enfermeria';
GRANT SELECT, INSERT, UPDATE ON hospital.seguimiento_post_cita TO 'rol_enfermeria';
GRANT SELECT, INSERT, DELETE ON hospital.seguimiento_sintoma   TO 'rol_enfermeria';
GRANT UPDATE (estado)        ON hospital.zona_reposo           TO 'rol_enfermeria';

-- 2.7 Admisiones: datos personales y administrativos, ocupación de camas
--     y hospitalizar. Sin acceso a estudios, masas, cirugías ni tratamientos.
GRANT SELECT, INSERT, UPDATE ON hospital.persona          TO 'rol_admisiones';
GRANT SELECT, INSERT, UPDATE ON hospital.paciente         TO 'rol_admisiones';
GRANT SELECT, INSERT, DELETE ON hospital.persona_telefono TO 'rol_admisiones';
GRANT SELECT ON hospital.vista_ocupacion                  TO 'rol_admisiones';
GRANT SELECT ON hospital.zona_reposo                      TO 'rol_admisiones';
GRANT SELECT ON hospital.cama                             TO 'rol_admisiones';
GRANT SELECT ON hospital.habitacion                       TO 'rol_admisiones';
GRANT SELECT ON hospital.diagnostico                      TO 'rol_admisiones';
GRANT SELECT ON hospital.medico                           TO 'rol_admisiones';
GRANT EXECUTE ON PROCEDURE hospital.sp_hospitalizar       TO 'rol_admisiones';

-- ---------------------------------------------------------------------
-- 3. Usuarios: uno de ejemplo por rol
-- ---------------------------------------------------------------------
CREATE USER 'admin_ti'@'localhost'        IDENTIFIED BY 'Admin#Clinica2026';
CREATE USER 'coord_oncologia'@'localhost' IDENTIFIED BY 'Coord#Clinica2026';
CREATE USER 'dr_gomez'@'localhost'        IDENTIFIED BY 'Espec#Clinica2026';  -- Andrés Felipe Gómez, especialista
CREATE USER 'dra_ruiz'@'localhost'        IDENTIFIED BY 'Resid#Clinica2026';  -- Valentina Ruiz, residente
CREATE USER 'enf_martinez'@'localhost'    IDENTIFIED BY 'Enfer#Clinica2026';
CREATE USER 'admisiones_1'@'localhost'    IDENTIFIED BY 'Admis#Clinica2026';
CREATE USER 'auditor_eps'@'localhost'     IDENTIFIED BY 'Audit#Clinica2026';

GRANT 'rol_admin_plataforma'    TO 'admin_ti'@'localhost';
GRANT 'rol_coordinador_medico'  TO 'coord_oncologia'@'localhost';
GRANT 'rol_medico_especialista' TO 'dr_gomez'@'localhost';
GRANT 'rol_medico_residente'    TO 'dra_ruiz'@'localhost';
GRANT 'rol_enfermeria'          TO 'enf_martinez'@'localhost';
GRANT 'rol_admisiones'          TO 'admisiones_1'@'localhost';
GRANT 'rol_auditor'             TO 'auditor_eps'@'localhost';

-- En MySQL un rol recibido no se activa solo al conectarse: se deja
-- activo por defecto para cada usuario.
SET DEFAULT ROLE ALL TO
  'admin_ti'@'localhost',
  'coord_oncologia'@'localhost',
  'dr_gomez'@'localhost',
  'dra_ruiz'@'localhost',
  'enf_martinez'@'localhost',
  'admisiones_1'@'localhost',
  'auditor_eps'@'localhost';

-- ---------------------------------------------------------------------
-- 4. REVOKE: ejemplo real de retiro de permisos
-- Un residente termina su rotación en oncología: se le quita el rol,
-- se bloquea la cuenta y luego se elimina.
-- ---------------------------------------------------------------------
CREATE USER 'dr_rotante'@'localhost' IDENTIFIED BY 'Rotan#Clinica2026';
GRANT 'rol_medico_residente' TO 'dr_rotante'@'localhost';

-- Fin de la rotación:
REVOKE 'rol_medico_residente' FROM 'dr_rotante'@'localhost';
ALTER USER 'dr_rotante'@'localhost' ACCOUNT LOCK;
DROP USER 'dr_rotante'@'localhost';

-- También se pueden quitar permisos sueltos a un rol, por ejemplo si se
-- decidiera que enfermería ya no borra síntomas:
--   REVOKE DELETE ON hospital.seguimiento_sintoma FROM 'rol_enfermeria';

-- ---------------------------------------------------------------------
-- 5. Consultas útiles para revisar (y mostrar en la sustentación)
-- ---------------------------------------------------------------------
-- SHOW GRANTS FOR 'rol_medico_especialista';
-- SHOW GRANTS FOR 'dr_gomez'@'localhost' USING 'rol_medico_especialista';
-- SELECT user, host, account_locked FROM mysql.user WHERE host = 'localhost';
