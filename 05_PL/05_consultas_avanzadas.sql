-- =========================================================
-- 05 PL · Consultas avanzadas
-- Consultas que usan las funciones almacenadas y la concatenación.
SET NAMES utf8mb4;  

USE `hospital`;
-- P1. Pacientes con nombre completo y edad.
SELECT
p.cedula,fn_nombre_completo(p.cedula) AS paciente, fn_edad(per.fecha_nacimiento) AS
	edad,p.eps,p.tipo_sangre FROM paciente p join persona per ON per.cedula = p.cedula ORDER BY edad DESC;

-- P2. Hospitalizaciones activas con ubicación, días de estancia y
--     número de bloqueos para el egreso.
SELECT h.num_registro,fn_ubicacion(h.codigo_cama) AS ubicacion,
  fn_nombre_completo(h.cedula_paciente) AS paciente,fn_dias_estancia(h.id_hospitalizacion) AS
        dias_estancia, fn_bloqueos_egreso(h.id_hospitalizacion) AS bloqueos_egreso
FROM hospitalizacion h WHERE h.estado = 'activa' ORDER BY dias_estancia DESC;  


-- P3. Hospitalizaciones listas para egreso (función en el WHERE).
select h.num_registro, fn_nombre_completo(h.cedula_paciente) AS paciente,
fn_ubicacion(h.codigo_cama) AS ubicacion FROM hospitalizacion h where h.estado = 'activa' and
      fn_bloqueos_egreso(h.id_hospitalizacion) =
	0;  
-- P4. Historial de quimioterapia por paciente: días desde cada ciclo y
--     síntomas reportados en una sola columna (GROUP_CONCAT).
select fn_nombre_completo(t.cedula_paciente) as paciente, t.id_ciclo, t.fecha,
  fn_dias_desde_inicio(t.fecha) as dias_desde_ciclo,
 fn_ubicacion(t.codigo_silla) as silla, t.protocolo_quimioterapia,
  GROUP_CONCAT(ss.sintoma order by ss.sintoma SEPARATOR ', ') as sintomas from tratamiento t left join
    seguimiento_post_cita sp on sp.id_ciclo = t.id_ciclo left join seguimiento_sintoma ss on
  ss.id_seguimiento = sp.id_seguimiento where t.estado = 'aplicado'
        group by t.id_ciclo order by paciente, t.fecha;

-- P5. Ficha de contacto: nombre, edad y teléfonos en una sola línea.
select concat(fn_nombre_completo(p.cedula), ' (',
   coalesce(fn_edad(p.fecha_nacimiento), '?'),
    ' años) - Tel: ',GROUP_CONCAT(t.telefono SEPARATOR ' / ')) as contacto from persona p join persona_telefono 
  t on t.cedula = p.cedula group by p.cedula;
