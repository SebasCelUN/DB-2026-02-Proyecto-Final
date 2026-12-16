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