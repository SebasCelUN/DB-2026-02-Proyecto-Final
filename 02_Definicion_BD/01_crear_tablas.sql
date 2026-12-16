-- =================================================
-- 02 Definición BD · Creación de tablas (DDL)
-- Crea el esquema hospital y sus tablas, claves primarias, claves
-- foráneas e índices. Script exportado desde MySQL Workbench.

SET NAMES utf8mb4;  


DROP SCHEMA IF EXISTS `hospital`;
set @OLD_UNIQUE_CHECKS = @@UNIQUE_CHECKS, UNIQUE_CHECKS = 0;
set @OLD_FOREIGN_KEY_CHECKS = @@FOREIGN_KEY_CHECKS,
	FOREIGN_KEY_CHECKS = 0;   
SET @OLD_SQL_MODE = @@SQL_MODE,SQL_MODE='ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

-- Schema hospital
create SCHEMA if not exists `hospital` DEFAULT CHARACTER set utf8mb4 COLLATE utf8mb4_0900_ai_ci ;
use `hospital` ;  


-- --------------------------------
-- Table `hospital`.`habitacion`
CREATE TABLE IF NOT EXISTS `hospital`.`habitacion` ( `id_habitacion` VARCHAR(20) NOT NULL,`piso` INT
NULL DEFAULT NULL, PRIMARY KEY (`id_habitacion`))
 ENGINE=InnoDB DEFAULT CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

-- Table `hospital`.`zona_reposo`
-- -------------------------------------------------------
create TABLE if NOT exists `hospital`.`zona_reposo` ( `codigo_zona` VARCHAR(20) not null, `estado`
 VARCHAR(20) null DEFAULT null, `trendelenburg` 
TINYINT(1) null DEFAULT null,
  `id_habitacion` VARCHAR(20) NULL DEFAULT NULL, PRIMARY KEY (`codigo_zona`), INDEX `id_habitacion`
  (`id_habitacion` asc) VISIBLE, CONSTRAINT `zona_reposo_ibfk_1` FOREIGN KEY (`id_habitacion`)
  REFERENCES `hospital`.`habitacion` (`id_habitacion`)) ENGINE =
 InnoDB DEFAULT CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

-- Table `hospital`.`cama`
create table if not exists `hospital`.`cama` ( `codigo_zona` VARCHAR(20) not NULL,
`sistema_oxigeno_acoplado` TINYINT(1) NULL DEFAULT NULL, `ruedas` TINYINT(1)
      null DEFAULT null, `barandas` TINYINT(1) null DEFAULT NULL,
      PRIMARY KEY (`codigo_zona`), CONSTRAINT `cama_ibfk_1` FOREIGN KEY
  (`codigo_zona`) REFERENCES `hospital`.`zona_reposo`
      (`codigo_zona`)) ENGINE = InnoDB DEFAULT CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

-- --------------------------------------------------------
-- Table `hospital`.`persona`
-- -----------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`persona` ( `cedula` VARCHAR(20) NOT NULL, 
   `nombre` VARCHAR(100) NULL DEFAULT NULL, `fecha_nacimiento` DATE NULL DEFAULT NULL, `sexo`
  VARCHAR(20) NULL DEFAULT NULL, PRIMARY KEY (`cedula`)) ENGINE = InnoDB DEFAULT CHARACTER SET =
utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

-- -------------------------------------------------------------------
-- Table `hospital`.`paciente`
-- -------------------------------------------------------
create table if not exists `hospital`.`paciente` ( `cedula` VARCHAR(20) not null,
  `eps` VARCHAR(50) null DEFAULT null, `tipo_sangre`
VARCHAR(5) null DEFAULT null, PRIMARY KEY (`cedula`), CONSTRAINT `paciente_ibfk_1` FOREIGN KEY (`cedula`)
	REFERENCES `hospital`.`persona` (`cedula`)) ENGINE = InnoDB
        DEFAULT CHARACTER set =
      utf8mb4 COLLATE = utf8mb4_0900_ai_ci;
-- Table `hospital`.`hospitalizacion`
-- ----------------------------------------------
create TABLE IF NOT exists `hospital`.`hospitalizacion` (
 `id_hospitalizacion` VARCHAR(20) NOT NULL, `num_registro` VARCHAR(50) null DEFAULT null, `fecha_ingreso` DATE NULL
	DEFAULT null,`tipo_ingreso` VARCHAR(50) null DEFAULT NULL,
    `plan` VARCHAR(50) NULL DEFAULT NULL, `estado` VARCHAR(20) NULL DEFAULT NULL,
   `cedula_paciente` VARCHAR(20) not NULL,`codigo_cama` VARCHAR(20) NOT
   null,PRIMARY KEY
  (`id_hospitalizacion`), UNIQUE INDEX `num_registro`
        (`num_registro` asc) VISIBLE,
    INDEX `cedula_paciente` (`cedula_paciente` ASC)
	VISIBLE, INDEX `codigo_cama` (`codigo_cama` asc) VISIBLE,CONSTRAINT
  `hospitalizacion_ibfk_1` FOREIGN KEY (`cedula_paciente`)
	REFERENCES `hospital`.`paciente` (`cedula`), CONSTRAINT `hospitalizacion_ibfk_2` FOREIGN KEY (`codigo_cama`)
  REFERENCES `hospital`.`cama` (`codigo_zona`)) ENGINE=InnoDB DEFAULT
        CHARACTER set =
  utf8mb4 COLLATE = utf8mb4_0900_ai_ci;
-- --------------------------------------
-- Table `hospital`.`cirugia`
CREATE TABLE IF NOT exists `hospital`.`cirugia` ( `id_cirugia` VARCHAR(20) NOT NULL, `fecha`  
DATE null DEFAULT NULL, `descripcion` TEXT NULL DEFAULT NULL, `realizada` TINYINT(1) NULL DEFAULT null,  
	`id_hospitalizacion` VARCHAR(20) NOT null,PRIMARY KEY (`id_cirugia`), INDEX `id_hospitalizacion`
        (`id_hospitalizacion` asc) VISIBLE, CONSTRAINT `cirugia_ibfk_1` FOREIGN KEY (`id_hospitalizacion`)
  REFERENCES `hospital`.`hospitalizacion`
  (`id_hospitalizacion`)) ENGINE=InnoDB DEFAULT CHARACTER SET=utf8mb4 COLLATE =
  utf8mb4_0900_ai_ci; 


-- -----------------------------------------
-- Table `hospital`.`masa`
CREATE TABLE IF NOT exists `hospital`.`masa` ( `id_masa` VARCHAR(20) not NULL,`localizacion` VARCHAR(100)
NULL DEFAULT null, `naturaleza` VARCHAR(30)
      null DEFAULT NULL,
`tamano_cm3` DECIMAL(10, 2) NULL DEFAULT NULL, `fecha_deteccion` DATE
      null DEFAULT null, `estado_extraccion` VARCHAR(30) NULL DEFAULT NULL, `cedula_paciente`
      VARCHAR(20) not null, PRIMARY KEY (`id_masa`), INDEX `cedula_paciente`
        (`cedula_paciente` asc) VISIBLE, CONSTRAINT
	`masa_ibfk_1` FOREIGN KEY (`cedula_paciente`) REFERENCES `hospital`.`paciente`
	(`cedula`)) ENGINE=InnoDB DEFAULT CHARACTER set=utf8mb4 COLLATE = utf8mb4_0900_ai_ci;


-- ----------------------------------------------------------
-- Table `hospital`.`cirugia_masa`
-- ---------------------------------------------------------------------

create table if not exists `hospital`.`cirugia_masa` ( `id_cirugia` VARCHAR(20) not null,`id_masa`
        VARCHAR(20) not null, PRIMARY KEY
  (`id_cirugia`, `id_masa`), INDEX `id_masa` (`id_masa` asc) VISIBLE,
 CONSTRAINT `cirugia_masa_ibfk_1` FOREIGN KEY (`id_cirugia`) REFERENCES
  `hospital`.`cirugia`
      (`id_cirugia`), CONSTRAINT `cirugia_masa_ibfk_2` FOREIGN
  KEY (`id_masa`) REFERENCES `hospital`.`masa` (`id_masa`)) ENGINE = InnoDB   
      DEFAULT CHARACTER set = utf8mb4 COLLATE=utf8mb4_0900_ai_ci;  

-- Table `hospital`.`procedimiento`
-- ------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`procedimiento` (
  `codigo_procedimiento` VARCHAR(20) NOT NULL, `nombre`
  VARCHAR(100) NULL DEFAULT NULL, PRIMARY KEY (`codigo_procedimiento`), UNIQUE
   INDEX `nombre` (`nombre` ASC) VISIBLE) ENGINE =
  InnoDB DEFAULT CHARACTER SET =
        utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
-- -----------------------------------
-- Table `hospital`.`cirugia_procedimiento`
create table if not exists `hospital`.`cirugia_procedimiento` ( `id_cirugia` VARCHAR(20) not
	null,`codigo_procedimiento` VARCHAR(20) not
   null,PRIMARY KEY (`id_cirugia`, `codigo_procedimiento`), INDEX `codigo_procedimiento`
  (`codigo_procedimiento` asc) VISIBLE, CONSTRAINT
   `cirugia_procedimiento_ibfk_1` FOREIGN KEY (`id_cirugia`) REFERENCES `hospital`.`cirugia`
(`id_cirugia`), CONSTRAINT `cirugia_procedimiento_ibfk_2` FOREIGN KEY
 (`codigo_procedimiento`) REFERENCES
      `hospital`.`procedimiento`
      (`codigo_procedimiento`)) ENGINE=InnoDB
DEFAULT CHARACTER set = utf8mb4 COLLATE=utf8mb4_0900_ai_ci;   

-- -------------------------------------------------------------------
-- Table `hospital`.`complicacion`
-- -----------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`complicacion` (   
  `id_complicacion` VARCHAR(20) NOT NULL, `tipo` VARCHAR(50) NULL DEFAULT NULL, `fecha` DATE NULL DEFAULT NULL,
	`descripcion` TEXT NULL DEFAULT NULL, 
      `resuelta` TINYINT(1) NULL DEFAULT NULL,   
  `id_hospitalizacion` VARCHAR(20) NOT NULL, PRIMARY KEY
      (`id_complicacion`),INDEX `id_hospitalizacion` (`id_hospitalizacion` ASC) VISIBLE, CONSTRAINT
`complicacion_ibfk_1` FOREIGN KEY (`id_hospitalizacion`)
	REFERENCES `hospital`.`hospitalizacion`
 (`id_hospitalizacion`)) ENGINE = InnoDB DEFAULT CHARACTER
 SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

-- ----------------------------------
-- Table `hospital`.`diagnostico`
-- ---------------------------------------------------------
CREATE table if not EXISTS `hospital`.`diagnostico` ( `codigo_cie10` VARCHAR(20)
        NOT NULL, `descripcion` TEXT null DEFAULT NULL, PRIMARY KEY (`codigo_cie10`)) ENGINE =
      InnoDB DEFAULT CHARACTER
	SET = utf8mb4 COLLATE =   
   utf8mb4_0900_ai_ci;


-- ------------------------------------------------------------------
-- Table `hospital`.`egreso`
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `hospital`.`egreso` (
  `id_egreso` VARCHAR(20) NOT NULL,
  `fecha_egreso` DATE NULL DEFAULT NULL,

  `destino` VARCHAR(50) NULL DEFAULT
 NULL,`condicion` TEXT NULL DEFAULT NULL,`id_hospitalizacion` VARCHAR(20) not
null,PRIMARY KEY
(`id_egreso`),UNIQUE INDEX `id_hospitalizacion` (`id_hospitalizacion` ASC)  
      VISIBLE,CONSTRAINT `egreso_ibfk_1` FOREIGN KEY (`id_hospitalizacion`) REFERENCES `hospital`.`hospitalizacion`  
	(`id_hospitalizacion`)) ENGINE=InnoDB DEFAULT CHARACTER set = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

-- Table `hospital`.`estudio`
-- ---------------------------------------------
create table if not exists `hospital`.`estudio` ( `id_estudio` VARCHAR(20) not null, `tipo`
   VARCHAR(50) null DEFAULT null, `fecha_solicitud` DATE null DEFAULT null,
`descripcion` TEXT null DEFAULT null, `estado`
 VARCHAR(20) null DEFAULT null,`resultado` TEXT null
  DEFAULT null,`cedula_paciente` VARCHAR(20) not null, `id_hospitalizacion` VARCHAR(20) null DEFAULT
null, PRIMARY KEY (`id_estudio`),INDEX `cedula_paciente` (`cedula_paciente` asc) VISIBLE, INDEX
`id_hospitalizacion` (`id_hospitalizacion` asc) VISIBLE, CONSTRAINT `estudio_ibfk_1` FOREIGN KEY
(`cedula_paciente`) REFERENCES `hospital`.`paciente`
	(`cedula`), CONSTRAINT
    `estudio_ibfk_2` FOREIGN KEY (`id_hospitalizacion`) REFERENCES
  `hospital`.`hospitalizacion` (`id_hospitalizacion`)) ENGINE=InnoDB DEFAULT
      CHARACTER set = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;
-- ----------------------------------------------------------
-- Table `hospital`.`hospitalizacion_diagnostico`
create table if not exists `hospital`.`hospitalizacion_diagnostico` (
`id_hospitalizacion` VARCHAR(20) not null,`codigo_cie10`
	VARCHAR(20) not null, PRIMARY
      KEY (`id_hospitalizacion`,
`codigo_cie10`),INDEX `codigo_cie10` (`codigo_cie10` asc) VISIBLE, CONSTRAINT
	`hospitalizacion_diagnostico_ibfk_1` FOREIGN KEY
      (`id_hospitalizacion`)
      REFERENCES
    `hospital`.`hospitalizacion`
 (`id_hospitalizacion`),
CONSTRAINT `hospitalizacion_diagnostico_ibfk_2` FOREIGN KEY
        (`codigo_cie10`) REFERENCES `hospital`.`diagnostico` (`codigo_cie10`)) ENGINE=InnoDB DEFAULT
    CHARACTER set = utf8mb4
	COLLATE=utf8mb4_0900_ai_ci;


-- Table `hospital`.`medico`
create table if not exists `hospital`.`medico` ( `cedula` VARCHAR(20) not
null,`registro_medico` VARCHAR(50) null DEFAULT null,
    `especialidad`
      VARCHAR(50) null DEFAULT null, `cargo` VARCHAR(20)
   null DEFAULT null, PRIMARY KEY (`cedula`),UNIQUE INDEX `registro_medico`
   (`registro_medico` asc) VISIBLE,CONSTRAINT `medico_ibfk_1` FOREIGN KEY (`cedula`) REFERENCES
   `hospital`.`persona` (`cedula`)) ENGINE = InnoDB DEFAULT CHARACTER set
= utf8mb4 COLLATE =
   utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------
-- Table `hospital`.`medico_cirugia`
CREATE TABLE IF NOT EXISTS `hospital`.`medico_cirugia` (
  `cedula_medico` VARCHAR(20) NOT NULL,
  `id_cirugia` VARCHAR(20) NOT NULL,
  PRIMARY KEY (`cedula_medico`, `id_cirugia`),
  INDEX `id_cirugia` (`id_cirugia` ASC) VISIBLE,
  CONSTRAINT `medico_cirugia_ibfk_1`
    FOREIGN KEY (`cedula_medico`)

    REFERENCES `hospital`.`medico` (`cedula`), CONSTRAINT `medico_cirugia_ibfk_2` FOREIGN KEY (`id_cirugia`)
    REFERENCES `hospital`.`cirugia` (`id_cirugia`)) ENGINE=InnoDB DEFAULT CHARACTER set = utf8mb4
	COLLATE=utf8mb4_0900_ai_ci;

-- ---------------------------------------------------------------
-- Table `hospital`.`medico_hospitalizacion`
-- ---------------------------------------------------------------
CREATE TABLE IF not exists `hospital`.`medico_hospitalizacion` ( `cedula_medico` VARCHAR(20) NOT  
NULL, `id_hospitalizacion` VARCHAR(20) not NULL, PRIMARY KEY
  (`cedula_medico`, `id_hospitalizacion`),INDEX `id_hospitalizacion` (`id_hospitalizacion` 
 ASC) VISIBLE,CONSTRAINT `medico_hospitalizacion_ibfk_1` FOREIGN KEY (`cedula_medico`)
REFERENCES `hospital`.`medico`
    (`cedula`), CONSTRAINT
        `medico_hospitalizacion_ibfk_2` FOREIGN KEY (`id_hospitalizacion`) REFERENCES
   `hospital`.`hospitalizacion` (`id_hospitalizacion`)) ENGINE = InnoDB DEFAULT CHARACTER
 set = utf8mb4 COLLATE =
        utf8mb4_0900_ai_ci;

-- -----------------------------------------------------------------------
-- Table `hospital`.`pendiente`
-- ----------------------------------------------------------------
create table if not exists
   `hospital`.`pendiente` ( `id_pendiente` VARCHAR(20) not null, `descripcion` TEXT null
	DEFAULT null, `fecha_registro` DATE null DEFAULT null,
  `cumplido` TINYINT(1) null   
	DEFAULT null, `id_hospitalizacion` VARCHAR(20) not null,PRIMARY KEY
  (`id_pendiente`), INDEX
      `id_hospitalizacion` (`id_hospitalizacion` asc) VISIBLE, CONSTRAINT `pendiente_ibfk_1` FOREIGN KEY
  (`id_hospitalizacion`) REFERENCES `hospital`.`hospitalizacion`
  (`id_hospitalizacion`)) ENGINE = InnoDB DEFAULT CHARACTER set
   = utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- -----------------------------------------------------------
-- Table `hospital`.`persona_telefono`
-- -----------------------------------------------------------------
CREATE TABLE if not exists
  `hospital`.`persona_telefono` ( `cedula` VARCHAR(20) NOT null, `telefono` VARCHAR(20) not NULL, PRIMARY 
KEY (`cedula`, `telefono`),CONSTRAINT `persona_telefono_ibfk_1` FOREIGN KEY (`cedula`) REFERENCES `hospital`.`persona`
(`cedula`)) ENGINE = InnoDB DEFAULT CHARACTER set = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

-- Table `hospital`.`silla`
CREATE TABLE IF NOT EXISTS `hospital`.`silla` ( `codigo_zona` VARCHAR(20) NOT
    NULL, `calefaccion` TINYINT(1) NULL DEFAULT NULL, `reclinable` TINYINT(1) NULL DEFAULT NULL,   
    `puertos_carga` TINYINT(1) NULL DEFAULT
NULL, `apoya_brazos` TINYINT(1) NULL DEFAULT   
 NULL, PRIMARY KEY (`codigo_zona`), CONSTRAINT `silla_ibfk_1` FOREIGN KEY (`codigo_zona`) REFERENCES
`hospital`.`zona_reposo` (`codigo_zona`)) ENGINE =
  InnoDB DEFAULT CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci;

-- ---------------------------------------------------------
-- Table `hospital`.`tratamiento`
-- ----------------------------------------------------------------------
create TABLE if not exists `hospital`.`tratamiento` ( `id_ciclo` VARCHAR(20) NOT null, `fecha` DATE null
    DEFAULT NULL, `tipo_ciclo` VARCHAR(50) null DEFAULT null,
  `protocolo_quimioterapia` VARCHAR(50) null DEFAULT null, `estado` VARCHAR(20) null DEFAULT NULL,  
`cedula_paciente` VARCHAR(20) not null, `cedula_medico` VARCHAR(20) not null, `codigo_silla` VARCHAR(20) NOT   
	NULL, `codigo_cie10` VARCHAR(20) NOT
  NULL, PRIMARY KEY (`id_ciclo`), INDEX
`cedula_paciente` (`cedula_paciente` ASC) VISIBLE, INDEX `cedula_medico` (`cedula_medico` asc)
VISIBLE, INDEX `codigo_silla` (`codigo_silla` asc) 
      VISIBLE, INDEX `codigo_cie10` (`codigo_cie10` asc) VISIBLE, CONSTRAINT `tratamiento_ibfk_1` FOREIGN
    KEY (`cedula_paciente`) REFERENCES `hospital`.`paciente`
  (`cedula`), CONSTRAINT `tratamiento_ibfk_2` FOREIGN KEY (`cedula_medico`) REFERENCES `hospital`.`medico`
    (`cedula`), CONSTRAINT `tratamiento_ibfk_3` FOREIGN KEY (`codigo_silla`) REFERENCES `hospital`.`silla`
	(`codigo_zona`), CONSTRAINT `tratamiento_ibfk_4` FOREIGN KEY
(`codigo_cie10`) REFERENCES
	`hospital`.`diagnostico`
  (`codigo_cie10`)) ENGINE = InnoDB DEFAULT CHARACTER set = utf8mb4 COLLATE =
utf8mb4_0900_ai_ci;


-- Table `hospital`.`seguimiento_post_cita`
CREATE TABLE IF NOT EXISTS `hospital`.`seguimiento_post_cita` (
      `id_seguimiento` VARCHAR(20) NOT NULL, `fecha_salida`
  DATE NULL DEFAULT NULL, `destino_salida` VARCHAR(50) NULL
   DEFAULT NULL, `id_ciclo` VARCHAR(20) NOT NULL, PRIMARY KEY (`id_seguimiento`), UNIQUE INDEX `id_ciclo` (`id_ciclo`
	ASC) VISIBLE, CONSTRAINT `seguimiento_post_cita_ibfk_1` FOREIGN 
      KEY (`id_ciclo`) REFERENCES `hospital`.`tratamiento` (`id_ciclo`))   
      ENGINE=InnoDB DEFAULT CHARACTER SET = utf8mb4 COLLATE =
      utf8mb4_0900_ai_ci;
-- Table `hospital`.`seguimiento_sintoma`
CREATE TABLE if not exists
      `hospital`.`seguimiento_sintoma` ( `id_seguimiento` VARCHAR(20) NOT null, `sintoma` VARCHAR(50)
  NOT null, PRIMARY KEY (`id_seguimiento`, `sintoma`), CONSTRAINT `seguimiento_sintoma_ibfk_1`
    FOREIGN KEY (`id_seguimiento`) REFERENCES
        `hospital`.`seguimiento_post_cita` (`id_seguimiento`)) ENGINE = InnoDB DEFAULT CHARACTER set = utf8mb4
 COLLATE=utf8mb4_0900_ai_ci;  


set SQL_MODE=@OLD_SQL_MODE;
set FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS;
SET UNIQUE_CHECKS = @OLD_UNIQUE_CHECKS; 