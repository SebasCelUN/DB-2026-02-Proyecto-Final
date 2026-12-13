# Plataforma web · Clínica Oncológica Nacional

Aplicación de la fase 2: **React** (cliente) + **Node.js con Express y mysql2** (servidor) sobre la base `hospital` de MySQL 8.

```
Navegador (React)  →  Servidor Node (Express, puerto 3000)  →  MySQL 8 (localhost:3306)
```

Cada persona entra con su correo y el servidor se conecta a MySQL **con el usuario de su rol** (`coord_oncologia`, `enf_martinez`, etc.). Por eso los permisos los aplica la base: los botones que un rol no puede usar aparecen en gris, y si MySQL rechaza una acción la app muestra el motivo.

## Requisitos

- MySQL Server 8.0.16 o superior, encendido en `localhost:3306`.
- Node.js 18 o superior (incluye npm). Descarga: https://nodejs.org

## Cómo correr la demostración en localhost

1. **Instalar la base** (una sola vez, o cada vez que se quiera reiniciar los datos), desde la raíz del repositorio:
   - Workbench: File → Open SQL Script → `instalar_todo.sql` → ejecutar (⚡).
   - Terminal: `mysql -u root -p < instalar_todo.sql`
2. **Instalar, compilar y arrancar la app** desde esta carpeta (`07_App`):
   ```bash
   cd 07_App
   npm run demo
   ```
   La primera vez descarga las dependencias (1 a 2 minutos). Las siguientes veces basta con `npm start`.
3. Abrir **http://localhost:3000** en el navegador.
4. Elegir **Operativa** o **Administrativa**, escribir un correo de la tabla y pulsar **Ingresar**. La contraseña se llena sola.

Para detener el servidor: `Ctrl + C` en la terminal.

## Cuentas

| Área | Correo | Rol | Usuario MySQL |
|---|---|---|---|
| Operativa | coordinacion@clinica.demo | Coordinador médico | `coord_oncologia` |
| Operativa | dr.gomez@clinica.demo | Médico especialista | `dr_gomez` |
| Operativa | dra.ruiz@clinica.demo | Médico residente | `dra_ruiz` |
| Operativa | enf.martinez@clinica.demo | Enfermería | `enf_martinez` |
| Operativa | admisiones@clinica.demo | Admisiones | `admisiones_1` |
| Administrativa | admin.ti@clinica.demo | Administrador de la plataforma | `admin_ti` |
| Administrativa | auditoria@clinica.demo | Auditor | `auditor_eps` |

Las contraseñas están en el README principal y en `06_Admon/roles_usuarios_permisos.sql`.

## Guion sugerido para la sustentación

| Paso | Cuenta | Qué se demuestra |
|---|---|---|
| Ver el censo | Coordinación | `vista_censo`: JOIN, tablas flotantes y concatenación (`fn_nombre_completo`, `fn_ubicacion`) |
| Panel de resumen | Coordinación | GROUP BY y tabla flotante de ocupación por piso |
| Alertas | Coordinación | Subselects en WHERE: no pueden egresar (RN5) y masas malignas sin extraer |
| Hospitalizar en una cama ocupada (por ejemplo 801A) | Coordinación | RN2: el trigger rechaza y la app muestra el mensaje |
| Hospitalizar en la cama 803A | Coordinación | RN3: cama en mantenimiento |
| Dar egreso a un paciente con pendientes | Coordinación | RN5: `sp_dar_egreso` rechaza el egreso |
| Marcar pendiente cumplido | Enfermería | UPDATE permitido para su rol |
| Asignar un médico a una hospitalización | Coordinación | INSERT en `medico_hospitalizacion`; repetirlo da error de duplicado |
| Poner una cama libre en mantenimiento | Coordinación o Enfermería | UPDATE de `estado` en `zona_reposo` |
| Solicitar estudio y registrar su resultado | Residente | INSERT y UPDATE en `estudio` |
| Agregar pendiente y registrar salida de un ciclo con síntomas | Enfermería | INSERT en `pendiente`, `seguimiento_post_cita` y `seguimiento_sintoma` (atributo multivaluado) |
| Pasar el mouse sobre Hospitalizar o Dar egreso | Enfermería | Botones en gris: su usuario de MySQL no tiene el permiso |
| Abrir Alertas | Enfermería | Su rol no tiene SELECT sobre `masa` ni `cirugia`: la app lo indica |
| Registrar paciente sin identificar (NN) | Admisiones | Trigger `trg_persona_nn` genera el código NN-000X |
| Abrir el censo | Admisiones | Sin acceso a `vista_censo` (datos clínicos) |
| Cualquier pantalla | Auditoría | Solo lectura: todas las acciones en gris |

## Configuración opcional

Variables de entorno del servidor (si MySQL no está en los valores por defecto):

| Variable | Por defecto |
|---|---|
| `PORT` | `3000` |
| `MYSQL_HOST` | `localhost` |
| `MYSQL_PORT` | `3306` |
| `MYSQL_DATABASE` | `hospital` |
| `MYSQL_SOCKET` | (vacío) |

Ejemplo en PowerShell: `$env:MYSQL_PORT=3307; npm start`

## Desarrollo

```bash
npm run instalar
npm run dev:server   # terminal 1: API en http://localhost:3000
npm run dev:client   # terminal 2: React en http://localhost:5173 (recarga al guardar)
```

## Estructura

```
07_App/
├── server/                 Node + Express + mysql2
│   └── src/
│       ├── index.js        arranque y entrega de la app compilada
│       ├── config.js       puerto, MySQL y correo → usuario MySQL
│       ├── db.js           un pool de conexiones por sesión (usuario del rol)
│       ├── permisos.js     lee SHOW GRANTS para saber qué botones habilitar
│       ├── errores.js      traduce errores de MySQL (1644, 1142, 1370…)
│       └── rutas.js        API: consultas y acciones (SQL parametrizado con ?)
└── client/                 React + Vite
    └── src/
        ├── paginas/        Ingreso, Censo, Camas, Resumen, Alertas, Paciente y formularios
        └── componentes/    logo y controles comunes
```

## Errores comunes

- **"No se pudo conectar con MySQL"**: el servicio de MySQL está apagado o en otro puerto (ver `MYSQL_PORT`).
- **"Correo o contraseña incorrectos"** con una cuenta de la tabla: falta ejecutar `instalar_todo.sql`, que crea los usuarios.
- **El puerto 3000 está ocupado**: arrancar con otro, por ejemplo `PORT=3001 npm start` (en PowerShell: `$env:PORT=3001; npm start`).
