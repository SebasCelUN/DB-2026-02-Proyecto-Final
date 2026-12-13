-- =====================================================================
-- 02 Definición BD · Modificación de tablas (DDL)
-- ALTER TABLE, CREATE INDEX y CREATE TABLE sobre el esquema base.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- ---------------------------------------------------------------------
-- Persona: el nombre se registra como nombres y apellidos.
-- ---------------------------------------------------------------------
ALTER TABLE `persona`
  ADD COLUMN `nombres`   VARCHAR(60) NULL AFTER `cedula`,
  ADD COLUMN `apellidos` VARCHAR(60) NULL AFTER `nombres`;

ALTER TABLE `persona`
  DROP COLUMN `nombre`;

-- ---------------------------------------------------------------------
-- Tratamiento: hora de inicio y fin de cada ciclo, necesarias para
-- validar que una silla no tenga dos ciclos cruzados (RN1).
-- ---------------------------------------------------------------------
ALTER TABLE `tratamiento`
  ADD COLUMN `hora_inicio` TIME NULL AFTER `fecha`,
  ADD COLUMN `hora_fin`    TIME NULL AFTER `hora_inicio`;

CREATE INDEX `idx_tratamiento_silla_fecha`
  ON `tratamiento` (`codigo_silla`, `fecha`);

-- ---------------------------------------------------------------------
-- Relaciones N:M Estudio–Masa y Complicación–Estudio.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `estudio_masa` (
  `id_estudio` VARCHAR(20) NOT NULL,
  `id_masa`    VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_estudio`, `id_masa`),
  INDEX `id_masa` (`id_masa`),
  CONSTRAINT `estudio_masa_ibfk_1`
    FOREIGN KEY (`id_estudio`) REFERENCES `estudio` (`id_estudio`),
  CONSTRAINT `estudio_masa_ibfk_2`
    FOREIGN KEY (`id_masa`) REFERENCES `masa` (`id_masa`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS `complicacion_estudio` (
  `id_complicacion` VARCHAR(20) NOT NULL,
  `id_estudio`      VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_complicacion`, `id_estudio`),
  INDEX `id_estudio` (`id_estudio`),
  CONSTRAINT `complicacion_estudio_ibfk_1`
    FOREIGN KEY (`id_complicacion`) REFERENCES `complicacion` (`id_complicacion`),
  CONSTRAINT `complicacion_estudio_ibfk_2`
    FOREIGN KEY (`id_estudio`) REFERENCES `estudio` (`id_estudio`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- ---------------------------------------------------------------------
-- Otras operaciones DDL de referencia (no se ejecutan).
-- ---------------------------------------------------------------------
-- ALTER TABLE masa RENAME COLUMN tamano_cm3 TO volumen_cm3;
-- ALTER TABLE procedimiento MODIFY COLUMN nombre VARCHAR(150);
-- DROP INDEX idx_tratamiento_silla_fecha ON tratamiento;
-- DROP TABLE seguimiento_sintoma;
-- TRUNCATE TABLE seguimiento_sintoma;
