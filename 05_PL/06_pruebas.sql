-- =====================================================================
-- 05 PL · 06_pruebas.sql
--
-- Qué hace: prueba cada constraint, trigger, función y procedimiento con
-- un caso que DEBE FALLAR y, cuando aplica, uno que DEBE PASAR.
-- Sirve para la sustentación: se ejecuta cada bloque por separado en
-- Workbench (seleccionar el bloque y Ctrl+Shift+Enter) y se muestra el
-- error que lanza la base.
--
-- Se ejecuta sobre la base recién instalada (instalar_todo.sql).
-- Casi todo lo que modifica va dentro de una transacción que termina en
-- ROLLBACK, así que la base queda igual que antes. Las pruebas 4.2 y 4.4
-- no pueden usar ROLLBACK (los procedimientos hacen su propio COMMIT),
-- por eso cada una trae al final las sentencias que la deshacen.
--
-- Para correrlo completo desde la terminal sin que pare en los errores:
--   mysql -u root -p --force hospital < 05_PL/06_pruebas.sql
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- =====================================================================
-- 1. CONSTRAINTS (CHECK, NOT NULL)
-- =====================================================================

-- 1.1 CHECK: estado de cama inválido.
-- Esperado: ERROR 3819 Check constraint 'chk_zona_estado' is violated.
UPDATE zona_reposo SET estado = 'rota' WHERE codigo_zona = '801A';

-- 1.2 CHECK entre dos columnas: un ciclo que termina antes de empezar.
-- Esperado: ERROR 3819 Check constraint 'chk_tratamiento_horas' is violated.
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, cedula_paciente, cedula_medico, codigo_silla, codigo_cie10)
VALUES ('CIC-T01', '2026-12-20', '12:00', '08:00', '52123456', '80111222', '702-S1', 'C50.9');

-- 1.3 CHECK: estudio "con_resultado" sin resultado escrito.
-- Esperado: ERROR 3819 Check constraint 'chk_estudio_resultado' is violated.
UPDATE estudio SET estado = 'con_resultado' WHERE id_estudio = 'EST-005';

-- 1.4 NOT NULL: un pendiente sin descripción.
-- Esperado: ERROR 1048 Column 'descripcion' cannot be null.
INSERT INTO pendiente (id_pendiente, descripcion, fecha_registro, id_hospitalizacion)
VALUES ('PEN-T01', NULL, CURDATE(), 'HOS-0005');

-- =====================================================================
-- 2. TRIGGERS
-- =====================================================================

-- 2.1 NN: persona sin cédula ni nombre.
-- Esperado: PASA y queda con cédula NN-0002 y nombre "NN NN".
START TRANSACTION;
INSERT INTO persona (cedula, sexo) VALUES (NULL, 'F');
SELECT cedula, nombres, apellidos FROM persona WHERE cedula LIKE 'NN-%';
ROLLBACK;

-- 2.2 RN1: ciclo que se cruza con CIC-003 (701-S1, 01/12, 08:00-11:00).
-- Esperado: ERROR 1644 RN1: la silla ya tiene un ciclo que se cruza con ese horario.
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, estado, cedula_paciente, cedula_medico, codigo_silla, codigo_cie10)
VALUES ('CIC-T02', '2026-12-01', '09:00', '10:00', 'programado', '79456123', '80111222', '701-S1', 'C18.9');

-- 2.3 RN1: mismo horario en OTRA silla.
-- Esperado: PASA.
START TRANSACTION;
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, estado, cedula_paciente, cedula_medico, codigo_silla, codigo_cie10)
VALUES ('CIC-T03', '2026-12-01', '09:00', '10:00', 'programado', '79456123', '80111222', '701-S4', 'C18.9');
ROLLBACK;

-- 2.4 RN3: ciclo en una silla en mantenimiento (702-S3).
-- Esperado: ERROR 1644 RN3: la silla está en mantenimiento y no puede recibir pacientes.
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, estado, cedula_paciente, cedula_medico, codigo_silla, codigo_cie10)
VALUES ('CIC-T04', '2026-12-20', '08:00', '10:00', 'programado', '79456123', '80111222', '702-S3', 'C18.9');

-- 2.5 RN2: hospitalizar en una cama que ya tiene paciente activo (801A).
-- Esperado: ERROR 1644 RN2: la cama ya tiene una hospitalización activa.
INSERT INTO hospitalizacion (id_hospitalizacion, num_registro, fecha_ingreso, tipo_ingreso, estado, cedula_paciente, codigo_cama)
VALUES ('HOS-T01', 'REG-T01', CURDATE(), 'complicacion', 'activa', '52123456', '801A');

-- 2.6 RN3: hospitalizar en una cama en mantenimiento (803A).
-- Esperado: ERROR 1644 RN3: la cama está en mantenimiento y no puede recibir pacientes.
INSERT INTO hospitalizacion (id_hospitalizacion, num_registro, fecha_ingreso, tipo_ingreso, estado, cedula_paciente, codigo_cama)
VALUES ('HOS-T02', 'REG-T02', CURDATE(), 'complicacion', 'activa', '52123456', '803A');

-- 2.7 RN4: marcar como extraída una masa cuya cirugía aún no se realiza
-- (MAS-004 está ligada a CIR-003, que está programada).
-- Esperado: ERROR 1644 RN4: la masa no tiene una cirugía realizada que la extraiga.
UPDATE masa SET estado_extraccion = 'extraida_total' WHERE id_masa = 'MAS-004';

-- 2.8 RN4: cuando la cirugía se marca realizada, ya se permite.
-- Esperado: PASA.
START TRANSACTION;
UPDATE cirugia SET realizada = 1 WHERE id_cirugia = 'CIR-003';
UPDATE masa SET estado_extraccion = 'extraida_total' WHERE id_masa = 'MAS-004';
SELECT id_masa, estado_extraccion FROM masa WHERE id_masa = 'MAS-004';
ROLLBACK;

-- 2.9 RN5 (trigger): INSERT directo en egreso con pendientes abiertos.
-- Esperado: ERROR 1644 RN5: hay pendientes sin cumplir, estudios sin resultado o cirugías sin realizar.
INSERT INTO egreso (id_egreso, fecha_egreso, destino, id_hospitalizacion)
VALUES ('EGR-T01', CURDATE(), 'casa', 'HOS-0005');

-- =====================================================================
-- 3. FUNCIONES
-- Esperado: cada una devuelve su valor.
-- =====================================================================
SELECT fn_edad('1974-03-12')            AS edad,
       fn_dias_estancia('HOS-0005')     AS dias_estancia,
       fn_dias_desde_inicio('2026-12-01') AS dias_desde_ciclo,
       fn_nombre_completo('52123456')   AS nombre_completo,
       fn_ubicacion('912B')             AS ubicacion_cama,
       fn_ubicacion('701-S3')           AS ubicacion_silla,
       fn_bloqueos_egreso('HOS-0005')   AS bloqueos_hos5,
       fn_bloqueos_egreso('HOS-0007')   AS bloqueos_hos7;

-- =====================================================================
-- 4. PROCEDIMIENTOS
-- =====================================================================

-- 4.1 sp_dar_egreso con bloqueos: explica cuántos hay de cada tipo.
-- Esperado: ERROR 1644 RN5: no se puede dar egreso. Pendientes sin cumplir: 2,
--           estudios sin resultado: 1, cirugías sin realizar: 0.
CALL sp_dar_egreso('HOS-0005', NULL, 'casa', 'Estable', @egreso);

-- 4.2 sp_dar_egreso sin bloqueos (HOS-0007 tiene todo cerrado).
-- Esperado: PASA; la hospitalización queda egresada y la cama 802B disponible.
CALL sp_dar_egreso('HOS-0007', NULL, 'casa', 'Estable, tolera dieta', @egreso);
SELECT @egreso AS egreso, h.estado, z.estado AS estado_cama
FROM hospitalizacion h JOIN zona_reposo z ON z.codigo_zona = h.codigo_cama
WHERE h.id_hospitalizacion = 'HOS-0007';
-- Deshacer la prueba:
DELETE FROM egreso WHERE id_egreso = @egreso;
UPDATE hospitalizacion SET estado = 'activa' WHERE id_hospitalizacion = 'HOS-0007';
UPDATE zona_reposo SET estado = 'ocupada' WHERE codigo_zona = '802B';

-- 4.3 sp_hospitalizar en cama ocupada: el trigger RN2 lo rechaza y el
-- procedimiento deshace todo (no queda diagnóstico ni médico a medias).
-- Esperado: ERROR 1644 RN2: la cama ya tiene una hospitalización activa.
CALL sp_hospitalizar('52123456', '801B', 'complicacion', 'Dolor', 'R52.9', '80111222', NULL, @hosp);

-- 4.4 sp_hospitalizar en cama libre.
-- Esperado: PASA; devuelve el nuevo id y la cama queda ocupada.
CALL sp_hospitalizar('52123456', '901A', 'manejo_dolor', 'Control de dolor', 'R52.9', '80111222', NULL, @hosp);
SELECT @hosp AS hospitalizacion, estado AS estado_cama FROM zona_reposo WHERE codigo_zona = '901A';
-- Deshacer la prueba:
DELETE FROM medico_hospitalizacion      WHERE id_hospitalizacion = @hosp;
DELETE FROM hospitalizacion_diagnostico WHERE id_hospitalizacion = @hosp;
DELETE FROM hospitalizacion             WHERE id_hospitalizacion = @hosp;
UPDATE zona_reposo SET estado = 'disponible' WHERE codigo_zona = '901A';
