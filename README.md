# Base de datos para la gestión de pacientes de una clínica de oncología

Proyecto final · Bases de Datos 2026-2 · Grupo #3 · Universidad Nacional de Colombia

Celis Juan · Mendez Diego · Gaona Esteban

Motor: **MySQL 8.0** · Esquema: `hospital`

## Estructura

Las carpetas siguen el mismo orden de los temas del proyecto:

| Carpeta | Tema | Archivos |
|---|---|---|
| `01_Schema/` | Modelo E-R y modelo relacional (abstracción) | `modelo_relacional.md` |
| `02_Definicion_BD/` | Schema, tablas y campos (DDL) | `01_crear_tablas.sql` (script del parcial), `02_alter_cambios.sql` (cambios del proyecto final) |
| `03_SQL_Basico/` | Datos, DML y consultas básicas | `01_datos.sql`, `02_dml_app.sql`, `03_consultas_basicas.sql` |
| `04_SQL_Avanzado/` | JOIN, tablas flotantes, GROUP BY, subselects | `consultas_avanzadas.sql` |
| `05_PL/` | Constraints, funciones, concatenación, triggers, procedures, vistas | `01_constraints.sql` … `05_vistas.sql`, `06_pruebas.sql` |
| `06_Admon/` | Roles, usuarios y permisos | `roles_usuarios_permisos.sql`, `pruebas_permisos.sql` |
| `07_App/` | Aplicación web y conexión *(fase 2)* | |
| `08_Informe/` | Informe *(fase 3)* | |
| `instalar_todo.sql` | Instalación completa en un solo archivo | |

## Instalación

Requisitos: MySQL Server 8.0.16 o superior (para que se cumplan los `CHECK`) y MySQL Workbench.

> ⚠️ La instalación **borra** el esquema `hospital` si ya existe.

**Con Workbench:** abrir `instalar_todo.sql` (File → Open SQL Script) y ejecutarlo completo con el rayo ⚡. Luego refrescar la lista de esquemas.

**Con la terminal:**

```bash
mysql -u root -p < instalar_todo.sql
```

### Orden de ejecución

`instalar_todo.sql` une los scripts en este orden:

1. `02_Definicion_BD`: crea las tablas y aplica los cambios.
2. `05_PL`: constraints, funciones, triggers, procedimientos y vistas.
3. `03_SQL_Basico/01_datos.sql`: carga los datos de prueba.
4. `06_Admon`: crea roles, usuarios y permisos.

Los datos se cargan **después** de PL a propósito, para que pasen por las reglas y demuestren que las cumplen.

Si se cambia algún script, se vuelve a generar el instalador con:

```bash
bash herramientas/generar_instalador.sh
```

### Archivos de demostración (no se instalan)

Se ejecutan aparte, sobre la base ya instalada:

| Archivo | Qué muestra |
|---|---|
| `03_SQL_Basico/02_dml_app.sql` | El SQL real de cada acción de la app, como una historia completa: registrar, hospitalizar, atender y dar egreso |
| `03_SQL_Basico/03_consultas_basicas.sql` | Consultas sobre una sola tabla |
| `04_SQL_Avanzado/consultas_avanzadas.sql` | JOIN, tablas flotantes, GROUP BY y subselects |
| `05_PL/06_pruebas.sql` | Un caso que falla y uno que pasa para cada constraint, trigger y procedimiento |
| `06_Admon/pruebas_permisos.sql` | Qué puede y qué no puede hacer cada rol |

## Reglas de negocio implementadas

| Regla | Dónde |
|---|---|
| RN1 · Una silla no puede tener dos ciclos con horarios cruzados | Trigger `trg_tratamiento_bi` / `_bu` |
| RN2 · Una cama no puede tener dos hospitalizaciones activas | Trigger `trg_hospitalizacion_bi` / `_bu` |
| RN3 · Una zona en mantenimiento no recibe pacientes | Triggers de `tratamiento` y `hospitalizacion` |
| RN4 · Una masa no queda "extraída totalmente" sin cirugía realizada | Trigger `trg_masa_bi` / `_bu` |
| RN5 · No hay egreso con pendientes, estudios o cirugías abiertas | Procedimiento `sp_dar_egreso` + trigger `trg_egreso_bi` |
| Paciente sin identificar (NN) | Trigger `trg_persona_nn` + `DEFAULT 'NN'` |

## Usuarios de demostración

| Usuario | Rol | Contraseña |
|---|---|---|
| `admin_ti` | Administrador de la plataforma | `Admin#Clinica2026` |
| `coord_oncologia` | Coordinador médico | `Coord#Clinica2026` |
| `dr_gomez` | Médico especialista | `Espec#Clinica2026` |
| `dra_ruiz` | Médico residente | `Resid#Clinica2026` |
| `enf_martinez` | Enfermería | `Enfer#Clinica2026` |
| `admisiones_1` | Admisiones | `Admis#Clinica2026` |
| `auditor_eps` | Auditor | `Audit#Clinica2026` |

Son contraseñas de demostración para el entorno local.
