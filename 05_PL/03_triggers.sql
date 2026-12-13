-- =====================================================================
-- 05 PL · 03_triggers.sql
--
-- Qué hace: crea triggers. Un trigger es código guardado en la base que
-- se ejecuta SOLO cuando alguien inserta, modifica o borra filas de su
-- tabla. Nunca se llama desde la aplicación: se dispara automáticamente.
--
-- Aquí se implementan las restricciones de negocio del parcial que NO se
-- pueden expresar con claves ni con CHECK, porque dependen de otras filas,
-- de fechas y horas o del estado de los datos:
--
--   RN1  Una silla no puede tener dos ciclos que se crucen en horario.
--   RN2  Una cama no puede tener dos hospitalizaciones activas a la vez.
--   RN3  Ninguna zona de reposo en mantenimiento puede recibir pacientes.
--   RN4  Una masa no puede quedar "extraída totalmente" sin una cirugía
--        realizada que la extraiga.
--   RN5  No se registra un egreso si quedan pendientes sin cumplir,
--        estudios sin resultado o cirugías sin realizar.
--   NN   Un paciente sin identificar recibe una cédula temporal única.
--
-- Cuando una regla se incumple, el trigger lanza un error con SIGNAL
-- (SQLSTATE '45000' = error definido por el usuario) y la operación se
-- cancela. La aplicación recibe ese mensaje y lo muestra.
--
-- Los triggers BEFORE se ejecutan ANTES de guardar la fila, por eso
-- pueden revisarla (y modificarla) con NEW.columna. En un UPDATE, OLD.columna
-- es el valor que había antes del cambio.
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

-- =====================================================================
-- NN · Paciente sin identificar
-- Si llega una persona sin cédula, se le asigna NN-0001, NN-0002, ...
-- y, si no trae nombre, queda como "NN NN".
-- =====================================================================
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

-- =====================================================================
-- Tratamiento (ciclos de quimioterapia en silla): RN1 y RN3
-- =====================================================================
CREATE TRIGGER trg_tratamiento_bi
BEFORE INSERT ON tratamiento
FOR EACH ROW
BEGIN
  -- RN3: la silla no puede estar en mantenimiento
  IF (SELECT estado FROM zona_reposo WHERE codigo_zona = NEW.codigo_silla) = 'mantenimiento' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN3: la silla está en mantenimiento y no puede recibir pacientes.';
  END IF;

  -- RN1: no puede cruzarse con otro ciclo de la misma silla el mismo día.
  -- Dos horarios se cruzan si cada uno empieza antes de que termine el otro.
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
  -- RN3: solo se revisa si el ciclo se pasa a otra silla
  IF NEW.codigo_silla <> OLD.codigo_silla
     AND (SELECT estado FROM zona_reposo WHERE codigo_zona = NEW.codigo_silla) = 'mantenimiento' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN3: la silla está en mantenimiento y no puede recibir pacientes.';
  END IF;

  -- RN1: igual que en el INSERT, sin compararse consigo mismo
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

-- =====================================================================
-- Hospitalización (cama): RN2 y RN3
-- =====================================================================
CREATE TRIGGER trg_hospitalizacion_bi
BEFORE INSERT ON hospitalizacion
FOR EACH ROW
BEGIN
  -- RN3: la cama no puede estar en mantenimiento
  IF (SELECT estado FROM zona_reposo WHERE codigo_zona = NEW.codigo_cama) = 'mantenimiento' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN3: la cama está en mantenimiento y no puede recibir pacientes.';
  END IF;

  -- RN2: la cama no puede tener otra hospitalización activa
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
  -- RN3: solo si el paciente se traslada a otra cama
  IF NEW.codigo_cama <> OLD.codigo_cama
     AND (SELECT estado FROM zona_reposo WHERE codigo_zona = NEW.codigo_cama) = 'mantenimiento' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN3: la cama está en mantenimiento y no puede recibir pacientes.';
  END IF;

  -- RN2: si queda activa, nadie más puede estar activo en esa cama
  IF NEW.estado = 'activa' AND EXISTS (
       SELECT 1 FROM hospitalizacion h
       WHERE h.codigo_cama        = NEW.codigo_cama
         AND h.estado             = 'activa'
         AND h.id_hospitalizacion <> OLD.id_hospitalizacion) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN2: la cama ya tiene una hospitalización activa.';
  END IF;
END$$

-- =====================================================================
-- Masa: RN4
-- En un INSERT la masa todavía no puede estar en cirugia_masa (la tabla
-- puente necesita que la masa exista primero), así que una masa nueva
-- nunca puede nacer como "extraida_total".
-- =====================================================================
CREATE TRIGGER trg_masa_bi
BEFORE INSERT ON masa
FOR EACH ROW
BEGIN
  IF NEW.estado_extraccion = 'extraida_total' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'RN4: una masa nueva no puede registrarse como extraída totalmente; primero se registra la cirugía que la extrae.';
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

-- =====================================================================
-- Egreso: RN5
-- El egreso se hace normalmente con el procedimiento sp_dar_egreso, que
-- ya revisa esta regla. Este trigger es la segunda barrera: impide que
-- alguien se la salte con un INSERT directo a la tabla egreso.
-- =====================================================================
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
