# Despliegue en línea

| Pieza | Dónde |
|---|---|
| Base MySQL 8 | Aiven (prueba gratis de 30 días) |
| Servidor Node + app React | Render, un solo Web Service (`render.yaml`) |

## 1. Cargar la base en Aiven

`instalar_nube.sql` es igual a `instalar_todo.sql`, pero crea los usuarios con
host `'%'` para que el servidor de Render pueda conectarse.

Con MySQL Workbench:

1. Nueva conexión: Hostname y Port de Aiven, Username `avnadmin`.
2. Pestaña **SSL**: Use SSL = `Require`, SSL CA File = el `ca.pem` descargado de Aiven.
3. Abrir `08_Despliegue/instalar_nube.sql` y ejecutarlo completo (rayo).

Con la consola `mysql`:

```
mysql -h HOST -P PUERTO -u avnadmin -p --ssl-mode=VERIFY_CA --ssl-ca=ca.pem < 08_Despliegue/instalar_nube.sql
```

## 2. Servidor en Render

New > Blueprint, elegir este repositorio y completar:

- `DB_URI` = `mysql://HOST:PUERTO/hospital?connectionLimit=4&connectTimeout=10000`
- `DB_SSL_CA` = el texto completo del certificado CA de Aiven

El servidor agrega usuario y clave según el rol con el que se ingresa, igual que en local.
El plan gratis de Render se duerme: abrir la página un minuto antes de presentar.
