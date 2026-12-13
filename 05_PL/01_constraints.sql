-- =====================================================================
-- 05 PL · 01_constraints.sql
--
-- Qué hace: agrega las restricciones (constraints) que el motor hace
-- cumplir SOLO, en cada INSERT y UPDATE, sin que nadie las invoque.
--
-- Constraint = toda regla declarada en una tabla. En este proyecto:
--   PRIMARY KEY, FOREIGN KEY, UNIQUE  -> ya venían del parcial (02_Definicion_BD)
--   NOT NULL                          -> el campo es obligatorio
--   DEFAULT                           -> valor que se usa si no se envía uno
--   CHECK                             -> el valor debe cumplir una condición
--
-- Las reglas que dependen de OTRAS filas o tablas (RN1 a RN5) no se pueden
-- escribir como CHECK; esas se implementan con triggers (03_triggers.sql).
--
-- Nota: MySQL hace cumplir los CHECK desde la versión 8.0.16.
-- Para ver todas las restricciones de una tabla: SHOW CREATE TABLE persona;
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

-- ---------------------------------------------------------------------
-- Personas
-- ---------------------------------------------------------------------
-- Un paciente sin identificar se registra como "NN" (práctica habitual
-- en Colombia). El DEFAULT cubre el caso en que no se envía el nombre;
-- el trigger trg_persona_nn (03_triggers.sql) genera además una cédula
-- temporal única (NN-0001, NN-0002...).
ALTER TABLE `persona`
  MODIFY `nombres`   VARCHAR(60) NOT NULL DEFAULT 'NN',
  MODIFY `apellidos` VARCHAR(60) NOT NULL DEFAULT 'NN',
  ADD CONSTRAINT `chk_persona_sexo`
    CHECK (`sexo` IN ('F', 'M', 'I'));          -- F, M o I (intersexual)

ALTER TABLE `paciente`
  ADD CONSTRAINT `chk_paciente_tipo_sangre`
    CHECK (`tipo_sangre` IN ('O+','O-','A+','A-','B+','B-','AB+','AB-'));

ALTER TABLE `medico`
  MODIFY `registro_medico` VARCHAR(50) NOT NULL,
  MODIFY `especialidad`    VARCHAR(50) NOT NULL,
  MODIFY `cargo`           VARCHAR(20) NOT NULL,
  ADD CONSTRAINT `chk_medico_cargo`
    CHECK (`cargo` IN ('especialista', 'residente'));

-- ---------------------------------------------------------------------
-- Infraestructura
-- ---------------------------------------------------------------------
ALTER TABLE `habitacion`
  MODIFY `piso` INT NOT NULL,
  ADD CONSTRAINT `chk_habitacion_piso` CHECK (`piso` > 0);

-- id_habitacion es clave foránea: MySQL solo deja volverla NOT NULL si se
-- desactiva por un momento la revisión de claves foráneas.
SET FOREIGN_KEY_CHECKS = 0;
ALTER TABLE `zona_reposo`
  MODIFY `estado`        VARCHAR(20) NOT NULL DEFAULT 'disponible',
  MODIFY `trendelenburg` TINYINT(1)  NOT NULL DEFAULT 0,
  MODIFY `id_habitacion` VARCHAR(20) NOT NULL,
  ADD CONSTRAINT `chk_zona_estado`
    CHECK (`estado` IN ('disponible', 'ocupada', 'mantenimiento'));
SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------------------------------------------------
-- Hospitalización y egreso
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- Tratamiento (ciclos de quimioterapia)
-- ---------------------------------------------------------------------
ALTER TABLE `tratamiento`
  MODIFY `fecha`       DATE        NOT NULL,
  MODIFY `hora_inicio` TIME        NOT NULL,
  MODIFY `hora_fin`    TIME        NOT NULL,
  MODIFY `estado`      VARCHAR(20) NOT NULL DEFAULT 'programado',
  ADD CONSTRAINT `chk_tratamiento_horas`
    CHECK (`hora_fin` > `hora_inicio`),       -- CHECK que compara dos columnas
  ADD CONSTRAINT `chk_tratamiento_estado`
    CHECK (`estado` IN ('programado', 'aplicado', 'cancelado'));

ALTER TABLE `seguimiento_post_cita`
  MODIFY `fecha_salida` DATE NOT NULL;

-- ---------------------------------------------------------------------
-- Cirugías
-- ---------------------------------------------------------------------
ALTER TABLE `procedimiento`
  MODIFY `nombre` VARCHAR(100) NOT NULL;

ALTER TABLE `cirugia`
  MODIFY `fecha`     DATE       NOT NULL,
  MODIFY `realizada` TINYINT(1) NOT NULL DEFAULT 0,
  ADD CONSTRAINT `chk_cirugia_realizada` CHECK (`realizada` IN (0, 1));

-- ---------------------------------------------------------------------
-- Seguimiento: complicaciones, estudios y masas
-- ---------------------------------------------------------------------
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
  -- Un estudio marcado "con_resultado" debe tener el resultado escrito.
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
