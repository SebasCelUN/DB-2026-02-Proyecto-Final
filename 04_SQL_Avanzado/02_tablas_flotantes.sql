-- ===========================================================
-- 04 SQL Avanzado · Tablas flotantes
-- 1. Tablas flotantes guardadas en la base (CREATE VIEW): 5.
-- 2. Tablas flotantes dentro de una consulta (subconsulta en el FROM): 5.
-- =================================================================
SET NAMES utf8mb4;  

USE `hospital`;
-- ============================================================
-- 1. Tablas flotantes guardadas (vistas)

-- vista_censo: hospitalizaciones activas con paciente, ubicación,
-- diagnósticos, médicos, pendientes abiertos y si puede egresar.
-- Diagnósticos, médicos y pendientes se calculan en tablas flotantes
-- separadas para que cada una aporte una sola fila por hospitalización.
create or replace view 
vista_censo as select h.id_hospitalizacion, h.num_registro,
        fn_ubicacion(h.codigo_cama) as ubicacion, h.cedula_paciente,
    fn_nombre_completo(h.cedula_paciente)
  as paciente, fn_edad(p.fecha_nacimiento) as edad, pa.eps, h.tipo_ingreso,
      h.plan,h.fecha_ingreso, fn_dias_estancia(h.id_hospitalizacion) as
dias_estancia, dx.diagnosticos,
      md.medicos,coalesce(pe.pendientes_abiertos, 0) as
pendientes_abiertos,
fn_bloqueos_egreso(h.id_hospitalizacion)=0 as puede_egresar from hospitalizacion h join persona p on
  p.cedula=h.cedula_paciente join paciente pa on pa.cedula=h.cedula_paciente left
      join ( select id_hospitalizacion,
 GROUP_CONCAT(codigo_cie10 order by codigo_cie10 SEPARATOR ', ') as diagnosticos from
        hospitalizacion_diagnostico group by id_hospitalizacion
  ) dx on dx.id_hospitalizacion=h.id_hospitalizacion left join ( select
   mh.id_hospitalizacion,GROUP_CONCAT(fn_nombre_completo(mh.cedula_medico)
  order by mh.cedula_medico SEPARATOR ', ') as medicos from medico_hospitalizacion mh group by 
	mh.id_hospitalizacion ) md on md.id_hospitalizacion
        = h.id_hospitalizacion left join (
  select id_hospitalizacion, count(*) as pendientes_abiertos from pendiente where cumplido=0 group by
    id_hospitalizacion ) pe on pe.id_hospitalizacion=h.id_hospitalizacion where h.estado =
  'activa';
-- vista_ocupacion: estado de cada cama y silla, sin datos clínicos.
create OR REPLACE VIEW vista_ocupacion AS select
 z.codigo_zona, if(c.codigo_zona is not null, 'cama', 'silla') as tipo,
  fn_ubicacion(z.codigo_zona) 
as ubicacion, hab.piso, z.estado,
h.num_registro, fn_nombre_completo(h.cedula_paciente) AS
  paciente, h.fecha_ingreso FROM
   zona_reposo z JOIN habitacion hab on hab.id_habitacion = z.id_habitacion left
  join cama c ON c.codigo_zona = z.codigo_zona left join hospitalizacion h ON h.codigo_cama =
	z.codigo_zona AND h.estado = 'activa';  

-- vista_agenda_quimio: ciclos programados con paciente, silla y médico.
CREATE OR REPLACE VIEW vista_agenda_quimio AS
        SELECT t.id_ciclo,t.fecha,
t.hora_inicio, t.hora_fin, fn_ubicacion(t.codigo_silla) AS silla,
t.cedula_paciente, fn_nombre_completo(t.cedula_paciente) AS paciente,
        t.protocolo_quimioterapia, t.tipo_ciclo,t.codigo_cie10,
 fn_nombre_completo(t.cedula_medico) AS medico FROM tratamiento t WHERE t.estado = 'programado';

-- vista_alertas_egreso: hospitalizaciones activas con lo que falta para
-- el egreso (RN5).
CREATE OR REPLACE view vista_alertas_egreso AS SELECT
    h.id_hospitalizacion, h.num_registro, fn_nombre_completo(h.cedula_paciente)
  AS paciente, fn_ubicacion(h.codigo_cama) as ubicacion, COALESCE(pe.total, 0) AS
  pendientes_sin_cumplir, COALESCE(es.total, 0) as estudios_sin_resultado, COALESCE(ci.total, 0) AS
 cirugias_sin_realizar FROM hospitalizacion h left join ( select
  id_hospitalizacion, COUNT(*) AS total from
	pendiente WHERE cumplido = 0 GROUP BY
  id_hospitalizacion ) pe on
   pe.id_hospitalizacion = h.id_hospitalizacion
LEFT JOIN ( select id_hospitalizacion, COUNT(*) as total FROM estudio WHERE estado =
	'pendiente' GROUP BY id_hospitalizacion ) es on es.id_hospitalizacion = h.id_hospitalizacion LEFT JOIN
( SELECT id_hospitalizacion, COUNT(*) AS total from cirugia where realizada = 0
 GROUP BY id_hospitalizacion ) ci on ci.id_hospitalizacion =
      h.id_hospitalizacion WHERE h.estado = 'activa' AND COALESCE(pe.total, 0) +
COALESCE(es.total, 0) + COALESCE(ci.total, 0) > 0;

-- vista_masas_pendientes: masas sin extraer con su cirugía programada, si existe.
create or replace VIEW vista_masas_pendientes as select m.id_masa,  
	fn_nombre_completo(m.cedula_paciente) as
  paciente, m.localizacion, m.naturaleza, m.tamano_cm3,
  m.fecha_deteccion, ci.id_cirugia, ci.fecha as
fecha_cirugia FROM masa m LEFT JOIN
    cirugia_masa cm on cm.id_masa =
  m.id_masa LEFT JOIN cirugia ci ON
      ci.id_cirugia = cm.id_cirugia AND ci.realizada = 0 WHERE m.estado_extraccion =
    'sin_extraer';


-- ==================================================
-- 2. Tablas flotantes dentro de una consulta

-- F1. Pendientes y estudios abiertos por paciente hospitalizado.
SELECT h.num_registro, fn_nombre_completo(h.cedula_paciente) as paciente, COALESCE(pen.abiertos, 0) AS
pendientes_abiertos,
 COALESCE(est.sin_resultado, 0) AS estudios_sin_resultado FROM
hospitalizacion h left join ( SELECT id_hospitalizacion,  
	COUNT(*) AS abiertos FROM pendiente WHERE cumplido = 0 GROUP BY
   id_hospitalizacion ) AS pen  
	ON pen.id_hospitalizacion = h.id_hospitalizacion left join ( SELECT id_hospitalizacion, COUNT(*)
  AS sin_resultado FROM estudio WHERE estado = 'pendiente' GROUP
	BY id_hospitalizacion ) AS est on est.id_hospitalizacion = h.id_hospitalizacion where
   h.estado = 'activa' ORDER BY
	pendientes_abiertos + estudios_sin_resultado DESC;

-- F2. Porcentaje de ocupación de camas por piso.
select pisos.piso, pisos.total_camas, pisos.ocupadas, round(100 * pisos.ocupadas /
 pisos.total_camas, 1) as
porcentaje_ocupacion from ( select hab.piso, count(*) as total_camas, sum(z.estado =  
        'ocupada') as ocupadas from cama c join zona_reposo z on z.codigo_zona = c.codigo_zona join
  habitacion hab on hab.id_habitacion = z.id_habitacion group by
hab.piso ) as pisos order by pisos.piso;

-- F3. Último ciclo aplicado de cada paciente.
select fn_nombre_completo(t.cedula_paciente) AS paciente, t.fecha AS
  ultimo_ciclo, t.protocolo_quimioterapia from
tratamiento t join ( select cedula_paciente, max(fecha) AS fecha from
tratamiento WHERE estado='aplicado' GROUP BY cedula_paciente ) AS ult ON 
 ult.cedula_paciente = 
t.cedula_paciente and ult.fecha = t.fecha WHERE t.estado =
  'aplicado' ORDER BY ultimo_ciclo desc;

-- F4. Actividad de cada médico: hospitalizaciones y cirugías.
select fn_nombre_completo(m.cedula) as
        medico,m.especialidad,
    coalesce(hos.total, 0) as hospitalizaciones, coalesce(cir.total, 0) as
cirugias from medico m left
    join ( select cedula_medico, count(*) as total from medico_hospitalizacion group by cedula_medico ) as hos on
hos.cedula_medico=m.cedula left join
    ( select cedula_medico, count(*) as total from medico_cirugia group by cedula_medico ) as cir on
 cir.cedula_medico = m.cedula order by
    hospitalizaciones desc;

-- F5. Estancia promedio por diagnóstico en hospitalizaciones con egreso.
select d.codigo_cie10,   
  d.descripcion, round(avg(est.dias), 1) as estancia_promedio from ( select
        h.id_hospitalizacion, datediff(e.fecha_egreso,
  h.fecha_ingreso) as dias from hospitalizacion h join egreso e on e.id_hospitalizacion =
   h.id_hospitalizacion ) as est join hospitalizacion_diagnostico hd
	on hd.id_hospitalizacion =
 est.id_hospitalizacion join diagnostico d on d.codigo_cie10
  = hd.codigo_cie10 group by d.codigo_cie10, d.descripcion order by estancia_promedio desc;
