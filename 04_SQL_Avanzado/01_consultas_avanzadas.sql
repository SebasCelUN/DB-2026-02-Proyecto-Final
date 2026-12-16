-- ========================================================
-- 04 SQL Avanzado · JOIN, GROUP BY y subselects
-- Las tablas flotantes están en 02_tablas_flotantes.sql.

SET NAMES utf8mb4;  

USE `hospital`;
-- ========================================================
-- JOIN
-- ===============================================

-- J1. Censo de hospitalizados (INNER JOIN de cinco tablas).
select h.num_registro,
	fn_nombre_completo(h.cedula_paciente) as paciente, pa.eps, hab.piso, h.codigo_cama,
  h.tipo_ingreso,
 h.fecha_ingreso from hospitalizacion h join persona p
 on p.cedula = h.cedula_paciente join paciente pa on pa.cedula = h.cedula_paciente join zona_reposo  
z on z.codigo_zona = h.codigo_cama join habitacion hab on hab.id_habitacion
    = z.id_habitacion where h.estado = 'activa' order
 by hab.piso, h.codigo_cama;
-- J2. Mapa de camas con su paciente actual (LEFT JOIN: incluye camas vacías).
select c.codigo_zona as cama,z.estado, h.num_registro,
fn_nombre_completo(h.cedula_paciente) as paciente from cama c join zona_reposo z on z.codigo_zona = c.codigo_zona   
  left join
      hospitalizacion h on h.codigo_cama = c.codigo_zona and h.estado = 'activa' order by c.codigo_zona;
-- J3. Cirugías con sus procedimientos y equipo médico (tablas puente N:M).
SELECT ci.id_cirugia, ci.fecha, if(ci.realizada = 1, 'realizada', 'programada') as estado,
	pr.nombre AS procedimiento,
	fn_nombre_completo(m.cedula) as medico, m.cargo from cirugia ci join
	cirugia_procedimiento cp on cp.id_cirugia =
  ci.id_cirugia join procedimiento pr on  
    pr.codigo_procedimiento = cp.codigo_procedimiento join medico_cirugia
    mc ON mc.id_cirugia = ci.id_cirugia join medico m ON
   m.cedula = mc.cedula_medico order by ci.fecha, ci.id_cirugia;
-- J4. Agenda de quimioterapia de un día.
SELECT t.hora_inicio, t.hora_fin, t.codigo_silla, 
	fn_nombre_completo(t.cedula_paciente) AS
	paciente,
   t.protocolo_quimioterapia, d.descripcion AS diagnostico, fn_nombre_completo(t.cedula_medico) AS
medico_que_ordena, t.estado FROM tratamiento t JOIN diagnostico d ON
d.codigo_cie10 = t.codigo_cie10 WHERE t.fecha =
        '2026-12-01' ORDER
BY t.codigo_silla, t.hora_inicio;

-- J5. Historial de estudios por paciente, con la hospitalización si aplica.
SELECT
  fn_nombre_completo(e.cedula_paciente) AS
        paciente, e.fecha_solicitud, e.tipo,
e.descripcion, e.estado, COALESCE(h.num_registro, 'Ambulatorio') AS hospitalizacion
      FROM estudio e JOIN paciente pa ON pa.cedula
 = e.cedula_paciente LEFT JOIN hospitalizacion h ON h.id_hospitalizacion = e.id_hospitalizacion ORDER
  BY paciente, e.fecha_solicitud;

-- J6. Masas con los estudios que las evaluaron.
select m.id_masa,  
  fn_nombre_completo(m.cedula_paciente) as paciente,m.localizacion,
  m.naturaleza, e.descripcion as estudio, e.resultado from masa m join estudio_masa em on em.id_masa =
   m.id_masa join estudio e on e.id_estudio = em.id_estudio order by m.id_masa,e.fecha_solicitud;


-- =================================
-- GROUP BY
-- ===================================================

-- G1. Hospitalizaciones por diagnóstico.
SELECT d.codigo_cie10, d.descripcion, COUNT(*) AS hospitalizaciones FROM
 hospitalizacion_diagnostico hd JOIN diagnostico d ON d.codigo_cie10 = 
    hd.codigo_cie10 GROUP BY d.codigo_cie10, d.descripcion ORDER BY hospitalizaciones DESC, d.codigo_cie10;

-- G2. Ciclos aplicados por mes y protocolo.
SELECT DATE_FORMAT(fecha,'%Y-%m') AS mes,
protocolo_quimioterapia,COUNT(*) AS ciclos FROM tratamiento WHERE estado='aplicado' GROUP BY mes,
   protocolo_quimioterapia ORDER BY mes, ciclos DESC;

-- G3. Médicos con dos o más pacientes activos (GROUP BY con HAVING).
select fn_nombre_completo(m.cedula) as medico, m.cargo, count(*) as pacientes_activos from   
  medico_hospitalizacion mh join hospitalizacion h on
h.id_hospitalizacion = mh.id_hospitalizacion
  join medico m on m.cedula = mh.cedula_medico where h.estado = 'activa' group by
 m.cedula, m.cargo having count(*) >= 2 order by pacientes_activos
  desc;

-- G4. Síntomas más reportados después de la quimioterapia.
select sintoma, count(*) as veces from 
 seguimiento_sintoma GROUP BY sintoma ORDER BY
veces desc;

-- G5. Estancia promedio, mínima y máxima por tipo de ingreso.
SELECT h.tipo_ingreso,count(*) as
egresos, round(AVG(datediff(e.fecha_egreso,  
      h.fecha_ingreso)),1) as estancia_promedio, min(datediff(e.fecha_egreso, h.fecha_ingreso)) as
    minima, max(datediff(e.fecha_egreso,
   h.fecha_ingreso)) as maxima from hospitalizacion h join egreso e ON e.id_hospitalizacion =
   h.id_hospitalizacion GROUP BY
    h.tipo_ingreso;

-- ==================================================================
-- SUBSELECTS
-- ====================================

-- S1. Hospitalizaciones que no pueden egresar (RN5), con EXISTS.
SELECT h.num_registro, fn_nombre_completo(h.cedula_paciente) AS paciente FROM hospitalizacion h where
 h.estado = 'activa' AND ( exists (select 1 FROM pendiente pe WHERE
        pe.id_hospitalizacion=h.id_hospitalizacion 
    AND pe.cumplido=0) or exists (SELECT 1 from estudio es WHERE es.id_hospitalizacion=h.id_hospitalizacion AND
	es.estado = 'pendiente') OR EXISTS (SELECT 1 FROM cirugia ci where 
      ci.id_hospitalizacion=h.id_hospitalizacion AND ci.realizada=0));

-- S2. Masas malignas sin extraer y sin cirugía asignada (NOT IN).
select m.id_masa, m.localizacion, m.tamano_cm3,
        fn_nombre_completo(m.cedula_paciente) as paciente
  FROM masa m WHERE m.naturaleza = 'maligna' AND m.estado_extraccion =
'sin_extraer' AND m.id_masa NOT IN (SELECT id_masa FROM cirugia_masa);

-- S3. Pacientes con estancia mayor al promedio de los hospitalizados.
SELECT h.num_registro,fn_nombre_completo(h.cedula_paciente) AS
  paciente,DATEDIFF(CURDATE(), h.fecha_ingreso) AS dias FROM hospitalizacion h WHERE h.estado =
      'activa' AND   
  DATEDIFF(CURDATE(),h.fecha_ingreso) > (SELECT AVG(DATEDIFF(CURDATE(), fecha_ingreso)) FROM   
  hospitalizacion WHERE
 estado='activa');   

-- S4. Número de cirugías y complicaciones por hospitalización
--     (subselects en el SELECT).
SELECT h.num_registro, h.estado, (SELECT COUNT(*) FROM
	cirugia ci WHERE ci.id_hospitalizacion = h.id_hospitalizacion) AS cirugias, (SELECT COUNT(*) FROM
 complicacion co WHERE
        co.id_hospitalizacion = h.id_hospitalizacion) AS complicaciones FROM   
	hospitalizacion h ORDER BY h.num_registro;

-- S5. Médicos que también son pacientes (IN).
select fn_nombre_completo(m.cedula) AS persona, m.especialidad FROM medico m where m.cedula  
in (select cedula FROM paciente);
