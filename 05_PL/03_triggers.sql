-- =====================================================================
-- 05 PL · Triggers
-- Reglas de negocio que dependen de otras filas, fechas o estados.
-- Cada incumplimiento cancela la operación con SIGNAL SQLSTATE '45000'.
--
--   RN1  Una silla no tiene dos ciclos con horarios cruzados.
--   RN2  Una cama no tiene dos hospitalizaciones activas.
--   RN3  Una zona en mantenimiento no recibe pacientes.
--   RN4  Una masa no queda extraída totalmente sin cirugía realizada.
--   RN5  No hay egreso con pendientes, estudios o cirugías abiertas.
--   NN   Cédula temporal para pacientes sin identificar.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

DROP TRIGGER IF EXISTS trg_persona_nn;
DROP TRIGGER IF EXISTS trg_tratamiento_bi;
DROP TRIGGER IF EXISTS trg_tratamiento_bu;
DROP TRIGGER IF EXISTS trg_hospitalizacion_bi;
DROP TRIGGER IF EXISTS trg_hospitalizacion_bu;
DROP TRIGGER IF EXISTS trg_masa_bi;
DROP TRIGGER IF EXISTS trg_masa_bu;
DROP TRIGGER IF EXISTS trg_egreso_bi;

DELIMITER $$

-- ---------------------------------------------------------------------
-- NN: cédula NN-0001, NN-0002, ... y nombre 'NN' si no se registran.
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_persona_nn
BEFORE INSERT ON persona
FOR EACH ROW
BEGIN
  DECLARE v_siguiente INT;

  IF NEW.cedula IS NULL OR TRIM(NEW.cedula) = '' THEN
    SELECT COALESCE(MAX(CAST(SUBSTRING(cedula, 4) AS UNSIGNED)), 0) + 1
      INTO v_siguiente
    FROM persona
    WHERE cedula LIKE 'NN-%';

    SET NEW.cedula = CONCAT('NN-', LPAD(v_siguiente, 4, '0'));
  END IF;

  SET NEW.nombres   = COALESCE(NULLIF(TRIM(NEW.nombres), ''),   'NN');
  SET NEW.apellidos = COALESCE(NULLIF(TRIM(NEW.apellidos), ''), 'NN');
END$$

-- ---------------------------------------------------------------------
-- Tratamiento: RN1 y RN3
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_tratamiento_bi
BEFORE INSERT ON tratamiento
FOR EACH ROW
BEGIN
  -- RN3
  IF (SELECT estado FROM zona_reposo WHERE codigo_zona = NEW.codigo_silla) = 'mantenimiento' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN3: la silla está en mantenimiento y no puede recibir pacientes.';
  END IF;

  -- RN1: dos horarios se cruzan si cada uno inicia antes de que termine el otro
  IF NEW.estado <> 'cancelado' AND EXISTS (
       SELECT 1 FROM tratamiento t
       WHERE t.codigo_silla = NEW.codigo_silla
         AND t.fecha        = NEW.fecha
         AND t.estado      <> 'cancelado'
         AND NEW.hora_inicio < t.hora_fin
         AND t.hora_inicio   < NEW.hora_fin) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN1: la silla ya tiene un ciclo que se cruza con ese horario.';
  END IF;
END$$

CREATE TRIGGER trg_tratamiento_bu
BEFORE UPDATE ON tratamiento
FOR EACH ROW
BEGIN
  -- RN3
  IF NEW.codigo_silla <> OLD.codigo_silla
     AND (SELECT estado FROM zona_reposo WHERE codigo_zona = NEW.codigo_silla) = 'mantenimiento' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN3: la silla está en mantenimiento y no puede recibir pacientes.';
  END IF;

  -- RN1
  IF NEW.estado <> 'cancelado' AND EXISTS (
       SELECT 1 FROM tratamiento t
       WHERE t.codigo_silla = NEW.codigo_silla
         AND t.fecha        = NEW.fecha
         AND t.estado      <> 'cancelado'
         AND t.id_ciclo    <> OLD.id_ciclo
         AND NEW.hora_inicio < t.hora_fin
         AND t.hora_inicio   < NEW.hora_fin) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN1: la silla ya tiene un ciclo que se cruza con ese horario.';
  END IF;
END$$

-- ---------------------------------------------------------------------
-- Hospitalización: RN2 y RN3
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_hospitalizacion_bi
BEFORE INSERT ON hospitalizacion
FOR EACH ROW
BEGIN
  -- RN3
  IF (SELECT estado FROM zona_reposo WHERE codigo_zona = NEW.codigo_cama) = 'mantenimiento' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN3: la cama está en mantenimiento y no puede recibir pacientes.';
  END IF;

  -- RN2
  IF NEW.estado = 'activa' AND EXISTS (
       SELECT 1 FROM hospitalizacion h
       WHERE h.codigo_cama = NEW.codigo_cama
         AND h.estado      = 'activa') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN2: la cama ya tiene una hospitalización activa.';
  END IF;
END$$

CREATE TRIGGER trg_hospitalizacion_bu
BEFORE UPDATE ON hospitalizacion
FOR EACH ROW
BEGIN
  -- RN3
  IF NEW.codigo_cama <> OLD.codigo_cama
     AND (SELECT estado FROM zona_reposo WHERE codigo_zona = NEW.codigo_cama) = 'mantenimiento' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN3: la cama está en mantenimiento y no puede recibir pacientes.';
  END IF;

  -- RN2
  IF NEW.estado = 'activa' AND EXISTS (
       SELECT 1 FROM hospitalizacion h
       WHERE h.codigo_cama        = NEW.codigo_cama
         AND h.estado             = 'activa'
         AND h.id_hospitalizacion <> OLD.id_hospitalizacion) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN2: la cama ya tiene una hospitalización activa.';
  END IF;
END$$

-- ---------------------------------------------------------------------
-- Masa: RN4
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_masa_bi
BEFORE INSERT ON masa
FOR EACH ROW
BEGIN
  IF NEW.estado_extraccion = 'extraida_total' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN4: una masa nueva no puede registrarse como extraída totalmente.';
  END IF;
END$$

CREATE TRIGGER trg_masa_bu
BEFORE UPDATE ON masa
FOR EACH ROW
BEGIN
  IF NEW.estado_extraccion = 'extraida_total' AND NOT EXISTS (
       SELECT 1
       FROM cirugia_masa cm
       JOIN cirugia c ON c.id_cirugia = cm.id_cirugia
       WHERE cm.id_masa  = NEW.id_masa
         AND c.realizada = 1) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN4: la masa no tiene una cirugía realizada que la extraiga.';
  END IF;
END$$

-- ---------------------------------------------------------------------
-- Egreso: RN5
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_egreso_bi
BEFORE INSERT ON egreso
FOR EACH ROW
BEGIN
  IF fn_bloqueos_egreso(NEW.id_hospitalizacion) > 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN5: hay pendientes sin cumplir, estudios sin resultado o cirugías sin realizar.';
  END IF;
END$$

DELIMITER ;
