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

## Conexión a la base: simple o avanzada

El servidor puede conectarse a MySQL de dos formas. Se elige con **una sola variable**, `DB_MODO`, sin tocar el código:

| `DB_MODO` | Cómo se conecta | Dónde está |
|---|---|---|
| `simple` | Cada consulta abre su propia conexión con los datos sueltos (`MYSQL_HOST`, `MYSQL_PORT`, `MYSQL_DATABASE`, usuario y clave del rol), ejecuta la sentencia y la cierra (`mysql.createConnection`). | `server/src/db.js`, función `conexionSimple` |
| `avanzada` (por defecto) | Un **pool** de conexiones que quedan abiertas y se reutilizan, armado con una cadena de conexión (`DB_URI`) que también lleva las opciones del cliente. Permite transacciones sobre una misma conexión (`mysql.createPool`). | `server/src/db.js`, función `conexionAvanzada` |

En los dos modos el usuario y la clave son los del rol con que se ingresa (por ejemplo `enf_martinez`), así que los permisos los aplica MySQL. Al arrancar, el servidor imprime el modo que está usando.

Para cambiarlo, copie `.env.ejemplo` como `.env` (en la carpeta `07_App`), cambie `DB_MODO` y reinicie con `npm start`. También se puede hacer sin archivo:

```bash
DB_MODO=simple npm start           # macOS / Linux
$env:DB_MODO="simple"; npm start   # Windows PowerShell
```

| Variable | Por defecto |
|---|---|
| `DB_MODO` | `avanzada` |
| `DB_URI` | `mysql://localhost:3306/hospital?connectionLimit=4&connectTimeout=10000` |
| `MYSQL_HOST` | `localhost` |
| `MYSQL_PORT` | `3306` |
| `MYSQL_DATABASE` | `hospital` |
| `MYSQL_SOCKET` | (vacío) |
| `PORT` | `3000` |

## Mensajes de MySQL en la app

Cada sentencia que la app ejecuta queda registrada con lo que respondió MySQL, como en la salida de Workbench:

- **Aviso verde** después de cada acción, por ejemplo *"Pendiente agregado. MySQL: 1 fila(s) afectada(s) · 0,002 s"*.
- **Consola MySQL**: está oculta por defecto. Se abre con el botón **MySQL** de la esquina inferior izquierda y se cierra con la ×; la app recuerda la elección. Muestra número, hora, sentencia exacta, resultado (*filas afectadas*, *filas devueltas* o el error con su código) y tiempo. La casilla *Solo cambios y errores* oculta los SELECT.

Las sentencias `CALL` muestran "OK" y las filas que MySQL informa, que en un procedimiento son solo las de su última sentencia.

## Prueba en vivo: la app escribe en la base

Con la app y MySQL Workbench (o la terminal `mysql -u root -p hospital`) abiertos lado a lado:

1. En Workbench: `SELECT * FROM persona WHERE cedula LIKE 'NN-%';` → 1 fila (NN-0001).
2. En la app, como **Admisiones** (Pacientes → Registrar paciente → sin identificar → Registrar). El aviso y la consola muestran el `CALL sp_registrar_paciente(...)`.
3. En Workbench, repetir el SELECT: aparece **NN-0002**, el código que generó el trigger `trg_persona_nn`.
4. En la app, como **Coordinación**: Camas → 901A → Poner en mantenimiento. La consola muestra `UPDATE zona_reposo ... 1 fila(s) afectada(s)`.
5. En Workbench: `SELECT * FROM zona_reposo WHERE codigo_zona = '901A';` → `estado = mantenimiento`.
6. En la app, como **Enfermería**, pasar el mouse por Hospitalizar (gris). En Workbench: `SHOW GRANTS FOR 'enf_martinez'@'localhost';` muestra que su rol no tiene `EXECUTE` sobre `sp_hospitalizar`.

**Opcional: ver en Workbench las sentencias de la app.** Workbench solo muestra lo que se ejecuta desde él. Para ver también lo que manda la app, active el registro general de MySQL con el usuario root:

```sql
SET GLOBAL log_output = 'TABLE';
SET GLOBAL general_log = 'ON';
-- usar la app y luego:
SELECT event_time, user_host, CONVERT(argument USING utf8mb4) AS sentencia
FROM mysql.general_log
WHERE command_type = 'Query' AND user_host NOT LIKE 'root%'
ORDER BY event_time DESC LIMIT 20;
-- al terminar:
SET GLOBAL general_log = 'OFF';
```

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
│       ├── db.js           conexión simple o avanzada (DB_MODO), con el usuario del rol
│       ├── bitacora.js     registra cada sentencia: filas afectadas o devueltas y tiempo
│       ├── permisos.js     lee SHOW GRANTS para saber qué botones habilitar
│       ├── errores.js      traduce errores de MySQL (1644, 1142, 1370…)
│       └── rutas.js        API: consultas y acciones (SQL parametrizado con ?)
└── client/                 React + Vite
    └── src/
        ├── paginas/        Ingreso, Censo, Camas, Resumen, Alertas, Paciente y formularios
        └── componentes/    logo, consola MySQL y controles comunes
```

## Errores comunes

- **"No se pudo conectar con MySQL"**: el servicio de MySQL está apagado o en otro puerto (ver `MYSQL_PORT` y `DB_URI`).
- **"Correo o contraseña incorrectos"** con una cuenta de la tabla: falta ejecutar `instalar_todo.sql`, que crea los usuarios.
- **El puerto 3000 está ocupado**: arrancar con otro, por ejemplo `PORT=3001 npm start` (en PowerShell: `$env:PORT=3001; npm start`).
