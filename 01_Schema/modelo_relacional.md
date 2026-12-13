# Modelo relacional · Clínica de oncología

Esquema `hospital` en MySQL 8 con **27 tablas**: 18 entidades, 7 tablas puente (relaciones N:M) y 2 tablas de atributos multivaluados.

Convenciones: **negrita** = clave primaria · *cursiva* = clave foránea (→ tabla a la que apunta).

Los cambios frente al primer parcial están marcados con 🆕 y se explican al final.

## Personas

- persona(**cedula**, nombres 🆕, apellidos 🆕, fecha_nacimiento, sexo)
- persona_telefono(***cedula*** → persona, **telefono**) · multivaluado
- paciente(***cedula*** → persona, eps, tipo_sangre) · subclase
- medico(***cedula*** → persona, registro_medico UNIQUE, especialidad, cargo) · subclase

## Infraestructura

- habitacion(**id_habitacion**, piso)
- zona_reposo(**codigo_zona**, estado, trendelenburg, *id_habitacion* → habitacion) · superclase
- cama(***codigo_zona*** → zona_reposo, sistema_oxigeno_acoplado, ruedas, barandas) · subclase
- silla(***codigo_zona*** → zona_reposo, calefaccion, reclinable, puertos_carga, apoya_brazos) · subclase

## Hospitalización

- hospitalizacion(**id_hospitalizacion**, num_registro UNIQUE, fecha_ingreso, tipo_ingreso, plan, estado, *cedula_paciente* → paciente, *codigo_cama* → cama)
- egreso(**id_egreso**, fecha_egreso, destino, condicion, *id_hospitalizacion* → hospitalizacion UNIQUE) · relación 1:1
- pendiente(**id_pendiente**, descripcion, fecha_registro, cumplido, *id_hospitalizacion* → hospitalizacion)
- diagnostico(**codigo_cie10**, descripcion)
- hospitalizacion_diagnostico(***id_hospitalizacion*** → hospitalizacion, ***codigo_cie10*** → diagnostico) · N:M
- medico_hospitalizacion(***cedula_medico*** → medico, ***id_hospitalizacion*** → hospitalizacion) · N:M

## Tratamiento (quimioterapia)

- tratamiento(**id_ciclo**, fecha, hora_inicio 🆕, hora_fin 🆕, tipo_ciclo, protocolo_quimioterapia, estado, *cedula_paciente* → paciente, *cedula_medico* → medico, *codigo_silla* → silla, *codigo_cie10* → diagnostico)
- seguimiento_post_cita(**id_seguimiento**, fecha_salida, destino_salida, *id_ciclo* → tratamiento UNIQUE) · relación 1:1
- seguimiento_sintoma(***id_seguimiento*** → seguimiento_post_cita, **sintoma**) · multivaluado

## Cirugías

- cirugia(**id_cirugia**, fecha, descripcion, realizada, *id_hospitalizacion* → hospitalizacion)
- procedimiento(**codigo_procedimiento**, nombre UNIQUE)
- cirugia_procedimiento(***id_cirugia*** → cirugia, ***codigo_procedimiento*** → procedimiento) · N:M
- medico_cirugia(***cedula_medico*** → medico, ***id_cirugia*** → cirugia) · N:M

## Seguimiento: complicaciones, estudios y masas

- complicacion(**id_complicacion**, tipo, fecha, descripcion, resuelta, *id_hospitalizacion* → hospitalizacion)
- estudio(**id_estudio**, tipo, fecha_solicitud, descripcion, estado, resultado, *cedula_paciente* → paciente, *id_hospitalizacion* → hospitalizacion NULL)
- masa(**id_masa**, localizacion, naturaleza, tamano_cm3, fecha_deteccion, estado_extraccion, *cedula_paciente* → paciente)
- cirugia_masa(***id_cirugia*** → cirugia, ***id_masa*** → masa) · N:M
- estudio_masa 🆕(***id_estudio*** → estudio, ***id_masa*** → masa) · N:M
- complicacion_estudio 🆕(***id_complicacion*** → complicacion, ***id_estudio*** → estudio) · N:M

## Atributos derivados (no se guardan, se calculan con funciones)

| Atributo | Función |
|---|---|
| edad (Persona) | `fn_edad(fecha_nacimiento)` |
| dias_estancia (Hospitalización) | `fn_dias_estancia(id_hospitalizacion)` |
| dias_desde_inicio (Tratamiento) | `fn_dias_desde_inicio(fecha)` |

## Cambios frente al primer parcial

| Cambio | Motivo |
|---|---|
| `persona.nombre` → `nombres` + `apellidos` | Registro real en Colombia y concatenación del nombre completo |
| `tratamiento.hora_inicio`, `hora_fin` | Sin horas no se puede validar RN1 (cruce de horarios en una silla) |
| Tablas `estudio_masa` y `complicacion_estudio` | Estaban en el diseño del parcial (27 tablas) pero faltaban en el script exportado (25 tablas) |
| NOT NULL, DEFAULT y CHECK | Restricciones de dominio; ver `05_PL/01_constraints.sql` |
