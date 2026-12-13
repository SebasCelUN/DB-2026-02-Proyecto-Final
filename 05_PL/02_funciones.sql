-- =====================================================================
-- 05 PL · Funciones y concatenación
-- Atributos derivados: fn_edad, fn_dias_estancia, fn_dias_desde_inicio.
-- Concatenación:       fn_nombre_completo, fn_ubicacion.
-- Regla RN5:           fn_bloqueos_egreso.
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
-- fn_edad: edad en años cumplidos.
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- fn_dias_estancia: días de hospitalización hasta el egreso o hasta hoy.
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
-- fn_dias_desde_inicio: días transcurridos desde un ciclo.
-- ---------------------------------------------------------------------
CREATE FUNCTION fn_dias_desde_inicio(p_fecha DATE)
RETURNS INT
NOT DETERMINISTIC
NO SQL
BEGIN
  RETURN DATEDIFF(CURDATE(), p_fecha);
END$$

-- ---------------------------------------------------------------------
-- fn_nombre_completo: nombres y apellidos (CONCAT).
-- Ejemplo: fn_nombre_completo('52123456') -> 'Laura Marcela Rincón Pardo'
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

-- ---------------------------------------------------------------------
-- fn_bloqueos_egreso: pendientes sin cumplir + estudios sin resultado +
-- cirugías sin realizar de una hospitalización (0 = puede egresar).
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
