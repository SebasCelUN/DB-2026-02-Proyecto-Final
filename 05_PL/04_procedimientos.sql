-- =====================================================================
-- 05 PL · Procedimientos almacenados
-- sp_hospitalizar: ingreso de un paciente a una cama.
-- sp_dar_egreso:   cierre de una hospitalización (valida RN5).
-- Cada procedimiento se ejecuta como una transacción.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

DROP PROCEDURE IF EXISTS sp_hospitalizar;
DROP PROCEDURE IF EXISTS sp_dar_egreso;

DELIMITER $$

-- ---------------------------------------------------------------------
-- sp_hospitalizar
--   Genera el id y el número de registro, crea la hospitalización con su
--   diagnóstico y médico, y marca la cama como ocupada.
--   p_fecha_ingreso NULL = fecha actual.
-- Ejemplo:
--   CALL sp_hospitalizar('79456123', '901A', 'complicacion', 'Neutropenia febril',
--                        'D70', '80111222', NULL, @id);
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
-- sp_dar_egreso
--   Verifica que la hospitalización esté activa y sin pendientes, estudios
--   ni cirugías abiertas (RN5); registra el egreso, cierra la
--   hospitalización y libera la cama.
--   p_fecha_egreso NULL = fecha actual.
-- Ejemplo:
--   CALL sp_dar_egreso('HOS-0007', NULL, 'casa', 'Estable', @egreso);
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

  -- Estado actual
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

  -- RN5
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

  -- Egreso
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
