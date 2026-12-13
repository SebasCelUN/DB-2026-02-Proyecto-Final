# Base de datos para la gestión de pacientes de una clínica de oncología

Proyecto final · Bases de Datos 2026-2 · Grupo #3 · Universidad Nacional de Colombia

Celis Juan · Mendez Diego · Gaona Esteban

MySQL 8.0 · esquema `hospital`

## Estructura

| Carpeta | Contenido |
|---|---|
| `01_Schema` | Modelo relacional, diagrama E-R y diagrama EER |
| `02_Definicion_BD` | DDL: creación y modificación de tablas |
| `03_SQL_Basico` | DML: carga de datos, sentencias de la aplicación y consultas básicas |
| `04_SQL_Avanzado` | JOIN, GROUP BY, subselects y tablas flotantes |
| `05_PL` | Constraints, funciones, concatenación, triggers, procedimientos, consultas avanzadas y pruebas |
| `06_Admon` | Roles, usuarios, permisos y pruebas de permisos |
| `07_App` | Plataforma web (React + Node.js) que usa la base con el usuario de cada rol |
| `instalar_todo.sql` | Instalación completa |

## Instalación

Requiere MySQL Server 8.0.16 o superior.

`instalar_todo.sql` crea el esquema completo: tablas, constraints, funciones, triggers, procedimientos, tablas flotantes, registros de prueba, roles, usuarios y permisos. Si el esquema `hospital` ya existe, lo elimina y lo crea de nuevo.

- **Workbench:** File → Open SQL Script → `instalar_todo.sql` → ejecutar (⚡).
- **Terminal:** `mysql -u root -p < instalar_todo.sql`

## Aplicación web

Con la base instalada:

```bash
cd 07_App
npm run demo
```

Luego abrir http://localhost:3000. Requiere Node.js 18 o superior. Instrucciones completas y guion de la demostración en [`07_App/README.md`](07_App/README.md).

## Reglas de negocio

| Regla | Implementación |
|---|---|
| RN1 · Una silla no tiene dos ciclos con horarios cruzados | Trigger sobre `tratamiento` |
| RN2 · Una cama no tiene dos hospitalizaciones activas | Trigger sobre `hospitalizacion` |
| RN3 · Una zona en mantenimiento no recibe pacientes | Triggers sobre `tratamiento` y `hospitalizacion` |
| RN4 · Una masa no queda extraída totalmente sin cirugía realizada | Trigger sobre `masa` |
| RN5 · No hay egreso con pendientes, estudios o cirugías abiertas | `sp_dar_egreso` y trigger sobre `egreso` |
| Paciente sin identificar (NN) | Trigger sobre `persona` |

## Usuarios

| Correo (aplicación) | Usuario MySQL | Contraseña | Rol |
|---|---|---|---|
| admin.ti@clinica.demo | `admin_ti` | `Admin#Clinica2026` | Administrador de la plataforma |
| auditoria@clinica.demo | `auditor_eps` | `Audit#Clinica2026` | Auditor |
| coordinacion@clinica.demo | `coord_oncologia` | `Coord#Clinica2026` | Coordinador médico |
| dr.gomez@clinica.demo | `dr_gomez` | `Espec#Clinica2026` | Médico especialista |
| dra.ruiz@clinica.demo | `dra_ruiz` | `Resid#Clinica2026` | Médico residente |
| enf.martinez@clinica.demo | `enf_martinez` | `Enfer#Clinica2026` | Enfermería |
| admisiones@clinica.demo | `admisiones_1` | `Admis#Clinica2026` | Admisiones |

Acceso administrativo: administrador de la plataforma y auditor. Acceso operativo: los demás roles.
