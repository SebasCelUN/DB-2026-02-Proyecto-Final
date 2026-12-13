-- =====================================================================
-- 02 DEFINICIÓN BD · 02_alter_cambios.sql
--
-- Qué hace: aplica sobre el esquema del parcial los cambios de diseño
-- del proyecto final (DDL: ALTER, CREATE, DROP).
-- Cada cambio responde a una necesidad real, explicada en su bloque.
--
-- Las restricciones (NOT NULL, CHECK, DEFAULT) NO están aquí: están en
-- 05_PL/01_constraints.sql, porque el tablero las ubica en la línea de PL.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- ---------------------------------------------------------------------
-- Cambio 1 · Persona: `nombre` se separa en `nombres` y `apellidos`
-- Por qué: así se registra a una persona en Colombia, y permite armar el
-- nombre completo con concatenación (ver fn_nombre_completo en 05_PL).
-- DDL usado: ALTER TABLE ... ADD COLUMN y ALTER TABLE ... DROP COLUMN.
-- ---------------------------------------------------------------------
ALTER TABLE `persona`
  ADD COLUMN `nombres`   VARCHAR(60) NULL AFTER `cedula`,
  ADD COLUMN `apellidos` VARCHAR(60) NULL AFTER `nombres`;

-- Si la tabla ya tuviera datos, primero se copiaría el nombre antiguo:
-- UPDATE persona SET nombres = nombre WHERE nombres IS NULL;

ALTER TABLE `persona`
  DROP COLUMN `nombre`;

-- ---------------------------------------------------------------------
-- Cambio 2 · Tratamiento: hora de inicio y hora de fin del ciclo
-- Por qué: la regla RN1 ("una silla no puede tener dos ciclos que se
-- crucen en el mismo horario") no se puede validar solo con la fecha.
-- DDL usado: ALTER TABLE ... ADD COLUMN.
-- ---------------------------------------------------------------------
ALTER TABLE `tratamiento`
  ADD COLUMN `hora_inicio` TIME NULL AFTER `fecha`,
  ADD COLUMN `hora_fin`    TIME NULL AFTER `hora_inicio`;

-- Índice para que la búsqueda de cruces por silla y fecha sea rápida.
-- DDL usado: CREATE INDEX.
CREATE INDEX `idx_tratamiento_silla_fecha`
  ON `tratamiento` (`codigo_silla`, `fecha`);

-- ---------------------------------------------------------------------
-- Cambio 3 · Corrección: tablas puente que faltaban en el script del parcial
-- Por qué: el informe del parcial define 27 tablas, entre ellas las
-- relaciones N:M "Estudio evalúa Masa" y "Complicación tiene Estudio",
-- pero el script exportado solo creó 25. Aquí se agregan las 2 que faltaban.
-- DDL usado: CREATE TABLE con PRIMARY KEY compuesta y FOREIGN KEY.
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
-- Ejemplos de DDL de mantenimiento (comentados a propósito).
-- Muestran otras formas de ALTER y DROP sin dañar la base instalada.
-- ---------------------------------------------------------------------
-- Renombrar una columna:
--   ALTER TABLE masa RENAME COLUMN tamano_cm3 TO volumen_cm3;
-- Cambiar el tipo de una columna:
--   ALTER TABLE procedimiento MODIFY COLUMN nombre VARCHAR(150);
-- Borrar un índice:
--   DROP INDEX idx_tratamiento_silla_fecha ON tratamiento;
-- Borrar una tabla (falla si otra tabla la referencia con FOREIGN KEY):
--   DROP TABLE seguimiento_sintoma;
-- Vaciar una tabla sin borrar su estructura:
--   TRUNCATE TABLE seguimiento_sintoma;
