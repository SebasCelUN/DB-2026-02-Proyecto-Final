# Modelo relacional

Esquema `hospital` · 27 tablas: 18 entidades, 7 relaciones N:M y 2 atributos multivaluados.

PK = clave primaria · FK = clave foránea

## Personas

| Tabla | PK | Atributos | FK |
|---|---|---|---|
| persona | cedula | nombres, apellidos, fecha_nacimiento, sexo | |
| persona_telefono | cedula, telefono | | cedula → persona |
| paciente | cedula | eps, tipo_sangre | cedula → persona |
| medico | cedula | registro_medico (único), especialidad, cargo | cedula → persona |

## Infraestructura

| Tabla | PK | Atributos | FK |
|---|---|---|---|
| habitacion | id_habitacion | piso | |
| zona_reposo | codigo_zona | estado, trendelenburg | id_habitacion → habitacion |
| cama | codigo_zona | sistema_oxigeno_acoplado, ruedas, barandas | codigo_zona → zona_reposo |
| silla | codigo_zona | calefaccion, reclinable, puertos_carga, apoya_brazos | codigo_zona → zona_reposo |

## Hospitalización

| Tabla | PK | Atributos | FK |
|---|---|---|---|
| hospitalizacion | id_hospitalizacion | num_registro (único), fecha_ingreso, tipo_ingreso, plan, estado | cedula_paciente → paciente, codigo_cama → cama |
| egreso | id_egreso | fecha_egreso, destino, condicion | id_hospitalizacion → hospitalizacion (único) |
| pendiente | id_pendiente | descripcion, fecha_registro, cumplido | id_hospitalizacion → hospitalizacion |
| diagnostico | codigo_cie10 | descripcion | |
| hospitalizacion_diagnostico | id_hospitalizacion, codigo_cie10 | | id_hospitalizacion → hospitalizacion, codigo_cie10 → diagnostico |
| medico_hospitalizacion | cedula_medico, id_hospitalizacion | | cedula_medico → medico, id_hospitalizacion → hospitalizacion |

## Tratamiento

| Tabla | PK | Atributos | FK |
|---|---|---|---|
| tratamiento | id_ciclo | fecha, hora_inicio, hora_fin, tipo_ciclo, protocolo_quimioterapia, estado | cedula_paciente → paciente, cedula_medico → medico, codigo_silla → silla, codigo_cie10 → diagnostico |
| seguimiento_post_cita | id_seguimiento | fecha_salida, destino_salida | id_ciclo → tratamiento (único) |
| seguimiento_sintoma | id_seguimiento, sintoma | | id_seguimiento → seguimiento_post_cita |

## Cirugías

| Tabla | PK | Atributos | FK |
|---|---|---|---|
| cirugia | id_cirugia | fecha, descripcion, realizada | id_hospitalizacion → hospitalizacion |
| procedimiento | codigo_procedimiento | nombre (único) | |
| cirugia_procedimiento | id_cirugia, codigo_procedimiento | | id_cirugia → cirugia, codigo_procedimiento → procedimiento |
| medico_cirugia | cedula_medico, id_cirugia | | cedula_medico → medico, id_cirugia → cirugia |

## Complicaciones, estudios y masas

| Tabla | PK | Atributos | FK |
|---|---|---|---|
| complicacion | id_complicacion | tipo, fecha, descripcion, resuelta | id_hospitalizacion → hospitalizacion |
| estudio | id_estudio | tipo, fecha_solicitud, descripcion, estado, resultado | cedula_paciente → paciente, id_hospitalizacion → hospitalizacion |
| masa | id_masa | localizacion, naturaleza, tamano_cm3, fecha_deteccion, estado_extraccion | cedula_paciente → paciente |
| cirugia_masa | id_cirugia, id_masa | | id_cirugia → cirugia, id_masa → masa |
| estudio_masa | id_estudio, id_masa | | id_estudio → estudio, id_masa → masa |
| complicacion_estudio | id_complicacion, id_estudio | | id_complicacion → complicacion, id_estudio → estudio |

## Atributos derivados

| Atributo | Cálculo |
|---|---|
| edad | `fn_edad(fecha_nacimiento)` |
| dias_estancia | `fn_dias_estancia(id_hospitalizacion)` |
| dias_desde_inicio | `fn_dias_desde_inicio(fecha)` |
