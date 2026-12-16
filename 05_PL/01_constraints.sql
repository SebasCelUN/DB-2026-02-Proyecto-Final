-- 05 PL · Constraints
-- NOT NULL, DEFAULT y CHECK. Las claves primarias, foráneas y UNIQUE
-- están definidas en 02_Definicion_BD.

SET NAMES utf8mb4;  

USE `hospital`;
-- --------------------------------------------------------
-- Personas
-- --------------------------------------------------
-- Paciente sin identificar: nombre por defecto 'NN'.
ALTER TABLE `persona` MODIFY `nombres` VARCHAR(60) NOT null DEFAULT 'NN', MODIFY `apellidos` VARCHAR(60) NOT  
    NULL DEFAULT 'NN', ADD
CONSTRAINT `chk_persona_sexo` CHECK (`sexo`
    IN ('F', 'M', 'I'));


ALTER TABLE `paciente` ADD CONSTRAINT `chk_paciente_tipo_sangre` CHECK (`tipo_sangre` IN ('O+','O-', 'A+','A-', 'B+', 'B-', 'AB+','AB-'));
ALTER TABLE `medico` MODIFY
        `registro_medico` VARCHAR(50) NOT NULL, MODIFY `especialidad` VARCHAR(50) NOT NULL, MODIFY `cargo`
    VARCHAR(20) NOT NULL, ADD CONSTRAINT `chk_medico_cargo` CHECK
      (`cargo` IN ('especialista','residente'));

-- -------------------------------------------------------
-- Infraestructura
-- ------------------------------------
ALTER TABLE `habitacion` MODIFY
  `piso` INT NOT NULL, ADD CONSTRAINT `chk_habitacion_piso` CHECK (`piso` > 0);

SET FOREIGN_KEY_CHECKS = 0;
ALTER TABLE `zona_reposo` MODIFY `estado` VARCHAR(20) NOT NULL DEFAULT 'disponible', MODIFY `trendelenburg`
    TINYINT(1) NOT NULL DEFAULT 0,MODIFY `id_habitacion` VARCHAR(20) NOT NULL,ADD
 CONSTRAINT `chk_zona_estado` CHECK (`estado` IN ('disponible', 'ocupada',
	'mantenimiento'));
SET FOREIGN_KEY_CHECKS = 1;


-- ------------------------------------------------------------
-- Hospitalización y egreso
-- ------------------------------------------------------------------------
alter table `hospitalizacion` MODIFY `num_registro` VARCHAR(50) not null, MODIFY  
 `fecha_ingreso` DATE not null,MODIFY `tipo_ingreso` VARCHAR(50) not null, MODIFY `estado`
	VARCHAR(20) not null DEFAULT 'activa', add CONSTRAINT
 `chk_hosp_tipo_ingreso` CHECK (`tipo_ingreso` in
  ('cirugia','complicacion','manejo_dolor',
'cuidado_paliativo')),add CONSTRAINT `chk_hosp_estado` CHECK
	(`estado` in ('activa', 'egresada'));

alter table `egreso` MODIFY `fecha_egreso` DATE
  NOT NULL, MODIFY `destino` VARCHAR(50) not NULL, add
CONSTRAINT
   `chk_egreso_destino` CHECK
    (`destino` in ('casa', 'ciudad_origen',
 'rehabilitacion', 'remision'));

ALTER TABLE `pendiente` MODIFY `descripcion`  
        TEXT NOT NULL, MODIFY `fecha_registro` DATE NOT NULL,MODIFY `cumplido`
	TINYINT(1) NOT NULL DEFAULT 0, ADD CONSTRAINT `chk_pendiente_cumplido` CHECK
  (`cumplido` IN (0, 1));

-- -------------------------------
-- Tratamiento (ciclos de quimioterapia)
-- -------------------------------------------------------------------
alter TABLE `tratamiento` MODIFY `fecha` DATE not null, MODIFY
  `hora_inicio` TIME not NULL, MODIFY `hora_fin` TIME NOT null, MODIFY
  `estado` VARCHAR(20) NOT NULL
      DEFAULT 'programado',add CONSTRAINT
  `chk_tratamiento_horas` CHECK (`hora_fin` > `hora_inicio`), add CONSTRAINT
        `chk_tratamiento_estado` CHECK (`estado` IN ('programado','aplicado',
      'cancelado'));

alter TABLE `seguimiento_post_cita` MODIFY `fecha_salida`
DATE not null;

-- --------------------------------------------------------------
-- Cirugías
ALTER TABLE `procedimiento` MODIFY `nombre` VARCHAR(100) NOT NULL;


alter table `cirugia` MODIFY `fecha` DATE not null, MODIFY `realizada` TINYINT(1) not null
      DEFAULT 0, add CONSTRAINT `chk_cirugia_realizada` CHECK (`realizada` in (0, 1));

-- Seguimiento: complicaciones, estudios y masas
ALTER TABLE `complicacion` MODIFY `tipo`
 VARCHAR(50) NOT null,MODIFY `fecha` DATE NOT null, MODIFY `resuelta` TINYINT(1)
	NOT null DEFAULT 0,add CONSTRAINT `chk_complicacion_resuelta` CHECK (`resuelta` in (0,1));
ALTER table `estudio` MODIFY `tipo` VARCHAR(50) not null, MODIFY
  `fecha_solicitud` DATE not null, MODIFY
    `estado` VARCHAR(20) NOT null DEFAULT 'pendiente',ADD CONSTRAINT
      `chk_estudio_tipo` CHECK (`tipo` in ('laboratorio', 'imagen', 'patologia','cultivo')), add CONSTRAINT
  `chk_estudio_estado` CHECK (`estado` in ('pendiente', 'con_resultado')), ADD CONSTRAINT
    `chk_estudio_resultado` CHECK (`estado`='pendiente' OR `resultado` IS
NOT NULL);


alter table `masa` MODIFY `localizacion`
VARCHAR(100) not null, MODIFY `naturaleza` VARCHAR(30) not null DEFAULT 'sin_determinar',
  MODIFY `fecha_deteccion` DATE not null, MODIFY `estado_extraccion` VARCHAR(30) not
        null DEFAULT 'sin_extraer', add CONSTRAINT `chk_masa_naturaleza` CHECK
      (`naturaleza` in ('maligna', 'benigna', 'sin_determinar')), add
CONSTRAINT `chk_masa_extraccion` CHECK
    (`estado_extraccion` in ('sin_extraer', 'extraida_parcial', 'extraida_total', 'no_requiere')), add
	CONSTRAINT `chk_masa_tamano` CHECK
        (`tamano_cm3` is null or
        `tamano_cm3` > 0);
