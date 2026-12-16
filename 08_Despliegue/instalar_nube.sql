-- ================================================
-- Instalación en la nube (Aiven u otro MySQL 8 administrado)
-- Igual a instalar_todo.sql, pero los usuarios de la aplicación se crean
-- con host '%' en lugar de 'localhost', porque el servidor Node corre en
-- otro equipo (Render). Se genera con:
--   sed "s/'@'localhost'/'@'%'/g; s/host = 'localhost'/host = '%'/g" instalar_todo.sql
-- ==========================================================
-- ===============================================================
-- Instalación completa del esquema hospital
-- Tablas, constraints, funciones, triggers, procedimientos, tablas
-- flotantes, registros, roles, usuarios y permisos.
-- Elimina el esquema hospital si ya existe.
-- =====================================================

-- ##############################################################
-- 02_Definicion_BD/01_crear_tablas.sql
-- #####################################################################

-- =================================================
-- 02 Definición BD · Creación de tablas (DDL)
-- Crea el esquema hospital y sus tablas, claves primarias, claves
-- foráneas e índices. Script exportado desde MySQL Workbench.
-- ==================================================================

SET NAMES utf8mb4;

DROP SCHEMA IF EXISTS `hospital`;
SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0;
SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0;
SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

-- -------------------------------------------------------------------
-- Schema hospital
-- ---------------------------------------------------------
CREATE SCHEMA IF NOT EXISTS `hospital` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci ;
USE `hospital` ;


-- --------------------------------
-- Table `hospital`.`habitacion`
-- -------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`habitacion` (
  `id_habitacion` VARCHAR(20) NOT NULL,
  `piso` INT NULL DEFAULT NULL,
  PRIMARY KEY (`id_habitacion`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- --------------------------------------------
-- Table `hospital`.`zona_reposo`
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`zona_reposo` (
  `codigo_zona` VARCHAR(20) NOT NULL,
  `estado` VARCHAR(20) NULL DEFAULT NULL,
  `trendelenburg` TINYINT(1) NULL DEFAULT NULL,
  `id_habitacion` VARCHAR(20) NULL DEFAULT NULL,
  PRIMARY KEY (`codigo_zona`),
  INDEX `id_habitacion` (`id_habitacion` ASC) VISIBLE,
  CONSTRAINT `zona_reposo_ibfk_1`
   FOREIGN KEY (`id_habitacion`)
   REFERENCES `hospital`.`habitacion` (`id_habitacion`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------
-- Table `hospital`.`cama`
-- ----------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`cama` (
  `codigo_zona` VARCHAR(20) NOT NULL,
  `sistema_oxigeno_acoplado` TINYINT(1) NULL DEFAULT NULL,
  `ruedas` TINYINT(1) NULL DEFAULT NULL,
  `barandas` TINYINT(1) NULL DEFAULT NULL,
  PRIMARY KEY (`codigo_zona`),
  CONSTRAINT `cama_ibfk_1`
   FOREIGN KEY (`codigo_zona`)
   REFERENCES `hospital`.`zona_reposo` (`codigo_zona`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- --------------------------------------------------------
-- Table `hospital`.`persona`
-- -----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`persona` (
  `cedula` VARCHAR(20) NOT NULL,
  `nombre` VARCHAR(100) NULL DEFAULT NULL,
  `fecha_nacimiento` DATE NULL DEFAULT NULL,
  `sexo` VARCHAR(20) NULL DEFAULT NULL,
  PRIMARY KEY (`cedula`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- -------------------------------------------------------------------
-- Table `hospital`.`paciente`
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`paciente` (
  `cedula` VARCHAR(20) NOT NULL,
  `eps` VARCHAR(50) NULL DEFAULT NULL,
  `tipo_sangre` VARCHAR(5) NULL DEFAULT NULL,
  PRIMARY KEY (`cedula`),
  CONSTRAINT `paciente_ibfk_1`
   FOREIGN KEY (`cedula`)
   REFERENCES `hospital`.`persona` (`cedula`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;
-- -----------------------------------
-- Table `hospital`.`hospitalizacion`
-- ----------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`hospitalizacion` (
  `id_hospitalizacion` VARCHAR(20) NOT NULL,
  `num_registro` VARCHAR(50) NULL DEFAULT NULL,
  `fecha_ingreso` DATE NULL DEFAULT NULL,
  `tipo_ingreso` VARCHAR(50) NULL DEFAULT NULL,
  `plan` VARCHAR(50) NULL DEFAULT NULL,
  `estado` VARCHAR(20) NULL DEFAULT NULL,
  `cedula_paciente` VARCHAR(20) NOT NULL,
  `codigo_cama` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_hospitalizacion`),
  UNIQUE INDEX `num_registro` (`num_registro` ASC) VISIBLE,
  INDEX `cedula_paciente` (`cedula_paciente` ASC) VISIBLE,
  INDEX `codigo_cama` (`codigo_cama` ASC) VISIBLE,
  CONSTRAINT `hospitalizacion_ibfk_1`
    FOREIGN KEY (`cedula_paciente`)
    REFERENCES `hospital`.`paciente` (`cedula`),
  CONSTRAINT `hospitalizacion_ibfk_2`
    FOREIGN KEY (`codigo_cama`)
    REFERENCES `hospital`.`cama` (`codigo_zona`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- --------------------------------------
-- Table `hospital`.`cirugia`
-- -----------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`cirugia` (
  `id_cirugia` VARCHAR(20) NOT NULL,
  `fecha` DATE NULL DEFAULT NULL,
  `descripcion` TEXT NULL DEFAULT NULL,
  `realizada` TINYINT(1) NULL DEFAULT NULL,
  `id_hospitalizacion` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_cirugia`),
  INDEX `id_hospitalizacion` (`id_hospitalizacion` ASC) VISIBLE,
  CONSTRAINT `cirugia_ibfk_1`
    FOREIGN KEY (`id_hospitalizacion`)
    REFERENCES `hospital`.`hospitalizacion` (`id_hospitalizacion`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- -----------------------------------------
-- Table `hospital`.`masa`
-- -----------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`masa` (
  `id_masa` VARCHAR(20) NOT NULL,
  `localizacion` VARCHAR(100) NULL DEFAULT NULL,
  `naturaleza` VARCHAR(30) NULL DEFAULT NULL,
  `tamano_cm3` DECIMAL(10,2) NULL DEFAULT NULL,
  `fecha_deteccion` DATE NULL DEFAULT NULL,
  `estado_extraccion` VARCHAR(30) NULL DEFAULT NULL,
  `cedula_paciente` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_masa`),
  INDEX `cedula_paciente` (`cedula_paciente` ASC) VISIBLE,
  CONSTRAINT `masa_ibfk_1`
    FOREIGN KEY (`cedula_paciente`)
    REFERENCES `hospital`.`paciente` (`cedula`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------
-- Table `hospital`.`cirugia_masa`
-- ---------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS `hospital`.`cirugia_masa` (
  `id_cirugia` VARCHAR(20) NOT NULL,
  `id_masa` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_cirugia`, `id_masa`),
  INDEX `id_masa` (`id_masa` ASC) VISIBLE,
  CONSTRAINT `cirugia_masa_ibfk_1`
    FOREIGN KEY (`id_cirugia`)
    REFERENCES `hospital`.`cirugia` (`id_cirugia`),
  CONSTRAINT `cirugia_masa_ibfk_2`
    FOREIGN KEY (`id_masa`)
    REFERENCES `hospital`.`masa` (`id_masa`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- ---------------------------------------------------------------
-- Table `hospital`.`procedimiento`
-- ------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`procedimiento` (
  `codigo_procedimiento` VARCHAR(20) NOT NULL,
  `nombre` VARCHAR(100) NULL DEFAULT NULL,
  PRIMARY KEY (`codigo_procedimiento`),
  UNIQUE INDEX `nombre` (`nombre` ASC) VISIBLE)
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- -----------------------------------
-- Table `hospital`.`cirugia_procedimiento`
-- -----------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`cirugia_procedimiento` (
  `id_cirugia` VARCHAR(20) NOT NULL,
  `codigo_procedimiento` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_cirugia`, `codigo_procedimiento`),
  INDEX `codigo_procedimiento` (`codigo_procedimiento` ASC) VISIBLE,
  CONSTRAINT `cirugia_procedimiento_ibfk_1`
    FOREIGN KEY (`id_cirugia`)
    REFERENCES `hospital`.`cirugia` (`id_cirugia`),
  CONSTRAINT `cirugia_procedimiento_ibfk_2`
    FOREIGN KEY (`codigo_procedimiento`)
    REFERENCES `hospital`.`procedimiento` (`codigo_procedimiento`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- -------------------------------------------------------------------
-- Table `hospital`.`complicacion`
-- -----------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`complicacion` (
  `id_complicacion` VARCHAR(20) NOT NULL,
  `tipo` VARCHAR(50) NULL DEFAULT NULL,
  `fecha` DATE NULL DEFAULT NULL,
  `descripcion` TEXT NULL DEFAULT NULL,
  `resuelta` TINYINT(1) NULL DEFAULT NULL,
  `id_hospitalizacion` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_complicacion`),
  INDEX `id_hospitalizacion` (`id_hospitalizacion` ASC) VISIBLE,
  CONSTRAINT `complicacion_ibfk_1`
    FOREIGN KEY (`id_hospitalizacion`)
    REFERENCES `hospital`.`hospitalizacion` (`id_hospitalizacion`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- ----------------------------------
-- Table `hospital`.`diagnostico`
-- ---------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`diagnostico` (
  `codigo_cie10` VARCHAR(20) NOT NULL,
  `descripcion` TEXT NULL DEFAULT NULL,
  PRIMARY KEY (`codigo_cie10`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;


-- ------------------------------------------------------------------
-- Table `hospital`.`egreso`
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`egreso` (
  `id_egreso` VARCHAR(20) NOT NULL,
  `fecha_egreso` DATE NULL DEFAULT NULL,

  `destino` VARCHAR(50) NULL DEFAULT NULL,
  `condicion` TEXT NULL DEFAULT NULL,
  `id_hospitalizacion` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_egreso`),
  UNIQUE INDEX `id_hospitalizacion` (`id_hospitalizacion` ASC) VISIBLE,
  CONSTRAINT `egreso_ibfk_1`
    FOREIGN KEY (`id_hospitalizacion`)
    REFERENCES `hospital`.`hospitalizacion` (`id_hospitalizacion`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- -------------------------------------------------------
-- Table `hospital`.`estudio`
-- ---------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`estudio` (
  `id_estudio` VARCHAR(20) NOT NULL,
  `tipo` VARCHAR(50) NULL DEFAULT NULL,
  `fecha_solicitud` DATE NULL DEFAULT NULL,
  `descripcion` TEXT NULL DEFAULT NULL,
  `estado` VARCHAR(20) NULL DEFAULT NULL,
  `resultado` TEXT NULL DEFAULT NULL,
  `cedula_paciente` VARCHAR(20) NOT NULL,
  `id_hospitalizacion` VARCHAR(20) NULL DEFAULT NULL,
  PRIMARY KEY (`id_estudio`),
  INDEX `cedula_paciente` (`cedula_paciente` ASC) VISIBLE,
  INDEX `id_hospitalizacion` (`id_hospitalizacion` ASC) VISIBLE,
  CONSTRAINT `estudio_ibfk_1`
    FOREIGN KEY (`cedula_paciente`)
    REFERENCES `hospital`.`paciente` (`cedula`),
  CONSTRAINT `estudio_ibfk_2`
    FOREIGN KEY (`id_hospitalizacion`)
    REFERENCES `hospital`.`hospitalizacion` (`id_hospitalizacion`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------
-- Table `hospital`.`hospitalizacion_diagnostico`
CREATE TABLE IF NOT EXISTS `hospital`.`hospitalizacion_diagnostico` (
  `id_hospitalizacion` VARCHAR(20) NOT NULL,
  `codigo_cie10` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_hospitalizacion`, `codigo_cie10`),
  INDEX `codigo_cie10` (`codigo_cie10` ASC) VISIBLE,
  CONSTRAINT `hospitalizacion_diagnostico_ibfk_1`
    FOREIGN KEY (`id_hospitalizacion`)
    REFERENCES `hospital`.`hospitalizacion` (`id_hospitalizacion`),
  CONSTRAINT `hospitalizacion_diagnostico_ibfk_2`
    FOREIGN KEY (`codigo_cie10`)
    REFERENCES `hospital`.`diagnostico` (`codigo_cie10`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;


-- -------------------------------------
-- Table `hospital`.`medico`
CREATE TABLE IF NOT EXISTS `hospital`.`medico` (
  `cedula` VARCHAR(20) NOT NULL,
  `registro_medico` VARCHAR(50) NULL DEFAULT NULL,
  `especialidad` VARCHAR(50) NULL DEFAULT NULL,
  `cargo` VARCHAR(20) NULL DEFAULT NULL,
  PRIMARY KEY (`cedula`),
  UNIQUE INDEX `registro_medico` (`registro_medico` ASC) VISIBLE,
  CONSTRAINT `medico_ibfk_1`
    FOREIGN KEY (`cedula`)
    REFERENCES `hospital`.`persona` (`cedula`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------
-- Table `hospital`.`medico_cirugia`
-- ---------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`medico_cirugia` (
  `cedula_medico` VARCHAR(20) NOT NULL,
  `id_cirugia` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`cedula_medico`, `id_cirugia`),
  INDEX `id_cirugia` (`id_cirugia` ASC) VISIBLE,
  CONSTRAINT `medico_cirugia_ibfk_1`
    FOREIGN KEY (`cedula_medico`)

    REFERENCES `hospital`.`medico` (`cedula`),
  CONSTRAINT `medico_cirugia_ibfk_2`
    FOREIGN KEY (`id_cirugia`)
    REFERENCES `hospital`.`cirugia` (`id_cirugia`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- ---------------------------------------------------------------
-- Table `hospital`.`medico_hospitalizacion`
-- ---------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`medico_hospitalizacion` (
  `cedula_medico` VARCHAR(20) NOT NULL,
  `id_hospitalizacion` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`cedula_medico`, `id_hospitalizacion`),
  INDEX `id_hospitalizacion` (`id_hospitalizacion` ASC) VISIBLE,
  CONSTRAINT `medico_hospitalizacion_ibfk_1`
    FOREIGN KEY (`cedula_medico`)
    REFERENCES `hospital`.`medico` (`cedula`),
  CONSTRAINT `medico_hospitalizacion_ibfk_2`
    FOREIGN KEY (`id_hospitalizacion`)
    REFERENCES `hospital`.`hospitalizacion` (`id_hospitalizacion`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- -----------------------------------------------------------------------
-- Table `hospital`.`pendiente`
-- ----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`pendiente` (
  `id_pendiente` VARCHAR(20) NOT NULL,
  `descripcion` TEXT NULL DEFAULT NULL,
  `fecha_registro` DATE NULL DEFAULT NULL,
  `cumplido` TINYINT(1) NULL DEFAULT NULL,
  `id_hospitalizacion` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_pendiente`),
  INDEX `id_hospitalizacion` (`id_hospitalizacion` ASC) VISIBLE,
  CONSTRAINT `pendiente_ibfk_1`
    FOREIGN KEY (`id_hospitalizacion`)
    REFERENCES `hospital`.`hospitalizacion` (`id_hospitalizacion`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- -----------------------------------------------------------
-- Table `hospital`.`persona_telefono`
-- -----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`persona_telefono` (
  `cedula` VARCHAR(20) NOT NULL,
  `telefono` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`cedula`, `telefono`),
  CONSTRAINT `persona_telefono_ibfk_1`
    FOREIGN KEY (`cedula`)
    REFERENCES `hospital`.`persona` (`cedula`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- -----------------------------------------------
-- Table `hospital`.`silla`
CREATE TABLE IF NOT EXISTS `hospital`.`silla` (
  `codigo_zona` VARCHAR(20) NOT NULL,
  `calefaccion` TINYINT(1) NULL DEFAULT NULL,
  `reclinable` TINYINT(1) NULL DEFAULT NULL,
  `puertos_carga` TINYINT(1) NULL DEFAULT NULL,
  `apoya_brazos` TINYINT(1) NULL DEFAULT NULL,
  PRIMARY KEY (`codigo_zona`),
  CONSTRAINT `silla_ibfk_1`
    FOREIGN KEY (`codigo_zona`)
    REFERENCES `hospital`.`zona_reposo` (`codigo_zona`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- ---------------------------------------------------------
-- Table `hospital`.`tratamiento`
-- ----------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`tratamiento` (
  `id_ciclo` VARCHAR(20) NOT NULL,
  `fecha` DATE NULL DEFAULT NULL,
  `tipo_ciclo` VARCHAR(50) NULL DEFAULT NULL,
  `protocolo_quimioterapia` VARCHAR(50) NULL DEFAULT NULL,
  `estado` VARCHAR(20) NULL DEFAULT NULL,
  `cedula_paciente` VARCHAR(20) NOT NULL,
  `cedula_medico` VARCHAR(20) NOT NULL,
  `codigo_silla` VARCHAR(20) NOT NULL,
  `codigo_cie10` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_ciclo`),
  INDEX `cedula_paciente` (`cedula_paciente` ASC) VISIBLE,
  INDEX `cedula_medico` (`cedula_medico` ASC) VISIBLE,
  INDEX `codigo_silla` (`codigo_silla` ASC) VISIBLE,
  INDEX `codigo_cie10` (`codigo_cie10` ASC) VISIBLE,
  CONSTRAINT `tratamiento_ibfk_1`
    FOREIGN KEY (`cedula_paciente`)
    REFERENCES `hospital`.`paciente` (`cedula`),
  CONSTRAINT `tratamiento_ibfk_2`
    FOREIGN KEY (`cedula_medico`)
    REFERENCES `hospital`.`medico` (`cedula`),
  CONSTRAINT `tratamiento_ibfk_3`
    FOREIGN KEY (`codigo_silla`)
    REFERENCES `hospital`.`silla` (`codigo_zona`),
  CONSTRAINT `tratamiento_ibfk_4`
    FOREIGN KEY (`codigo_cie10`)
    REFERENCES `hospital`.`diagnostico` (`codigo_cie10`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;


-- -----------------------------------------------------
-- Table `hospital`.`seguimiento_post_cita`
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`seguimiento_post_cita` (
  `id_seguimiento` VARCHAR(20) NOT NULL,
  `fecha_salida` DATE NULL DEFAULT NULL,
  `destino_salida` VARCHAR(50) NULL DEFAULT NULL,
  `id_ciclo` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`id_seguimiento`),
  UNIQUE INDEX `id_ciclo` (`id_ciclo` ASC) VISIBLE,
  CONSTRAINT `seguimiento_post_cita_ibfk_1`
    FOREIGN KEY (`id_ciclo`)
    REFERENCES `hospital`.`tratamiento` (`id_ciclo`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- -----------------------------------------
-- Table `hospital`.`seguimiento_sintoma`
-- ---------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`seguimiento_sintoma` (
  `id_seguimiento` VARCHAR(20) NOT NULL,
  `sintoma` VARCHAR(50) NOT NULL,
  PRIMARY KEY (`id_seguimiento`, `sintoma`),
  CONSTRAINT `seguimiento_sintoma_ibfk_1`
    FOREIGN KEY (`id_seguimiento`)
    REFERENCES `hospital`.`seguimiento_post_cita` (`id_seguimiento`))
ENGINE = InnoDB
DEFAULT CHARACTER SET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

SET SQL_MODE=@OLD_SQL_MODE;
SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS;
SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS;


-- ####################################################
-- 02_Definicion_BD/02_alter_tablas.sql
-- ###############################################################


-- ================================================
-- 02 Definición BD · Modificación de tablas (DDL)
-- ALTER TABLE, CREATE INDEX y CREATE TABLE sobre el esquema base.
-- =========================================

SET NAMES utf8mb4;
USE `hospital`;

-- -----------------------------------------------
-- Persona: el nombre se registra como nombres y apellidos.
-- --------------------------------------------------------
ALTER TABLE `persona`
  ADD COLUMN `nombres`   VARCHAR(60) NULL AFTER `cedula`,
  ADD COLUMN `apellidos` VARCHAR(60) NULL AFTER `nombres`;

ALTER TABLE `persona`
  DROP COLUMN `nombre`;

-- ----------------------------------------
-- Tratamiento: hora de inicio y fin de cada ciclo, necesarias para
-- validar que una silla no tenga dos ciclos cruzados (RN1).
ALTER TABLE `tratamiento`
  ADD COLUMN `hora_inicio` TIME NULL AFTER `fecha`, ADD COLUMN `hora_fin`    TIME NULL AFTER `hora_inicio`;

CREATE INDEX `idx_tratamiento_silla_fecha`
  ON `tratamiento` (`codigo_silla`, `fecha`);

-- -----------------------------
-- Relaciones N:M Estudio–Masa y Complicación–Estudio.
-- ---------------------------------------------------------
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

-- ---------------------------------------------------------
-- Otras operaciones DDL de referencia (no se ejecutan).
-- ---------------------------------------------------
-- ALTER TABLE masa RENAME COLUMN tamano_cm3 TO volumen_cm3;
-- ALTER TABLE procedimiento MODIFY COLUMN nombre VARCHAR(150);
-- DROP INDEX idx_tratamiento_silla_fecha ON tratamiento;
-- DROP TABLE seguimiento_sintoma;
-- TRUNCATE TABLE seguimiento_sintoma;

-- ##############################
-- 05_PL/01_constraints.sql
-- ##################################################################

-- ====================================================================
-- 05 PL · Constraints
-- NOT NULL, DEFAULT y CHECK. Las claves primarias, foráneas y UNIQUE
-- están definidas en 02_Definicion_BD.
-- ==========================================================

SET NAMES utf8mb4;
USE `hospital`;

-- --------------------------------------------------------
-- Personas
-- --------------------------------------------------
-- Paciente sin identificar: nombre por defecto 'NN'.
ALTER TABLE `persona`
  MODIFY `nombres`   VARCHAR(60) NOT NULL DEFAULT 'NN',
  MODIFY `apellidos` VARCHAR(60) NOT NULL DEFAULT 'NN',
  ADD CONSTRAINT `chk_persona_sexo`
    CHECK (`sexo` IN ('F', 'M', 'I'));


ALTER TABLE `paciente`
  ADD CONSTRAINT `chk_paciente_tipo_sangre`
    CHECK (`tipo_sangre` IN ('O+','O-','A+','A-','B+','B-','AB+','AB-'));
ALTER TABLE `medico`
  MODIFY `registro_medico` VARCHAR(50) NOT NULL,
  MODIFY `especialidad`    VARCHAR(50) NOT NULL,
  MODIFY `cargo`           VARCHAR(20) NOT NULL,
  ADD CONSTRAINT `chk_medico_cargo`
    CHECK (`cargo` IN ('especialista', 'residente'));

-- -------------------------------------------------------
-- Infraestructura
-- ------------------------------------
ALTER TABLE `habitacion`
  MODIFY `piso` INT NOT NULL,
  ADD CONSTRAINT `chk_habitacion_piso` CHECK (`piso` > 0);

SET FOREIGN_KEY_CHECKS = 0;
ALTER TABLE `zona_reposo`
  MODIFY `estado`        VARCHAR(20) NOT NULL DEFAULT 'disponible',
  MODIFY `trendelenburg` TINYINT(1)  NOT NULL DEFAULT 0,
  MODIFY `id_habitacion` VARCHAR(20) NOT NULL,
  ADD CONSTRAINT `chk_zona_estado`
    CHECK (`estado` IN ('disponible', 'ocupada', 'mantenimiento'));
SET FOREIGN_KEY_CHECKS = 1;

-- ------------------------------------------------------------
-- Hospitalización y egreso
-- ------------------------------------------------------------------------
ALTER TABLE `hospitalizacion`
  MODIFY `num_registro`  VARCHAR(50) NOT NULL,
  MODIFY `fecha_ingreso` DATE        NOT NULL,
  MODIFY `tipo_ingreso`  VARCHAR(50) NOT NULL,
  MODIFY `estado`        VARCHAR(20) NOT NULL DEFAULT 'activa',
  ADD CONSTRAINT `chk_hosp_tipo_ingreso`
    CHECK (`tipo_ingreso` IN ('cirugia', 'complicacion', 'manejo_dolor', 'cuidado_paliativo')),
  ADD CONSTRAINT `chk_hosp_estado`
    CHECK (`estado` IN ('activa', 'egresada'));

ALTER TABLE `egreso`
  MODIFY `fecha_egreso` DATE        NOT NULL,
  MODIFY `destino`      VARCHAR(50) NOT NULL,
  ADD CONSTRAINT `chk_egreso_destino`
    CHECK (`destino` IN ('casa', 'ciudad_origen', 'rehabilitacion', 'remision'));

ALTER TABLE `pendiente`
  MODIFY `descripcion`    TEXT       NOT NULL,
  MODIFY `fecha_registro` DATE       NOT NULL,
  MODIFY `cumplido`       TINYINT(1) NOT NULL DEFAULT 0,
  ADD CONSTRAINT `chk_pendiente_cumplido` CHECK (`cumplido` IN (0, 1));

-- -------------------------------
-- Tratamiento (ciclos de quimioterapia)
-- -------------------------------------------------------------------
ALTER TABLE `tratamiento`
  MODIFY `fecha`       DATE        NOT NULL,
  MODIFY `hora_inicio` TIME        NOT NULL,
  MODIFY `hora_fin`    TIME        NOT NULL,
  MODIFY `estado`      VARCHAR(20) NOT NULL DEFAULT 'programado',
  ADD CONSTRAINT `chk_tratamiento_horas`
    CHECK (`hora_fin` > `hora_inicio`),
  ADD CONSTRAINT `chk_tratamiento_estado`
    CHECK (`estado` IN ('programado', 'aplicado', 'cancelado'));

ALTER TABLE `seguimiento_post_cita` MODIFY `fecha_salida` DATE NOT NULL;
-- --------------------------------------------------------------
-- Cirugías
ALTER TABLE `procedimiento` MODIFY `nombre` VARCHAR(100) NOT NULL;


ALTER TABLE `cirugia`
  MODIFY `fecha`     DATE       NOT NULL,
  MODIFY `realizada` TINYINT(1) NOT NULL DEFAULT 0,
  ADD CONSTRAINT `chk_cirugia_realizada` CHECK (`realizada` IN (0, 1));

-- ------------------------------------------------
-- Seguimiento: complicaciones, estudios y masas
-- -------------------------------------------------
ALTER TABLE `complicacion`
  MODIFY `tipo`     VARCHAR(50) NOT NULL,
  MODIFY `fecha`    DATE        NOT NULL,
  MODIFY `resuelta` TINYINT(1)  NOT NULL DEFAULT 0,
  ADD CONSTRAINT `chk_complicacion_resuelta` CHECK (`resuelta` IN (0, 1));

ALTER TABLE `estudio`
  MODIFY `tipo`            VARCHAR(50) NOT NULL,
  MODIFY `fecha_solicitud` DATE        NOT NULL,
  MODIFY `estado`          VARCHAR(20) NOT NULL DEFAULT 'pendiente',
  ADD CONSTRAINT `chk_estudio_tipo`
    CHECK (`tipo` IN ('laboratorio', 'imagen', 'patologia', 'cultivo')),
  ADD CONSTRAINT `chk_estudio_estado`
    CHECK (`estado` IN ('pendiente', 'con_resultado')),
  ADD CONSTRAINT `chk_estudio_resultado`
    CHECK (`estado` = 'pendiente' OR `resultado` IS NOT NULL);

ALTER TABLE `masa`
  MODIFY `localizacion`      VARCHAR(100) NOT NULL,
  MODIFY `naturaleza`        VARCHAR(30)  NOT NULL DEFAULT 'sin_determinar',
  MODIFY `fecha_deteccion`   DATE         NOT NULL,
  MODIFY `estado_extraccion` VARCHAR(30)  NOT NULL DEFAULT 'sin_extraer',
  ADD CONSTRAINT `chk_masa_naturaleza`
    CHECK (`naturaleza` IN ('maligna', 'benigna', 'sin_determinar')),
  ADD CONSTRAINT `chk_masa_extraccion`
    CHECK (`estado_extraccion` IN ('sin_extraer', 'extraida_parcial', 'extraida_total', 'no_requiere')),
  ADD CONSTRAINT `chk_masa_tamano`
    CHECK (`tamano_cm3` IS NULL OR `tamano_cm3` > 0);

-- ###########################################################
-- 05_PL/02_funciones.sql
-- ###########################################################

-- =======================================
-- 05 PL · Funciones y concatenación
-- Atributos derivados: fn_edad, fn_dias_estancia, fn_dias_desde_inicio.
-- Concatenación:       fn_nombre_completo, fn_ubicacion.
-- Regla RN5:           fn_bloqueos_egreso.
-- ==================================================================

SET NAMES utf8mb4;
USE `hospital`;

DROP FUNCTION IF EXISTS fn_edad;
DROP FUNCTION IF EXISTS fn_dias_estancia;
DROP FUNCTION IF EXISTS fn_dias_desde_inicio;
DROP FUNCTION IF EXISTS fn_nombre_completo;
DROP FUNCTION IF EXISTS fn_ubicacion;
DROP FUNCTION IF EXISTS fn_bloqueos_egreso;

DELIMITER $$

-- -------------------------------------------------------
-- fn_edad: edad en años cumplidos.
CREATE FUNCTION fn_edad(p_fecha_nacimiento DATE)
RETURNS INT
NOT DETERMINISTIC
NO SQL
BEGIN
  IF p_fecha_nacimiento IS NULL THEN
    RETURN NULL;
  END IF;
  RETURN TIMESTAMPDIFF(YEAR, p_fecha_nacimiento, CURDATE());
END$$

-- ------------------------------------------
-- fn_dias_estancia: días de hospitalización hasta el egreso o hasta hoy.
CREATE FUNCTION fn_dias_estancia(p_id_hospitalizacion VARCHAR(20))
RETURNS INT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
  DECLARE v_ingreso DATE;
  DECLARE v_egreso  DATE;

  SELECT h.fecha_ingreso, e.fecha_egreso
    INTO v_ingreso, v_egreso
  FROM hospitalizacion h
  LEFT JOIN egreso e ON e.id_hospitalizacion = h.id_hospitalizacion
  WHERE h.id_hospitalizacion = p_id_hospitalizacion;

  RETURN DATEDIFF(COALESCE(v_egreso, CURDATE()), v_ingreso);
END$$


-- ------------------------------------------------------------
-- fn_dias_desde_inicio: días transcurridos desde un ciclo.
-- ----------------------------------------------
CREATE FUNCTION fn_dias_desde_inicio(p_fecha DATE)
RETURNS INT
NOT DETERMINISTIC
NO SQL
BEGIN
  RETURN DATEDIFF(CURDATE(), p_fecha);
END$$

-- ----------------------------------------
-- fn_nombre_completo: nombres y apellidos (CONCAT).
-- Ejemplo: fn_nombre_completo('52123456') -> 'Laura Marcela Rincón Pardo'
-- ---------------------------------------------------------
CREATE FUNCTION fn_nombre_completo(p_cedula VARCHAR(20))
RETURNS VARCHAR(125)
DETERMINISTIC
READS SQL DATA
BEGIN
  DECLARE v_nombre VARCHAR(125);

  SELECT CONCAT(nombres, ' ', apellidos)
    INTO v_nombre
  FROM persona
  WHERE cedula = p_cedula;

  RETURN v_nombre;
END$$

-- -------------------------------------------------------------------
-- fn_ubicacion: piso, habitación y zona de reposo (CONCAT y CONCAT_WS).
-- Ejemplo: fn_ubicacion('912B') -> 'Piso 9 - Hab. 912 - Cama 912B'
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_ubicacion(p_codigo_zona VARCHAR(20))
RETURNS VARCHAR(100)
DETERMINISTIC
READS SQL DATA
BEGIN
  DECLARE v_texto VARCHAR(100);

  SELECT CONCAT_WS(' - ',
           CONCAT('Piso ', h.piso),
           CONCAT('Hab. ', h.id_habitacion),
           CONCAT(IF(c.codigo_zona IS NOT NULL, 'Cama ', 'Silla '), z.codigo_zona))
    INTO v_texto
  FROM zona_reposo z
  JOIN habitacion h ON h.id_habitacion = z.id_habitacion
  LEFT JOIN cama c  ON c.codigo_zona   = z.codigo_zona
  WHERE z.codigo_zona = p_codigo_zona;

  RETURN v_texto;
END$$

-- ----------------------------------------------
-- fn_bloqueos_egreso: pendientes sin cumplir + estudios sin resultado +
-- cirugías sin realizar de una hospitalización (0 = puede egresar).
-- ------------------------------
CREATE FUNCTION fn_bloqueos_egreso(p_id_hospitalizacion VARCHAR(20))
RETURNS INT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
  RETURN
      (SELECT COUNT(*) FROM pendiente
        WHERE id_hospitalizacion = p_id_hospitalizacion AND cumplido = 0)
    + (SELECT COUNT(*) FROM estudio
        WHERE id_hospitalizacion = p_id_hospitalizacion AND estado = 'pendiente')
    + (SELECT COUNT(*) FROM cirugia
        WHERE id_hospitalizacion = p_id_hospitalizacion AND realizada = 0);
END$$
DELIMITER ;

-- ##############################################################
-- 05_PL/03_triggers.sql
-- #################################################################

-- ======================================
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
-- =======================================================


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

-- ---------------------------------------------
-- NN: cédula NN-0001, NN-0002, ... y nombre 'NN' si no se registran.
-- ----------------------------------------------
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

-- ------------------------------------------------------
-- Tratamiento: RN1 y RN3
-- -------------------------------------------------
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

-- ---------------------------------------------------------------
-- Hospitalización: RN2 y RN3
-- -------------------------------------------------------------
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

-- ----------------------------------------------------------------
-- Masa: RN4
-- ---------------------------------------------------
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

-- -----------------------------------------------------------------
-- Egreso: RN5
-- ----------------------------------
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

-- #####################################################################
-- 05_PL/04_procedimientos.sql
-- #########################################


-- =================================================================
-- 05 PL · Procedimientos almacenados
-- sp_registrar_paciente: registro de persona, paciente y teléfono.
-- sp_hospitalizar:       ingreso de un paciente a una cama.
-- sp_trasladar_paciente: cambio de cama de una hospitalización activa.
-- sp_programar_ciclo:    programación de un ciclo de quimioterapia.
-- sp_dar_egreso:         cierre de una hospitalización (valida RN5).
-- Cada procedimiento se ejecuta como una transacción.
-- ================================

SET NAMES utf8mb4;
USE `hospital`;

DROP PROCEDURE IF EXISTS sp_registrar_paciente;
DROP PROCEDURE IF EXISTS sp_hospitalizar;
DROP PROCEDURE IF EXISTS sp_trasladar_paciente;
DROP PROCEDURE IF EXISTS sp_programar_ciclo;
DROP PROCEDURE IF EXISTS sp_dar_egreso;

DELIMITER $$

-- -------------------------------------------
-- sp_registrar_paciente
--   Registra la persona, el paciente y su teléfono. Si la cédula es NULL
--   se registra como paciente sin identificar y devuelve la cédula NN.
-- Ejemplo:
--   CALL sp_registrar_paciente('1015432198', 'María Fernanda', 'López Guerrero',
--        '1979-05-17', 'F', 'Sura', 'A+', '3216549870', @cedula);
-- ------------------------------
CREATE PROCEDURE sp_registrar_paciente(
  IN  p_cedula           VARCHAR(20),
  IN  p_nombres          VARCHAR(60),
  IN  p_apellidos        VARCHAR(60),
  IN  p_fecha_nacimiento DATE,
  IN  p_sexo             VARCHAR(20),
  IN  p_eps              VARCHAR(50),
  IN  p_tipo_sangre      VARCHAR(5),
  IN  p_telefono         VARCHAR(20),
  OUT p_cedula_registrada VARCHAR(20)
)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;


  INSERT INTO persona (cedula, nombres, apellidos, fecha_nacimiento, sexo)
  VALUES (p_cedula, p_nombres, p_apellidos, p_fecha_nacimiento, p_sexo);

  IF p_cedula IS NULL OR TRIM(p_cedula) = '' THEN
    SELECT MAX(cedula) INTO p_cedula_registrada
    FROM persona
    WHERE cedula LIKE 'NN-%';
  ELSE
    SET p_cedula_registrada = p_cedula;
  END IF;

  INSERT INTO paciente (cedula, eps, tipo_sangre)
  VALUES (p_cedula_registrada, p_eps, p_tipo_sangre);

  IF p_telefono IS NOT NULL THEN
    INSERT INTO persona_telefono (cedula, telefono)
    VALUES (p_cedula_registrada, p_telefono);
  END IF;

  COMMIT;
END$$

-- ----------------------------------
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

-- ----------------------------------------------
-- sp_trasladar_paciente
--   Cambia la cama de una hospitalización activa (los triggers validan
--   RN2 y RN3 en la cama nueva), libera la anterior y ocupa la nueva.
-- Ejemplo:
--   CALL sp_trasladar_paciente('HOS-0010', '901A');
-- ---------------------------------------------------------------
CREATE PROCEDURE sp_trasladar_paciente(
  IN p_id_hospitalizacion VARCHAR(20),
  IN p_cama_nueva         VARCHAR(20)
)
BEGIN
  DECLARE v_estado      VARCHAR(20);
  DECLARE v_cama_actual VARCHAR(20);

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;


  SELECT estado, codigo_cama
    INTO v_estado, v_cama_actual
  FROM hospitalizacion
  WHERE id_hospitalizacion = p_id_hospitalizacion
  FOR UPDATE;


  IF v_estado IS NULL OR v_estado <> 'activa' THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Solo se puede trasladar una hospitalización activa.';
  ELSEIF v_cama_actual = p_cama_nueva THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'El paciente ya está en esa cama.';
  END IF;

  UPDATE hospitalizacion
     SET codigo_cama = p_cama_nueva
   WHERE id_hospitalizacion = p_id_hospitalizacion;


  UPDATE zona_reposo SET estado = 'disponible' WHERE codigo_zona = v_cama_actual;
  UPDATE zona_reposo SET estado = 'ocupada'    WHERE codigo_zona = p_cama_nueva;

  COMMIT;
END$$

-- --------------------------------------------------------------------
-- sp_programar_ciclo
--   Programa un ciclo de quimioterapia en una silla. Solo un médico
--   especialista puede ordenarlo; los triggers validan RN1 y RN3.
-- Ejemplo:
--   CALL sp_programar_ciclo('52123456', '80111222', '702-S1', 'C50.9',
--        '2026-12-22', '08:00', '12:00', 'adyuvante', 'Paclitaxel semanal', @ciclo);
-- ------------------------------------------------------------
CREATE PROCEDURE sp_programar_ciclo(
  IN  p_cedula_paciente VARCHAR(20),
  IN  p_cedula_medico   VARCHAR(20),
  IN  p_codigo_silla    VARCHAR(20),
  IN  p_codigo_cie10    VARCHAR(20),
  IN  p_fecha           DATE,
  IN  p_hora_inicio     TIME,
  IN  p_hora_fin        TIME,
  IN  p_tipo_ciclo      VARCHAR(50),
  IN  p_protocolo       VARCHAR(50),
  OUT p_id_ciclo        VARCHAR(20)
)
BEGIN
  DECLARE v_numero INT;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;


  IF NOT EXISTS (SELECT 1 FROM medico
                 WHERE cedula = p_cedula_medico AND cargo = 'especialista') THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Solo un médico especialista puede ordenar un ciclo de quimioterapia.';
  END IF;
  SELECT COALESCE(MAX(CAST(SUBSTRING(id_ciclo, 5) AS UNSIGNED)), 0) + 1
    INTO v_numero
  FROM tratamiento;

  SET p_id_ciclo = CONCAT('CIC-', LPAD(v_numero, 3, '0'));

  INSERT INTO tratamiento
    (id_ciclo, fecha, hora_inicio, hora_fin, tipo_ciclo, protocolo_quimioterapia, estado,
     cedula_paciente, cedula_medico, codigo_silla, codigo_cie10)
  VALUES
    (p_id_ciclo, p_fecha, p_hora_inicio, p_hora_fin, p_tipo_ciclo, p_protocolo, 'programado',
     p_cedula_paciente, p_cedula_medico, p_codigo_silla, p_codigo_cie10);

  COMMIT;
END$$

-- -----------------------------------------------------
-- sp_dar_egreso
--   Verifica que la hospitalización esté activa y sin pendientes, estudios
--   ni cirugías abiertas (RN5); registra el egreso, cierra la
--   hospitalización y libera la cama.
--   p_fecha_egreso NULL = fecha actual.
-- Ejemplo:
--   CALL sp_dar_egreso('HOS-0007', NULL, 'casa', 'Estable', @egreso);
-- --------------------------------------------------------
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

-- ###########################################
-- 04_SQL_Avanzado/02_tablas_flotantes.sql (tablas flotantes guardadas)
-- ####################################################################


-- ===========================================================
-- 04 SQL Avanzado · Tablas flotantes
-- 1. Tablas flotantes guardadas en la base (CREATE VIEW): 5.
-- 2. Tablas flotantes dentro de una consulta (subconsulta en el FROM): 5.
-- =================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- ============================================================
-- 1. Tablas flotantes guardadas (vistas)
-- ==================================================================

-- vista_censo: hospitalizaciones activas con paciente, ubicación,
-- diagnósticos, médicos, pendientes abiertos y si puede egresar.
-- Diagnósticos, médicos y pendientes se calculan en tablas flotantes
-- separadas para que cada una aporte una sola fila por hospitalización.
CREATE OR REPLACE VIEW vista_censo AS
SELECT
  h.id_hospitalizacion,
  h.num_registro,
  fn_ubicacion(h.codigo_cama)                  AS ubicacion,
  h.cedula_paciente,
  fn_nombre_completo(h.cedula_paciente)        AS paciente,
  fn_edad(p.fecha_nacimiento)                  AS edad,
  pa.eps,
  h.tipo_ingreso,
  h.plan,
  h.fecha_ingreso,
  fn_dias_estancia(h.id_hospitalizacion)       AS dias_estancia,
  dx.diagnosticos,
  md.medicos,
  COALESCE(pe.pendientes_abiertos, 0)          AS pendientes_abiertos,
  fn_bloqueos_egreso(h.id_hospitalizacion) = 0 AS puede_egresar
FROM hospitalizacion h
JOIN persona  p  ON p.cedula  = h.cedula_paciente
JOIN paciente pa ON pa.cedula = h.cedula_paciente
LEFT JOIN (
  SELECT id_hospitalizacion,
         GROUP_CONCAT(codigo_cie10 ORDER BY codigo_cie10 SEPARATOR ', ') AS diagnosticos
  FROM hospitalizacion_diagnostico
  GROUP BY id_hospitalizacion
) dx ON dx.id_hospitalizacion = h.id_hospitalizacion
LEFT JOIN (
  SELECT mh.id_hospitalizacion,
         GROUP_CONCAT(fn_nombre_completo(mh.cedula_medico) ORDER BY mh.cedula_medico SEPARATOR ', ') AS medicos
  FROM medico_hospitalizacion mh
  GROUP BY mh.id_hospitalizacion
) md ON md.id_hospitalizacion = h.id_hospitalizacion
LEFT JOIN (
  SELECT id_hospitalizacion, COUNT(*) AS pendientes_abiertos
  FROM pendiente
  WHERE cumplido = 0
  GROUP BY id_hospitalizacion
) pe ON pe.id_hospitalizacion = h.id_hospitalizacion
WHERE h.estado = 'activa';

-- vista_ocupacion: estado de cada cama y silla, sin datos clínicos.
CREATE OR REPLACE VIEW vista_ocupacion AS
SELECT
  z.codigo_zona,
  IF(c.codigo_zona IS NOT NULL, 'cama', 'silla') AS tipo,
  fn_ubicacion(z.codigo_zona)                    AS ubicacion,
  hab.piso,
  z.estado,
  h.num_registro,
  fn_nombre_completo(h.cedula_paciente)          AS paciente,
  h.fecha_ingreso
FROM zona_reposo z
JOIN habitacion hab ON hab.id_habitacion = z.id_habitacion
LEFT JOIN cama c    ON c.codigo_zona     = z.codigo_zona
LEFT JOIN hospitalizacion h
       ON h.codigo_cama = z.codigo_zona AND h.estado = 'activa';

-- vista_agenda_quimio: ciclos programados con paciente, silla y médico.
CREATE OR REPLACE VIEW vista_agenda_quimio AS
SELECT
  t.id_ciclo,
  t.fecha,
  t.hora_inicio,
  t.hora_fin,
  fn_ubicacion(t.codigo_silla)          AS silla,
  t.cedula_paciente,
  fn_nombre_completo(t.cedula_paciente) AS paciente,
  t.protocolo_quimioterapia,
  t.tipo_ciclo,
  t.codigo_cie10,
  fn_nombre_completo(t.cedula_medico)   AS medico
FROM tratamiento t
WHERE t.estado = 'programado';

-- vista_alertas_egreso: hospitalizaciones activas con lo que falta para
-- el egreso (RN5).
CREATE OR REPLACE VIEW vista_alertas_egreso AS
SELECT
  h.id_hospitalizacion,
  h.num_registro,
  fn_nombre_completo(h.cedula_paciente) AS paciente,
  fn_ubicacion(h.codigo_cama)           AS ubicacion,
  COALESCE(pe.total, 0)                 AS pendientes_sin_cumplir,
  COALESCE(es.total, 0)                 AS estudios_sin_resultado,
  COALESCE(ci.total, 0)                 AS cirugias_sin_realizar
FROM hospitalizacion h
LEFT JOIN (
  SELECT id_hospitalizacion, COUNT(*) AS total
  FROM pendiente WHERE cumplido = 0
  GROUP BY id_hospitalizacion
) pe ON pe.id_hospitalizacion = h.id_hospitalizacion
LEFT JOIN (
  SELECT id_hospitalizacion, COUNT(*) AS total
  FROM estudio WHERE estado = 'pendiente'
  GROUP BY id_hospitalizacion
) es ON es.id_hospitalizacion = h.id_hospitalizacion
LEFT JOIN (
  SELECT id_hospitalizacion, COUNT(*) AS total
  FROM cirugia WHERE realizada = 0
  GROUP BY id_hospitalizacion
) ci ON ci.id_hospitalizacion = h.id_hospitalizacion
WHERE h.estado = 'activa'
  AND COALESCE(pe.total, 0) + COALESCE(es.total, 0) + COALESCE(ci.total, 0) > 0;

-- vista_masas_pendientes: masas sin extraer con su cirugía programada, si existe.
CREATE OR REPLACE VIEW vista_masas_pendientes AS
SELECT
  m.id_masa,
  fn_nombre_completo(m.cedula_paciente) AS paciente,
  m.localizacion,
  m.naturaleza,
  m.tamano_cm3,
  m.fecha_deteccion,
  ci.id_cirugia,
  ci.fecha                              AS fecha_cirugia
FROM masa m
LEFT JOIN cirugia_masa cm ON cm.id_masa    = m.id_masa
LEFT JOIN cirugia ci      ON ci.id_cirugia = cm.id_cirugia AND ci.realizada = 0
WHERE m.estado_extraccion = 'sin_extraer';

-- #####################################################################
-- 03_SQL_Basico/01_datos.sql
-- #################################################

-- =======================================================
-- 03 SQL Básico · Carga de datos (DML)
-- Registros de prueba de la clínica (INSERT, UPDATE y CALL).
-- Fecha de referencia: 13 de diciembre de 2026.
-- Diagnósticos con códigos CIE-10.
-- =============================================

SET NAMES utf8mb4;
USE `hospital`;

-- -------------------------------------------------------
-- 1. Infraestructura
-- ------------------------------------------------------------------
INSERT INTO habitacion (id_habitacion, piso) VALUES
  ('701', 7),   -- sala de quimioterapia
  ('702', 7),   -- sala de quimioterapia
  ('801', 8), ('802', 8), ('803', 8),
  ('901', 9), ('902', 9), ('912', 9);

INSERT INTO zona_reposo (codigo_zona, estado, trendelenburg, id_habitacion) VALUES
  -- sillas
  ('701-S1', 'disponible',    0, '701'),
  ('701-S2', 'disponible',    0, '701'),
  ('701-S3', 'disponible',    1, '701'),
  ('701-S4', 'disponible',    0, '701'),
  ('702-S1', 'disponible',    1, '702'),
  ('702-S2', 'disponible',    0, '702'),
  ('702-S3', 'mantenimiento', 0, '702'),
  -- camas
  ('801A', 'disponible',    1, '801'),
  ('801B', 'disponible',    1, '801'),
  ('802A', 'disponible',    1, '802'),
  ('802B', 'disponible',    1, '802'),
  ('803A', 'mantenimiento', 1, '803'),
  ('803B', 'disponible',    1, '803'),
  ('901A', 'disponible',    1, '901'),
  ('901B', 'disponible',    1, '901'),
  ('902A', 'disponible',    1, '902'),
  ('912A', 'disponible',    1, '912'),
  ('912B', 'disponible',    1, '912');

INSERT INTO silla (codigo_zona, calefaccion, reclinable, puertos_carga, apoya_brazos) VALUES
  ('701-S1', 1, 1, 1, 1),
  ('701-S2', 1, 1, 0, 1),
  ('701-S3', 0, 1, 1, 1),
  ('701-S4', 0, 1, 0, 1),
  ('702-S1', 1, 1, 1, 1),
  ('702-S2', 1, 1, 1, 1),
  ('702-S3', 0, 0, 0, 1);

INSERT INTO cama (codigo_zona, sistema_oxigeno_acoplado, ruedas, barandas) VALUES
  ('801A', 1, 1, 1), ('801B', 1, 1, 1),
  ('802A', 1, 1, 1), ('802B', 0, 1, 1),
  ('803A', 1, 1, 0), ('803B', 1, 1, 1),
  ('901A', 1, 1, 1), ('901B', 1, 1, 1),
  ('902A', 0, 1, 1),
  ('912A', 1, 1, 1), ('912B', 1, 1, 1);

-- ---------------------------------------------------
-- 2. Personas, médicos y pacientes
-- --------------------------------------
INSERT INTO persona (cedula, nombres, apellidos, fecha_nacimiento, sexo) VALUES
  -- médicos
  ('80111222',   'Andrés Felipe',    'Gómez Ríos',        '1975-04-18', 'M'),
  ('52333444',   'Claudia Patricia', 'Moreno Silva',      '1971-08-02', 'F'),
  ('79555666',   'Jorge Iván',       'Castaño López',     '1962-01-23', 'M'),
  ('51777888',   'Mónica Alejandra', 'Duarte Pinzón',     '1969-11-30', 'F'),
  ('1020304050', 'Valentina',        'Ruiz Ospina',       '1994-06-14', 'F'),
  ('1019876543', 'Santiago',         'Herrera Díaz',      '1993-02-09', 'M'),
  ('1032456789', 'Camilo Andrés',    'Peña Vargas',       '1996-09-21', 'M'),
  -- pacientes
  ('52123456',   'Laura Marcela',    'Rincón Pardo',      '1974-03-12', 'F'),
  ('79456123',   'Carlos Alberto',   'Mejía Torres',      '1958-11-02', 'M'),
  ('41234567',   'Rosa Elena',       'Quintero Muñoz',    '1949-07-25', 'F'),
  ('1012345678', 'Daniel Esteban',   'Suárez Lozano',     '1995-01-30', 'M'),
  ('19876543',   'Héctor Julio',     'Ramírez Cifuentes', '1951-09-14', 'M'),
  ('63456789',   'Diana Carolina',   'Forero Acosta',     '1980-06-08', 'F'),
  ('80234567',   'Luis Fernando',    'Cárdenas Rojas',    '1966-12-19', 'M'),
  ('1023456789', 'Paula Andrea',     'Castillo Niño',     '1988-04-03', 'F'),
  ('20345678',   'Ana Beatriz',      'Salazar Gil',       '1945-02-27', 'F'),
  ('1098765432', 'Juan David',       'Ortiz Medina',      '2001-10-11', 'M');

-- Paciente sin identificar (NN): cédula y nombre asignados por trg_persona_nn.
INSERT INTO persona (cedula, sexo) VALUES (NULL, 'M');
SET @cedula_nn = (SELECT MAX(cedula) FROM persona WHERE cedula LIKE 'NN-%');

INSERT INTO persona_telefono (cedula, telefono) VALUES
  ('80111222', '3104567890'), ('52333444', '3157894561'), ('79555666', '3001237894'),
  ('51777888', '3112223344'), ('1020304050', '3209876543'), ('1019876543', '3134567812'),
  ('1032456789', '3186549873'),
  ('52123456', '3112345678'), ('52123456', '6017654321'),
  ('79456123', '3209871234'), ('41234567', '3145559090'), ('41234567', '3016668080'),
  ('1012345678', '3004443322'), ('19876543', '3123334455'), ('63456789', '3175556677'),
  ('80234567', '3168889900'), ('1023456789', '3051112233'), ('20345678', '3107778899'),
  ('1098765432', '3029990011');

INSERT INTO medico (cedula, registro_medico, especialidad, cargo) VALUES
  ('80111222',   'RM-11001', 'Oncología clínica',  'especialista'),
  ('52333444',   'RM-11002', 'Cirugía oncológica', 'especialista'),
  ('79555666',   'RM-11003', 'Hematooncología',    'especialista'),
  ('51777888',   'RM-11004', 'Cuidado paliativo',  'especialista'),
  ('1020304050', 'RM-22001', 'Oncología clínica',  'residente'),
  ('1019876543', 'RM-22002', 'Cirugía general',    'residente'),
  ('1032456789', 'RM-22003', 'Medicina interna',   'residente');


INSERT INTO paciente (cedula, eps, tipo_sangre) VALUES
  ('52123456',   'Sanitas',      'O+'),
  ('79456123',   'Nueva EPS',    'A+'),
  ('41234567',   'Compensar',    'B+'),
  ('1012345678', 'Sura',         'O-'),
  ('19876543',   'Salud Total',  'O+'),
  ('63456789',   'Famisanar',    'A-'),
  ('80234567',   'Nueva EPS',    'AB+'),
  ('1023456789', 'Sanitas',      'O+'),
  ('20345678',   'Compensar',    'B-'),
  ('1098765432', 'Sura',         'A+'),
  ('79555666',   'Sanitas',      'A+'),   -- médico que también es paciente
  (@cedula_nn,   NULL,           NULL);

-- ------------------------------------------------------------------
-- 3. Diagnósticos (CIE-10) y procedimientos
-- -------------------------------------
INSERT INTO diagnostico (codigo_cie10, descripcion) VALUES
  ('C50.9', 'Tumor maligno de la mama, parte no especificada'),
  ('C18.9', 'Tumor maligno del colon, parte no especificada'),
  ('C20',   'Tumor maligno del recto'),
  ('C16.9', 'Tumor maligno del estómago, parte no especificada'),
  ('C25.9', 'Tumor maligno del páncreas, parte no especificada'),
  ('C34.9', 'Tumor maligno de los bronquios o del pulmón, parte no especificada'),
  ('C53.9', 'Tumor maligno del cuello del útero, sin otra especificación'),
  ('C61',   'Tumor maligno de la próstata'),
  ('C81.9', 'Linfoma de Hodgkin, no especificado'),
  ('C91.0', 'Leucemia linfoblástica aguda'),
  ('C78.7', 'Tumor maligno secundario del hígado'),
  ('C79.5', 'Tumor maligno secundario de los huesos y de la médula ósea'),
  ('D64.9', 'Anemia de tipo no especificado'),
  ('D70',   'Agranulocitosis (neutropenia)'),
  ('R52.9', 'Dolor, no especificado'),
  ('T81.4', 'Infección consecutiva a procedimiento, no clasificada en otra parte');

INSERT INTO procedimiento (codigo_procedimiento, nombre) VALUES
  ('PRC-01', 'Hemicolectomía derecha'),
  ('PRC-02', 'Mastectomía radical modificada'),
  ('PRC-03', 'Vaciamiento ganglionar axilar'),
  ('PRC-04', 'Lobectomía pulmonar'),
  ('PRC-05', 'Gastrectomía subtotal'),
  ('PRC-06', 'Linfadenectomía D2'),
  ('PRC-07', 'Resección anterior baja de recto'),
  ('PRC-08', 'Biopsia excisional de ganglio');


-- --------------------------------------------------------------
-- 4. Masas
-- ------------------------------------------
INSERT INTO masa (id_masa, localizacion, naturaleza, tamano_cm3, fecha_deteccion, estado_extraccion, cedula_paciente) VALUES
  ('MAS-001', 'Mama izquierda, cuadrante superior externo', 'maligna',        12.50, '2026-09-10', 'sin_extraer', '52123456'),
  ('MAS-002', 'Colon ascendente',                           'maligna',        33.50, '2026-10-05', 'sin_extraer', '79456123'),
  ('MAS-003', 'Cabeza del fémur derecho',                   'maligna',         8.00, '2026-12-01', 'no_requiere', '63456789'),
  ('MAS-004', 'Lóbulo superior del pulmón derecho',         'maligna',        22.40, '2026-11-18', 'sin_extraer', '80234567'),
  ('MAS-005', 'Antro gástrico',                             'maligna',        18.00, '2026-11-25', 'sin_extraer', '1023456789'),
  ('MAS-006', 'Lóbulo hepático derecho',                    'maligna',        40.00, '2026-11-29', 'no_requiere', '20345678'),
  ('MAS-007', 'Recto medio',                                'maligna',        15.00, '2026-12-01', 'sin_extraer', '79555666'),
  ('MAS-008', 'Mama derecha (fibroadenoma)',                'benigna',         1.20, '2026-09-10', 'no_requiere', '52123456'),
  ('MAS-009', 'Próstata, lóbulo izquierdo',                 'maligna',         6.00, '2026-08-20', 'sin_extraer', '19876543'),
  ('MAS-010', 'Ganglio cervical izquierdo',                 'sin_determinar',  2.50, '2026-12-01', 'sin_extraer', '1012345678');

-- ---------------------------------------------------------
-- 5. Hospitalizaciones con egreso
-- ------------------------------
INSERT INTO hospitalizacion (id_hospitalizacion, num_registro, fecha_ingreso, tipo_ingreso, plan, estado, cedula_paciente, codigo_cama) VALUES
  ('HOS-0001', 'REG-2026-0001', '2026-10-20', 'cirugia',      'Hemicolectomía derecha',                 'activa', '79456123',   '801A'),
  ('HOS-0002', 'REG-2026-0002', '2026-11-02', 'cirugia',      'Mastectomía radical modificada',         'activa', '52123456',   '901A'),
  ('HOS-0003', 'REG-2026-0003', '2026-11-10', 'complicacion', 'Manejo de retención urinaria',           'activa', '19876543',   '802A'),
  ('HOS-0004', 'REG-2026-0004', '2026-11-15', 'complicacion', 'Manejo de neutropenia febril',           'activa', '1012345678', '912A'),
  ('HOS-0013', 'REG-2026-0013', '2026-11-25', 'complicacion', 'Manejo de diarrea por quimioterapia',    'activa', '79456123',   '802B');
INSERT INTO hospitalizacion_diagnostico (id_hospitalizacion, codigo_cie10) VALUES
  ('HOS-0001', 'C18.9'),
  ('HOS-0002', 'C50.9'),
  ('HOS-0003', 'C61'),
  ('HOS-0004', 'C81.9'), ('HOS-0004', 'D70'),
  ('HOS-0013', 'C18.9');

INSERT INTO medico_hospitalizacion (cedula_medico, id_hospitalizacion) VALUES
  ('52333444', 'HOS-0001'), ('1019876543', 'HOS-0001'),
  ('52333444', 'HOS-0002'), ('80111222',   'HOS-0002'),
  ('80111222', 'HOS-0003'), ('1020304050', 'HOS-0003'),
  ('79555666', 'HOS-0004'), ('1032456789', 'HOS-0004'),
  ('80111222', 'HOS-0013'), ('1032456789', 'HOS-0013');

INSERT INTO cirugia (id_cirugia, fecha, descripcion, realizada, id_hospitalizacion) VALUES
  ('CIR-001', '2026-10-22', 'Hemicolectomía derecha laparoscópica',     1, 'HOS-0001'),
  ('CIR-002', '2026-11-03', 'Mastectomía radical modificada izquierda', 1, 'HOS-0002');

INSERT INTO cirugia_procedimiento (id_cirugia, codigo_procedimiento) VALUES
  ('CIR-001', 'PRC-01'),
  ('CIR-002', 'PRC-02'), ('CIR-002', 'PRC-03');

INSERT INTO medico_cirugia (cedula_medico, id_cirugia) VALUES
  ('52333444', 'CIR-001'), ('1019876543', 'CIR-001'),
  ('52333444', 'CIR-002');

INSERT INTO cirugia_masa (id_cirugia, id_masa) VALUES
  ('CIR-001', 'MAS-002'),
  ('CIR-002', 'MAS-001');

-- Masas extraídas en cirugías realizadas (RN4).
UPDATE masa SET estado_extraccion = 'extraida_total'
 WHERE id_masa IN ('MAS-001', 'MAS-002');

INSERT INTO complicacion (id_complicacion, tipo, fecha, descripcion, resuelta, id_hospitalizacion) VALUES
  ('COM-001', 'Infecciosa',      '2026-11-15', 'Neutropenia febril tras tercer ciclo de ABVD', 1, 'HOS-0004'),
  ('COM-002', 'Gastrointestinal','2026-10-24', 'Íleo postoperatorio',                          1, 'HOS-0001'),
  ('COM-005', 'Gastrointestinal','2026-11-25', 'Diarrea grado 3 asociada a FOLFOX',            1, 'HOS-0013');

INSERT INTO estudio (id_estudio, tipo, fecha_solicitud, descripcion, estado, resultado, cedula_paciente, id_hospitalizacion) VALUES
  -- ambulatorios
  ('EST-001', 'patologia',  '2026-09-15', 'Biopsia por aguja gruesa de mama izquierda', 'con_resultado', 'Carcinoma ductal infiltrante, RE+, HER2-',            '52123456',   NULL),
  ('EST-002', 'imagen',     '2026-10-05', 'TAC de abdomen contrastado',                 'con_resultado', 'Masa en colon ascendente de 4 cm',                    '79456123',   NULL),
  ('EST-007', 'patologia',  '2026-11-20', 'Biopsia por broncoscopia',                   'con_resultado', 'Adenocarcinoma de pulmón',                            '80234567',   NULL),
  -- de hospitalización
  ('EST-003', 'patologia',  '2026-10-23', 'Patología de pieza quirúrgica de colon',     'con_resultado', 'Adenocarcinoma moderadamente diferenciado, bordes libres', '79456123', 'HOS-0001'),
  ('EST-004', 'cultivo',    '2026-11-15', 'Hemocultivos x2',                            'con_resultado', 'Negativos a las 72 horas',                            '1012345678', 'HOS-0004'),
  ('EST-016', 'imagen',     '2026-10-24', 'Rx de abdomen simple',                       'con_resultado', 'Niveles hidroaéreos compatibles con íleo',            '79456123',   'HOS-0001'),
  ('EST-017', 'laboratorio','2026-11-25', 'Electrolitos y función renal',               'con_resultado', 'Potasio 3.1 mEq/L, creatinina 1.0 mg/dL',             '79456123',   'HOS-0013'),
  ('EST-018', 'cultivo',    '2026-11-25', 'Coprocultivo',                               'con_resultado', 'Negativo para patógenos entéricos',                   '79456123',   'HOS-0013');

INSERT INTO estudio_masa (id_estudio, id_masa) VALUES
  ('EST-001', 'MAS-001'), ('EST-002', 'MAS-002'), ('EST-003', 'MAS-002'), ('EST-007', 'MAS-004');

INSERT INTO complicacion_estudio (id_complicacion, id_estudio) VALUES
  ('COM-001', 'EST-004'),
  ('COM-002', 'EST-016'),
  ('COM-005', 'EST-017'),
  ('COM-005', 'EST-018');


INSERT INTO pendiente (id_pendiente, descripcion, fecha_registro, cumplido, id_hospitalizacion) VALUES
  ('PEN-001', 'Retirar sonda nasogástrica',      '2026-10-23', 1, 'HOS-0001'),
  ('PEN-002', 'Iniciar vía oral',                '2026-10-25', 1, 'HOS-0001'),
  ('PEN-003', 'Curación de herida quirúrgica',   '2026-11-05', 1, 'HOS-0002'),
  ('PEN-004', 'Valoración por urología',         '2026-11-10', 1, 'HOS-0003'),
  ('PEN-005', 'Completar 7 días de antibiótico', '2026-11-15', 1, 'HOS-0004'),
  ('PEN-020', 'Reposición de potasio',           '2026-11-25', 1, 'HOS-0013');


-- Egresos (sp_dar_egreso valida RN5).
CALL sp_dar_egreso('HOS-0001', '2026-10-28', 'casa',          'Estable, tolera vía oral', @egreso);
CALL sp_dar_egreso('HOS-0002', '2026-11-09', 'casa',          'Estable, herida en buen estado', @egreso);
CALL sp_dar_egreso('HOS-0003', '2026-11-14', 'ciudad_origen', 'Estable, con sonda vesical', @egreso);
CALL sp_dar_egreso('HOS-0004', '2026-11-22', 'casa',          'Afebril, recuperación de neutrófilos', @egreso);
CALL sp_dar_egreso('HOS-0013', '2026-11-29', 'casa',          'Tolera vía oral, sin diarrea', @egreso);

-- --------------------------------------------------------------------
-- 6. Hospitalizaciones activas
-- -----------------------------------------------------------
INSERT INTO hospitalizacion (id_hospitalizacion, num_registro, fecha_ingreso, tipo_ingreso, plan, estado, cedula_paciente, codigo_cama) VALUES
  ('HOS-0005', 'REG-2026-0005', '2026-12-01', 'manejo_dolor',      'Control de dolor por metástasis óseas',  'activa', '63456789',   '801A'),
  ('HOS-0006', 'REG-2026-0006', '2026-12-05', 'cirugia',           'Lobectomía superior derecha',            'activa', '80234567',   '801B'),
  ('HOS-0007', 'REG-2026-0007', '2026-12-08', 'cirugia',           'Gastrectomía subtotal',                  'activa', '1023456789', '802B'),
  ('HOS-0008', 'REG-2026-0008', '2026-11-28', 'cuidado_paliativo', 'Control de síntomas, manejo paliativo',  'activa', '20345678',   '901B'),
  ('HOS-0009', 'REG-2026-0009', '2026-12-10', 'complicacion',      'Neutropenia febril post quimioterapia',  'activa', '1098765432', '912A'),
  ('HOS-0010', 'REG-2026-0010', '2026-12-11', 'complicacion',      'Sangrado vaginal con anemia',            'activa', '41234567',   '912B'),
  ('HOS-0011', 'REG-2026-0011', '2026-12-12', 'cirugia',           'Resección anterior baja de recto',       'activa', '79555666',   '802A'),
  ('HOS-0012', 'REG-2026-0012', '2026-12-13', 'complicacion',      'Anemia severa, paciente sin identificar','activa', @cedula_nn,   '902A');

INSERT INTO hospitalizacion_diagnostico (id_hospitalizacion, codigo_cie10) VALUES
  ('HOS-0005', 'C50.9'), ('HOS-0005', 'C79.5'), ('HOS-0005', 'R52.9'),
  ('HOS-0006', 'C34.9'),
  ('HOS-0007', 'C16.9'),
  ('HOS-0008', 'C25.9'), ('HOS-0008', 'C78.7'), ('HOS-0008', 'R52.9'),
  ('HOS-0009', 'C91.0'), ('HOS-0009', 'D70'),
  ('HOS-0010', 'C53.9'), ('HOS-0010', 'D64.9'),
  ('HOS-0011', 'C20'),
  ('HOS-0012', 'D64.9');

INSERT INTO medico_hospitalizacion (cedula_medico, id_hospitalizacion) VALUES
  ('80111222', 'HOS-0005'), ('51777888', 'HOS-0005'), ('1020304050', 'HOS-0005'),
  ('52333444', 'HOS-0006'), ('1019876543', 'HOS-0006'),
  ('52333444', 'HOS-0007'), ('1019876543', 'HOS-0007'),
  ('51777888', 'HOS-0008'), ('1032456789', 'HOS-0008'),
  ('79555666', 'HOS-0009'), ('1032456789', 'HOS-0009'),
  ('80111222', 'HOS-0010'), ('1020304050', 'HOS-0010'),
  ('52333444', 'HOS-0011'),
  ('80111222', 'HOS-0012'), ('1032456789', 'HOS-0012');

INSERT INTO cirugia (id_cirugia, fecha, descripcion, realizada, id_hospitalizacion) VALUES
  ('CIR-003', '2026-12-15', 'Lobectomía superior derecha por toracoscopia',            0, 'HOS-0006'),
  ('CIR-004', '2026-12-09', 'Gastrectomía subtotal con reconstrucción en Y de Roux',   1, 'HOS-0007'),
  ('CIR-005', '2026-12-14', 'Resección anterior baja de recto',                        0, 'HOS-0011');

INSERT INTO cirugia_procedimiento (id_cirugia, codigo_procedimiento) VALUES
  ('CIR-003', 'PRC-04'), ('CIR-004', 'PRC-05'), ('CIR-004', 'PRC-06'), ('CIR-005', 'PRC-07');

INSERT INTO medico_cirugia (cedula_medico, id_cirugia) VALUES
  ('52333444', 'CIR-003'), ('1019876543', 'CIR-003'),
  ('52333444', 'CIR-004'), ('1019876543', 'CIR-004'),
  ('52333444', 'CIR-005');

INSERT INTO cirugia_masa (id_cirugia, id_masa) VALUES
  ('CIR-003', 'MAS-004'),   -- cirugía programada
  ('CIR-004', 'MAS-005'),
  ('CIR-005', 'MAS-007');   -- cirugía programada
UPDATE masa SET estado_extraccion = 'extraida_total' WHERE id_masa = 'MAS-005';


INSERT INTO complicacion (id_complicacion, tipo, fecha, descripcion, resuelta, id_hospitalizacion) VALUES
  ('COM-003', 'Infecciosa',   '2026-12-10', 'Neutropenia febril, recuento de neutrófilos 300/mm3', 0, 'HOS-0009'),
  ('COM-004', 'Hematológica', '2026-12-11', 'Sangrado vaginal con anemia sintomática',            0, 'HOS-0010');

INSERT INTO estudio (id_estudio, tipo, fecha_solicitud, descripcion, estado, resultado, cedula_paciente, id_hospitalizacion) VALUES
  ('EST-005', 'imagen',      '2026-12-01', 'Rx de cadera derecha',                'pendiente',     NULL,                                                           '63456789',   'HOS-0005'),
  ('EST-006', 'laboratorio', '2026-12-02', 'Hemoglobina y calcio sérico',         'con_resultado', 'Hb 10.2 g/dL, calcio 10.9 mg/dL',                              '63456789',   'HOS-0005'),
  ('EST-008', 'imagen',      '2026-12-06', 'TAC de tórax prequirúrgico',          'con_resultado', 'Masa de 3.5 cm en lóbulo superior derecho, sin adenopatías',   '80234567',   'HOS-0006'),
  ('EST-009', 'patologia',   '2026-12-09', 'Patología de pieza de gastrectomía',  'con_resultado', 'Adenocarcinoma gástrico, bordes libres',                       '1023456789', 'HOS-0007'),
  ('EST-010', 'laboratorio', '2026-12-10', 'Hemograma control posoperatorio',     'con_resultado', 'Hb 11.8 g/dL, leucocitos normales',                            '1023456789', 'HOS-0007'),
  ('EST-011', 'imagen',      '2026-11-29', 'Ecografía abdominal',                 'con_resultado', 'Lesiones hepáticas múltiples compatibles con metástasis',      '20345678',   'HOS-0008'),
  ('EST-012', 'cultivo',     '2026-12-10', 'Hemocultivos x2',                     'pendiente',     NULL,                                                           '1098765432', 'HOS-0009'),
  ('EST-013', 'laboratorio', '2026-12-11', 'Hemoglobina',                         'con_resultado', 'Hb 6.8 g/dL',                                                  '41234567',   'HOS-0010'),
  ('EST-014', 'imagen',      '2026-12-12', 'Resonancia magnética de pelvis',      'pendiente',     NULL,                                                           '79555666',   'HOS-0011'),
  ('EST-015', 'laboratorio', '2026-12-13', 'Hemograma y hemoclasificación',       'pendiente',     NULL,                                                           @cedula_nn,   'HOS-0012');

INSERT INTO estudio_masa (id_estudio, id_masa) VALUES
  ('EST-005', 'MAS-003'), ('EST-008', 'MAS-004'), ('EST-009', 'MAS-005'),
  ('EST-011', 'MAS-006'), ('EST-014', 'MAS-007');

INSERT INTO complicacion_estudio (id_complicacion, id_estudio) VALUES
  ('COM-003', 'EST-012'),
  ('COM-004', 'EST-013');
INSERT INTO pendiente (id_pendiente, descripcion, fecha_registro, cumplido, id_hospitalizacion) VALUES
  ('PEN-006', 'Valoración por radioterapia',                              '2026-12-01', 0, 'HOS-0005'),
  ('PEN-007', 'Ajustar esquema de analgesia con opioides',                '2026-12-01', 1, 'HOS-0005'),
  ('PEN-008', 'Revisar resultado de Rx de cadera',                        '2026-12-02', 0, 'HOS-0005'),
  ('PEN-009', 'Valoración preanestésica',                                 '2026-12-05', 1, 'HOS-0006'),
  ('PEN-010', 'Reservar 2 unidades de glóbulos rojos',                    '2026-12-06', 0, 'HOS-0006'),
  ('PEN-011', 'Iniciar dieta líquida',                                    '2026-12-10', 1, 'HOS-0007'),
  ('PEN-012', 'Educación en cuidados de herida',                          '2026-12-11', 1, 'HOS-0007'),
  ('PEN-013', 'Reunión familiar con cuidado paliativo',                   '2026-11-29', 0, 'HOS-0008'),
  ('PEN-014', 'Aislamiento protector',                                    '2026-12-10', 1, 'HOS-0009'),
  ('PEN-015', 'Revisar resultado de hemocultivos',                        '2026-12-10', 0, 'HOS-0009'),
  ('PEN-016', 'Transfundir 2 unidades de glóbulos rojos',                 '2026-12-11', 0, 'HOS-0010'),
  ('PEN-017', 'Preparación intestinal',                                   '2026-12-12', 0, 'HOS-0011'),
  ('PEN-018', 'Contactar a trabajo social para identificar al paciente',  '2026-12-13', 0, 'HOS-0012'),
  ('PEN-019', 'Solicitar reserva de sangre',                              '2026-12-13', 1, 'HOS-0012');


-- Camas con hospitalización activa.
UPDATE zona_reposo
  SET estado = 'ocupada' WHERE codigo_zona IN (SELECT codigo_cama FROM hospitalizacion WHERE estado = 'activa');

-- ------------------------------------------------------------
-- 7. Ciclos de quimioterapia y seguimiento post cita
-- -----------------------------------------------------
INSERT INTO tratamiento (id_ciclo, fecha, hora_inicio, hora_fin, tipo_ciclo, protocolo_quimioterapia, estado,
                         cedula_paciente, cedula_medico, codigo_silla, codigo_cie10) VALUES
  ('CIC-001', '2026-09-22', '08:00', '12:00', 'neoadyuvante', 'AC (doxorrubicina + ciclofosfamida)', 'aplicado',   '52123456',   '80111222', '701-S1', 'C50.9'),
  ('CIC-002', '2026-10-13', '08:00', '12:00', 'neoadyuvante', 'AC (doxorrubicina + ciclofosfamida)', 'aplicado',   '52123456',   '80111222', '701-S1', 'C50.9'),
  ('CIC-003', '2026-12-01', '08:00', '11:00', 'adyuvante',    'Paclitaxel semanal',                  'aplicado',   '52123456',   '80111222', '701-S1', 'C50.9'),
  ('CIC-004', '2026-11-17', '07:00', '11:30', 'adyuvante',    'FOLFOX',                              'aplicado',   '79456123',   '80111222', '701-S2', 'C18.9'),
  ('CIC-005', '2026-12-01', '07:00', '11:30', 'adyuvante',    'FOLFOX',                              'aplicado',   '79456123',   '80111222', '701-S2', 'C18.9'),
  ('CIC-006', '2026-12-15', '07:00', '11:30', 'adyuvante',    'FOLFOX',                              'programado', '79456123',   '80111222', '701-S2', 'C18.9'),
  ('CIC-007', '2026-10-06', '09:00', '13:00', 'primera_linea','ABVD',                                'aplicado',   '1012345678', '79555666', '701-S3', 'C81.9'),
  ('CIC-008', '2026-10-20', '09:00', '13:00', 'primera_linea','ABVD',                                'aplicado',   '1012345678', '79555666', '701-S3', 'C81.9'),
  ('CIC-009', '2026-11-03', '09:00', '13:00', 'primera_linea','ABVD',                                'aplicado',   '1012345678', '79555666', '701-S3', 'C81.9'),
  ('CIC-010', '2026-12-16', '09:00', '13:00', 'primera_linea','ABVD',                                'programado', '1012345678', '79555666', '701-S3', 'C81.9'),
  ('CIC-011', '2026-11-24', '08:00', '14:00', 'concurrente',  'Cisplatino semanal con radioterapia', 'aplicado',   '41234567',   '80111222', '702-S1', 'C53.9'),
  ('CIC-012', '2026-12-01', '08:00', '14:00', 'concurrente',  'Cisplatino semanal con radioterapia', 'aplicado',   '41234567',   '80111222', '702-S1', 'C53.9'),
  ('CIC-013', '2026-11-26', '10:00', '11:30', 'paliativo',    'Docetaxel',                           'aplicado',   '19876543',   '80111222', '701-S4', 'C61'),
  ('CIC-014', '2026-12-02', '07:00', '15:00', 'induccion',    'Hyper-CVAD',                          'aplicado',   '1098765432', '79555666', '702-S2', 'C91.0'),
  ('CIC-015', '2026-12-01', '11:30', '15:30', 'neoadyuvante', 'Carboplatino + paclitaxel',           'aplicado',   '80234567',   '80111222', '701-S1', 'C34.9'),
  ('CIC-016', '2026-12-01', '10:00', '12:00', 'paliativo',    'Docetaxel',                           'cancelado',  '19876543',   '80111222', '701-S1', 'C61'),
  ('CIC-017', '2026-12-17', '08:00', '12:00', 'paliativo',    'Paclitaxel semanal',                  'programado', '63456789',   '80111222', '701-S4', 'C50.9');

INSERT INTO seguimiento_post_cita (id_seguimiento, fecha_salida, destino_salida, id_ciclo) VALUES
  ('SEG-001', '2026-09-22', 'casa',    'CIC-001'),
  ('SEG-002', '2026-10-13', 'casa',    'CIC-002'),
  ('SEG-003', '2026-12-01', 'trabajo', 'CIC-003'),
  ('SEG-004', '2026-11-17', 'casa',    'CIC-004'),
  ('SEG-005', '2026-12-01', 'trabajo', 'CIC-005'),
  ('SEG-006', '2026-10-06', 'casa',    'CIC-007'),
  ('SEG-007', '2026-11-03', 'casa',    'CIC-009'),
  ('SEG-008', '2026-11-24', 'casa',    'CIC-011'),
  ('SEG-009', '2026-11-26', 'casa',    'CIC-013'),
  ('SEG-010', '2026-12-02', 'casa',    'CIC-014');

INSERT INTO seguimiento_sintoma (id_seguimiento, sintoma) VALUES
  ('SEG-001', 'náuseas'), ('SEG-001', 'fatiga'),
  ('SEG-002', 'náuseas'),
  ('SEG-003', 'neuropatía'),
  ('SEG-004', 'diarrea'), ('SEG-004', 'fatiga'),
  ('SEG-005', 'neuropatía'),
  ('SEG-006', 'náuseas'), ('SEG-006', 'fatiga'),
  ('SEG-007', 'fiebre'), ('SEG-007', 'fatiga'),
  ('SEG-008', 'náuseas'), ('SEG-008', 'vómito'),
  ('SEG-009', 'fatiga'),
  ('SEG-010', 'dolor'), ('SEG-010', 'náuseas');

-- #####################################################
-- 06_Admon/roles_usuarios_permisos.sql
-- ##############################################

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
DROP USER IF EXISTS
  'admin_ti'@'%',
  'coord_oncologia'@'%',
  'dr_gomez'@'%',
  'dra_ruiz'@'%',
  'enf_martinez'@'%',
  'admisiones_1'@'%',
  'auditor_eps'@'%',
  'dr_rotante'@'%';

DROP ROLE IF EXISTS
  'rol_admin_plataforma',
  'rol_coordinador_medico',
  'rol_medico_especialista',
  'rol_medico_residente',
  'rol_enfermeria',
  'rol_admisiones',
  'rol_auditor';

-- -------------------------------------------------------
-- 1. Roles
-- ---------------------------------------------------------
CREATE ROLE
  'rol_admin_plataforma',
  'rol_coordinador_medico',
  'rol_medico_especialista',
  'rol_medico_residente',
  'rol_enfermeria',
  'rol_admisiones',
  'rol_auditor';

-- -------------------------------------------------------------------
-- 2. Permisos de cada rol
-- ------------------------------------------------------

-- 2.1 Administrador de la plataforma
GRANT ALL PRIVILEGES ON hospital.* TO 'rol_admin_plataforma' WITH GRANT OPTION;

-- 2.2 Auditor
GRANT SELECT ON hospital.* TO 'rol_auditor';

-- 2.3 Médico residente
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

-- 2.4 Médico especialista (hereda residente)
GRANT 'rol_medico_residente' TO 'rol_medico_especialista';
GRANT INSERT, UPDATE         ON hospital.tratamiento    TO 'rol_medico_especialista';
GRANT DELETE                 ON hospital.hospitalizacion_diagnostico TO 'rol_medico_especialista';
GRANT EXECUTE ON PROCEDURE hospital.sp_dar_egreso       TO 'rol_medico_especialista';
GRANT EXECUTE ON PROCEDURE hospital.sp_programar_ciclo  TO 'rol_medico_especialista';

-- 2.5 Coordinador médico (hereda especialista)
GRANT 'rol_medico_especialista' TO 'rol_coordinador_medico';
GRANT INSERT, DELETE         ON hospital.medico_hospitalizacion TO 'rol_coordinador_medico';
GRANT DELETE                 ON hospital.medico_cirugia         TO 'rol_coordinador_medico';
GRANT DELETE                 ON hospital.pendiente              TO 'rol_coordinador_medico';
GRANT UPDATE (estado)        ON hospital.zona_reposo            TO 'rol_coordinador_medico';
GRANT EXECUTE ON PROCEDURE hospital.sp_trasladar_paciente       TO 'rol_coordinador_medico';

-- 2.6 Enfermería
GRANT SELECT ON hospital.vista_censo                 TO 'rol_enfermeria';
GRANT SELECT ON hospital.vista_ocupacion             TO 'rol_enfermeria';
GRANT SELECT ON hospital.vista_agenda_quimio         TO 'rol_enfermeria';
GRANT SELECT ON hospital.vista_alertas_egreso        TO 'rol_enfermeria';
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
GRANT UPDATE (estado)        ON hospital.tratamiento           TO 'rol_enfermeria';

-- 2.7 Admisiones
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
GRANT EXECUTE ON PROCEDURE hospital.sp_registrar_paciente TO 'rol_admisiones';
GRANT EXECUTE ON PROCEDURE hospital.sp_trasladar_paciente TO 'rol_admisiones';
-- ----------------------------------------------------------
-- 3. Usuarios
-- -------------------------------------------------------------
CREATE USER 'admin_ti'@'%'        IDENTIFIED BY 'Admin#Clinica2026';
CREATE USER 'coord_oncologia'@'%' IDENTIFIED BY 'Coord#Clinica2026';
CREATE USER 'dr_gomez'@'%'        IDENTIFIED BY 'Espec#Clinica2026';
CREATE USER 'dra_ruiz'@'%'        IDENTIFIED BY 'Resid#Clinica2026';
CREATE USER 'enf_martinez'@'%'    IDENTIFIED BY 'Enfer#Clinica2026';
CREATE USER 'admisiones_1'@'%'    IDENTIFIED BY 'Admis#Clinica2026';
CREATE USER 'auditor_eps'@'%'     IDENTIFIED BY 'Audit#Clinica2026';
GRANT 'rol_admin_plataforma'    TO 'admin_ti'@'%';
GRANT 'rol_coordinador_medico'  TO 'coord_oncologia'@'%';
GRANT 'rol_medico_especialista' TO 'dr_gomez'@'%';
GRANT 'rol_medico_residente'    TO 'dra_ruiz'@'%';
GRANT 'rol_enfermeria'          TO 'enf_martinez'@'%';
GRANT 'rol_admisiones'          TO 'admisiones_1'@'%';
GRANT 'rol_auditor'             TO 'auditor_eps'@'%';

SET DEFAULT ROLE ALL TO
  'admin_ti'@'%',
  'coord_oncologia'@'%',
  'dr_gomez'@'%',
  'dra_ruiz'@'%',
  'enf_martinez'@'%',
  'admisiones_1'@'%',
  'auditor_eps'@'%';

-- ----------------------------------------------------------
-- 4. Retiro de un usuario al terminar su rotación (REVOKE)
-- ---------------------------------------------------------
CREATE USER 'dr_rotante'@'%' IDENTIFIED BY 'Rotan#Clinica2026';
GRANT 'rol_medico_residente' TO 'dr_rotante'@'%';


REVOKE 'rol_medico_residente' FROM 'dr_rotante'@'%';
ALTER USER 'dr_rotante'@'%' ACCOUNT LOCK;
DROP USER 'dr_rotante'@'%';

-- Retiro de un permiso específico a un rol (referencia):
--   REVOKE DELETE ON hospital.seguimiento_sintoma FROM 'rol_enfermeria';

-- -----------------------------------------------
-- 5. Consulta de permisos (referencia)
-- ---------------------------------------------------------------
-- SHOW GRANTS FOR 'rol_medico_especialista';
-- SHOW GRANTS FOR 'dr_gomez'@'%' USING 'rol_medico_especialista';
-- SELECT user, host, account_locked FROM mysql.user WHERE host = '%';
