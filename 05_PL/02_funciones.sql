-- =====================================================================
-- 05 PL · 02_funciones.sql
--
-- Qué hace: crea funciones almacenadas. Una función recibe datos,
-- calcula algo y DEVUELVE UN VALOR. Quedan guardadas en la base y se
-- usan dentro de cualquier consulta, por ejemplo:
--     SELECT fn_nombre_completo(cedula), fn_edad(fecha_nacimiento) FROM persona;
--
-- Incluye:
--   * Atributos derivados del modelo E-R (no se guardan, se calculan):
--       fn_edad, fn_dias_estancia, fn_dias_desde_inicio
--   * Concatenación (CONCAT y CONCAT_WS):
--       fn_nombre_completo, fn_ubicacion
--   * Apoyo a la regla RN5:
--       fn_bloqueos_egreso
--
-- Sobre DETERMINISTIC / NO SQL / READS SQL DATA: MySQL exige declarar
-- una de estas características cuando el registro binario (binlog)
-- está activo, que es lo normal en MySQL 8.
-- =====================================================================

SET NAMES utf8mb4;
USE `hospital`;

DROP FUNCTION IF EXISTS fn_edad;
DROP FUNCTION IF EXISTS fn_dias_estancia;
DROP FUNCTION IF EXISTS fn_dias_desde_inicio;
DROP FUNCTION IF EXISTS fn_nombre_completo;
DROP FUNCTION IF EXISTS fn_ubicacion;
DROP FUNCTION IF EXISTS fn_bloqueos_egreso;

DELIMITER $$

-- ---------------------------------------------------------------------
-- fn_edad: edad en años cumplidos (atributo derivado de Persona).
-- Uso: SELECT fn_edad('1980-05-20');
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_edad(p_fecha_nacimiento DATE)
RETURNS INT
NOT DETERMINISTIC        -- depende de la fecha de hoy
NO SQL
BEGIN
  IF p_fecha_nacimiento IS NULL THEN
    RETURN NULL;         -- paciente NN sin fecha conocida
  END IF;
  RETURN TIMESTAMPDIFF(YEAR, p_fecha_nacimiento, CURDATE());
END$$

-- ---------------------------------------------------------------------
-- fn_dias_estancia: días que lleva (o llevó) un paciente hospitalizado
-- (atributo derivado de Hospitalización). Si ya tiene egreso, cuenta
-- hasta la fecha de egreso; si no, hasta hoy.
-- Uso: SELECT fn_dias_estancia('HOS-0001');
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- fn_dias_desde_inicio: días desde un ciclo de tratamiento
-- (atributo derivado de Tratamiento).
-- Uso: SELECT id_ciclo, fn_dias_desde_inicio(fecha) FROM tratamiento;
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_dias_desde_inicio(p_fecha DATE)
RETURNS INT
NOT DETERMINISTIC
NO SQL
BEGIN
  RETURN DATEDIFF(CURDATE(), p_fecha);
END$$

-- ---------------------------------------------------------------------
-- fn_nombre_completo (CONCATENACIÓN): "nombres apellidos" de una persona.
-- Uso: SELECT fn_nombre_completo('52123456');  -> 'Laura Marcela Rincón Pardo'
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- fn_ubicacion (CONCATENACIÓN): texto legible de una cama o silla.
-- Uso: SELECT fn_ubicacion('912B');  -> 'Piso 9 - Hab. 912 - Cama 912B'
--      SELECT fn_ubicacion('701-S3');-> 'Piso 7 - Hab. 701 - Silla 701-S3'
-- CONCAT_WS ("with separator") pega varios textos con el mismo separador.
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

-- ---------------------------------------------------------------------
-- fn_bloqueos_egreso: cuántas cosas impiden dar egreso (regla RN5):
-- pendientes sin cumplir + estudios sin resultado + cirugías sin realizar.
-- 0 significa que el paciente sí puede egresar.
-- Uso: SELECT fn_bloqueos_egreso('HOS-0001');
-- ---------------------------------------------------------------------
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
