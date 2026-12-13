-- =====================================================================
-- 05 PL · 04_procedimientos.sql
--
-- Qué hace: crea procedimientos almacenados (stored procedures).
-- Un procedimiento es un proceso completo guardado en la base: puede
-- ejecutar varias sentencias, validar, y confirmar o deshacer todo junto.
-- A diferencia de un trigger, NO se ejecuta solo: se invoca con CALL,
-- desde la aplicación o desde Workbench:
--     CALL sp_hospitalizar(...);
--     CALL sp_dar_egreso(...);
--
-- Ambos usan una TRANSACCIÓN: si cualquier paso falla (por ejemplo, un
-- trigger rechaza la cama), se deshace todo con ROLLBACK y no queda
-- nada a medias.
--
-- Relación con Admon (06_Admon): los usuarios reciben permiso EXECUTE
-- sobre estos procedimientos, pero NO permiso para modificar directamente
-- egreso. Así la única forma de dar egreso es pasando por sp_dar_egreso.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

DROP PROCEDURE IF EXISTS sp_hospitalizar;
DROP PROCEDURE IF EXISTS sp_dar_egreso;

DELIMITER $$

-- ---------------------------------------------------------------------
-- sp_hospitalizar: ingresa a un paciente a una cama.
--   1. Genera el id (HOS-0001...) y el número de registro (REG-2026-0001...).
--   2. Inserta la hospitalización (los triggers revisan RN2 y RN3).
--   3. Registra el diagnóstico de ingreso y el médico tratante.
--   4. Marca la cama como ocupada.
--
-- Ejemplo:
--   CALL sp_hospitalizar('79456123', '801A', 'complicacion',
--                        'Manejo de neutropenia febril', 'D70', '80111222',
--                        NULL, @id);
--   SELECT @id;
-- p_fecha_ingreso: NULL = hoy.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_hospitalizar(
  IN  p_cedula_paciente VARCHAR(20),
  IN  p_codigo_cama     VARCHAR(20),
  IN  p_tipo_ingreso    VARCHAR(50),
  IN  p_plan            VARCHAR(50),
  IN  p_codigo_cie10    VARCHAR(20),
  IN  p_cedula_medico   VARCHAR(20),
  IN  p_fecha_ingreso   DATE,
  OUT p_id_hospitalizacion VARCHAR(20)
)
BEGIN
  DECLARE v_numero INT;
  DECLARE v_fecha  DATE DEFAULT COALESCE(p_fecha_ingreso, CURDATE());

  -- Si algo falla: deshacer todo y devolver el error original
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  SELECT COALESCE(MAX(CAST(SUBSTRING(id_hospitalizacion, 5) AS UNSIGNED)), 0) + 1
    INTO v_numero
  FROM hospitalizacion;

  SET p_id_hospitalizacion = CONCAT('HOS-', LPAD(v_numero, 4, '0'));

  INSERT INTO hospitalizacion
    (id_hospitalizacion, num_registro, fecha_ingreso, tipo_ingreso, plan,
     estado, cedula_paciente, codigo_cama)
  VALUES
    (p_id_hospitalizacion,
     CONCAT('REG-', YEAR(v_fecha), '-', LPAD(v_numero, 4, '0')),
     v_fecha, p_tipo_ingreso, p_plan,
     'activa', p_cedula_paciente, p_codigo_cama);

  INSERT INTO hospitalizacion_diagnostico (id_hospitalizacion, codigo_cie10)
  VALUES (p_id_hospitalizacion, p_codigo_cie10);

  INSERT INTO medico_hospitalizacion (cedula_medico, id_hospitalizacion)
  VALUES (p_cedula_medico, p_id_hospitalizacion);

  UPDATE zona_reposo
     SET estado = 'ocupada'
   WHERE codigo_zona = p_codigo_cama;

  COMMIT;
END$$

-- ---------------------------------------------------------------------
-- sp_dar_egreso: cierra una hospitalización (regla RN5).
--   1. Verifica que la hospitalización exista y esté activa.
--   2. Verifica RN5: sin pendientes abiertos, estudios sin resultado ni
--      cirugías sin realizar. Si hay, explica cuántos de cada uno.
--   3. Registra el egreso, marca la hospitalización como egresada y
--      deja la cama disponible.
--
-- Ejemplo:
--   CALL sp_dar_egreso('HOS-0001', NULL, 'casa', 'Estable, afebril', @egreso);
-- p_fecha_egreso: NULL = hoy.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_dar_egreso(
  IN  p_id_hospitalizacion VARCHAR(20),
  IN  p_fecha_egreso       DATE,
  IN  p_destino            VARCHAR(50),
  IN  p_condicion          TEXT,
  OUT p_id_egreso          VARCHAR(20)
)
BEGIN
  DECLARE v_estado      VARCHAR(20);
  DECLARE v_cama        VARCHAR(20);
  DECLARE v_pendientes  INT;
  DECLARE v_estudios    INT;
  DECLARE v_cirugias    INT;
  DECLARE v_numero      INT;
  DECLARE v_mensaje     VARCHAR(255);

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  -- 1. ¿Existe y está activa? (FOR UPDATE bloquea la fila mientras tanto)
  SELECT estado, codigo_cama
    INTO v_estado, v_cama
  FROM hospitalizacion
  WHERE id_hospitalizacion = p_id_hospitalizacion
  FOR UPDATE;

  IF v_estado IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'La hospitalización no existe.';
  ELSEIF v_estado <> 'activa' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'La hospitalización ya tiene egreso.';
  END IF;

  -- 2. RN5, contando cada tipo de bloqueo por separado
  SELECT COUNT(*) INTO v_pendientes FROM pendiente
   WHERE id_hospitalizacion = p_id_hospitalizacion AND cumplido = 0;
  SELECT COUNT(*) INTO v_estudios FROM estudio
   WHERE id_hospitalizacion = p_id_hospitalizacion AND estado = 'pendiente';
  SELECT COUNT(*) INTO v_cirugias FROM cirugia
   WHERE id_hospitalizacion = p_id_hospitalizacion AND realizada = 0;

  IF v_pendientes + v_estudios + v_cirugias > 0 THEN
    SET v_mensaje = CONCAT('RN5: no se puede dar egreso. Pendientes sin cumplir: ', v_pendientes,
                           ', estudios sin resultado: ', v_estudios,
                           ', cirugías sin realizar: ', v_cirugias, '.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
  END IF;

  -- 3. Registrar el egreso
  SELECT COALESCE(MAX(CAST(SUBSTRING(id_egreso, 5) AS UNSIGNED)), 0) + 1
    INTO v_numero
  FROM egreso;

  SET p_id_egreso = CONCAT('EGR-', LPAD(v_numero, 4, '0'));

  INSERT INTO egreso (id_egreso, fecha_egreso, destino, condicion, id_hospitalizacion)
  VALUES (p_id_egreso, COALESCE(p_fecha_egreso, CURDATE()), p_destino, p_condicion,
          p_id_hospitalizacion);

  UPDATE hospitalizacion
     SET estado = 'egresada'
   WHERE id_hospitalizacion = p_id_hospitalizacion;

  UPDATE zona_reposo
     SET estado = 'disponible'
   WHERE codigo_zona = v_cama;

  COMMIT;
END$$

DELIMITER ;
