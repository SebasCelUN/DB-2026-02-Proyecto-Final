-- =====================================================================
-- 05 PL · Pruebas
-- Casos que deben fallar y casos que deben pasar para cada constraint,
-- trigger, función y procedimiento. Cada bloque indica el resultado
-- esperado. Las pruebas que modifican datos se revierten al final.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- =====================================================================
-- 1. Constraints
-- =====================================================================

-- 1.1 CHECK: estado de cama inválido.
-- Esperado: ERROR 3819 Check constraint 'chk_zona_estado' is violated.
UPDATE zona_reposo SET estado = 'rota' WHERE codigo_zona = '801A';

-- 1.2 CHECK: ciclo que termina antes de iniciar.
-- Esperado: ERROR 3819 Check constraint 'chk_tratamiento_horas' is violated.
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, cedula_paciente, cedula_medico, codigo_silla, codigo_cie10)
VALUES ('CIC-T01', '2026-12-20', '12:00', '08:00', '52123456', '80111222', '702-S1', 'C50.9');

-- 1.3 CHECK: estudio con estado 'con_resultado' sin resultado.
-- Esperado: ERROR 3819 Check constraint 'chk_estudio_resultado' is violated.
UPDATE estudio SET estado = 'con_resultado' WHERE id_estudio = 'EST-005';

-- 1.4 NOT NULL: un pendiente sin descripción.
-- Esperado: ERROR 1048 Column 'descripcion' cannot be null.
INSERT INTO pendiente (id_pendiente, descripcion, fecha_registro, id_hospitalizacion)
VALUES ('PEN-T01', NULL, CURDATE(), 'HOS-0005');

-- =====================================================================
-- 2. Triggers
-- =====================================================================

-- 2.1 NN: persona sin cédula ni nombre.
-- Esperado: PASA. Cédula NN-0002 y nombre NN NN.
START TRANSACTION;
INSERT INTO persona (cedula, sexo) VALUES (NULL, 'F');
SELECT cedula, nombres, apellidos FROM persona WHERE cedula LIKE 'NN-%';
ROLLBACK;

-- 2.2 RN1: ciclo que se cruza con CIC-003 (701-S1, 01/12, 08:00-11:00).
-- Esperado: ERROR 1644 RN1: la silla ya tiene un ciclo que se cruza con ese horario.
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, estado, cedula_paciente, cedula_medico, codigo_silla, codigo_cie10)
VALUES ('CIC-T02', '2026-12-01', '09:00', '10:00', 'programado', '79456123', '80111222', '701-S1', 'C18.9');

-- 2.3 RN1: mismo horario en otra silla.
-- Esperado: PASA.
START TRANSACTION;
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, estado, cedula_paciente, cedula_medico, codigo_silla, codigo_cie10)
VALUES ('CIC-T03', '2026-12-01', '09:00', '10:00', 'programado', '79456123', '80111222', '701-S4', 'C18.9');
ROLLBACK;

-- 2.4 RN3: ciclo en silla en mantenimiento (702-S3).
-- Esperado: ERROR 1644 RN3: la silla está en mantenimiento y no puede recibir pacientes.
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, estado, cedula_paciente, cedula_medico, codigo_silla, codigo_cie10)
VALUES ('CIC-T04', '2026-12-20', '08:00', '10:00', 'programado', '79456123', '80111222', '702-S3', 'C18.9');

-- 2.5 RN2: hospitalización en cama ocupada (801A).
-- Esperado: ERROR 1644 RN2: la cama ya tiene una hospitalización activa.
INSERT INTO hospitalizacion (id_hospitalizacion, num_registro, fecha_ingreso, tipo_ingreso, estado, cedula_paciente, codigo_cama)
VALUES ('HOS-T01', 'REG-T01', CURDATE(), 'complicacion', 'activa', '52123456', '801A');

-- 2.6 RN3: hospitalización en cama en mantenimiento (803A).
-- Esperado: ERROR 1644 RN3: la cama está en mantenimiento y no puede recibir pacientes.
INSERT INTO hospitalizacion (id_hospitalizacion, num_registro, fecha_ingreso, tipo_ingreso, estado, cedula_paciente, codigo_cama)
VALUES ('HOS-T02', 'REG-T02', CURDATE(), 'complicacion', 'activa', '52123456', '803A');

-- 2.7 RN4: masa extraída con cirugía solo programada (MAS-004).
-- Esperado: ERROR 1644 RN4: la masa no tiene una cirugía realizada que la extraiga.
UPDATE masa SET estado_extraccion = 'extraida_total' WHERE id_masa = 'MAS-004';

-- 2.8 RN4: masa extraída con cirugía realizada.
-- Esperado: PASA.
START TRANSACTION;
UPDATE cirugia SET realizada = 1 WHERE id_cirugia = 'CIR-003';
UPDATE masa SET estado_extraccion = 'extraida_total' WHERE id_masa = 'MAS-004';
SELECT id_masa, estado_extraccion FROM masa WHERE id_masa = 'MAS-004';
ROLLBACK;

-- 2.9 RN5: INSERT en egreso con pendientes abiertos.
-- Esperado: ERROR 1644 RN5: hay pendientes sin cumplir, estudios sin resultado o cirugías sin realizar.
INSERT INTO egreso (id_egreso, fecha_egreso, destino, id_hospitalizacion)
VALUES ('EGR-T01', CURDATE(), 'casa', 'HOS-0005');

-- =====================================================================
-- 3. Funciones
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
-- 4. Procedimientos
-- =====================================================================

-- 4.1 sp_dar_egreso con pendientes abiertos.
-- Esperado: ERROR 1644 RN5: no se puede dar egreso. Pendientes sin cumplir: 2,
--           estudios sin resultado: 1, cirugías sin realizar: 0.
CALL sp_dar_egreso('HOS-0005', NULL, 'casa', 'Estable', @egreso);

-- 4.2 sp_dar_egreso sin pendientes (HOS-0007).
-- Esperado: PASA. Hospitalización egresada y cama 802B disponible.
CALL sp_dar_egreso('HOS-0007', NULL, 'casa', 'Estable, tolera dieta', @egreso);
SELECT @egreso AS egreso, h.estado, z.estado AS estado_cama
FROM hospitalizacion h JOIN zona_reposo z ON z.codigo_zona = h.codigo_cama
WHERE h.id_hospitalizacion = 'HOS-0007';
-- Reversión de la prueba
DELETE FROM egreso WHERE id_egreso = @egreso;
UPDATE hospitalizacion SET estado = 'activa' WHERE id_hospitalizacion = 'HOS-0007';
UPDATE zona_reposo SET estado = 'ocupada' WHERE codigo_zona = '802B';

-- 4.3 sp_hospitalizar en cama ocupada (la transacción se revierte).
-- Esperado: ERROR 1644 RN2: la cama ya tiene una hospitalización activa.
CALL sp_hospitalizar('52123456', '801B', 'complicacion', 'Dolor', 'R52.9', '80111222', NULL, @hosp);

-- 4.4 sp_hospitalizar en cama libre.
-- Esperado: PASA. Nuevo id y cama ocupada.
CALL sp_hospitalizar('52123456', '901A', 'manejo_dolor', 'Control de dolor', 'R52.9', '80111222', NULL, @hosp);
SELECT @hosp AS hospitalizacion, estado AS estado_cama FROM zona_reposo WHERE codigo_zona = '901A';
-- Reversión de la prueba
DELETE FROM medico_hospitalizacion      WHERE id_hospitalizacion = @hosp;
DELETE FROM hospitalizacion_diagnostico WHERE id_hospitalizacion = @hosp;
DELETE FROM hospitalizacion             WHERE id_hospitalizacion = @hosp;
UPDATE zona_reposo SET estado = 'disponible' WHERE codigo_zona = '901A';

-- 4.5 sp_programar_ciclo ordenado por un residente.
-- Esperado: ERROR 1644 Solo un médico especialista puede ordenar un ciclo de quimioterapia.
CALL sp_programar_ciclo('52123456', '1020304050', '702-S1', 'C50.9',
                        '2026-12-22', '08:00', '12:00', 'adyuvante', 'Paclitaxel semanal', @ciclo);

-- 4.6 sp_programar_ciclo con horario cruzado (CIC-006: 701-S2, 15/12, 07:00-11:30).
-- Esperado: ERROR 1644 RN1: la silla ya tiene un ciclo que se cruza con ese horario.
CALL sp_programar_ciclo('52123456', '80111222', '701-S2', 'C50.9',
                        '2026-12-15', '10:00', '12:00', 'adyuvante', 'Paclitaxel semanal', @ciclo);

-- 4.7 sp_trasladar_paciente a una cama ocupada (912A).
-- Esperado: ERROR 1644 RN2: la cama ya tiene una hospitalización activa.
CALL sp_trasladar_paciente('HOS-0010', '912A');

-- 4.8 sp_registrar_paciente con una cédula ya registrada.
-- Esperado: ERROR 1062 Duplicate entry '52123456' for key 'persona.PRIMARY'.
CALL sp_registrar_paciente('52123456', 'Laura', 'Rincón', '1974-03-12', 'F', 'Sanitas', 'O+', NULL, @cedula);
