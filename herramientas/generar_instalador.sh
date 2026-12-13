#!/usr/bin/env bash
# Genera instalar_todo.sql uniendo los scripts en el orden correcto.
# Uso (desde la raíz del repo, en Git Bash o Linux/Mac):
#   bash herramientas/generar_instalador.sh
set -euo pipefail
cd "$(dirname "$0")/.."

ARCHIVOS=(
  02_Definicion_BD/01_crear_tablas.sql
  02_Definicion_BD/02_alter_cambios.sql
  05_PL/01_constraints.sql
  05_PL/02_funciones.sql
  05_PL/03_triggers.sql
  05_PL/04_procedimientos.sql
  05_PL/05_vistas.sql
  03_SQL_Basico/01_datos.sql
  06_Admon/roles_usuarios_permisos.sql
)

{
  echo "-- ====================================================================="
  echo "-- instalar_todo.sql  ·  ARCHIVO GENERADO, no editar a mano."
  echo "-- Se genera con: bash herramientas/generar_instalador.sh"
  echo "--"
  echo "-- Instala la base completa desde cero (BORRA el esquema hospital si existe)."
  echo "-- Orden: estructura -> PL (reglas) -> datos -> usuarios y roles."
  echo "-- Los datos van después de PL para que pasen por los constraints y triggers."
  echo "-- ====================================================================="
  for f in "${ARCHIVOS[@]}"; do
    echo
    echo "-- #####################################################################"
    echo "-- ### $f"
    echo "-- #####################################################################"
    echo
    cat "$f"
    echo
  done
} > instalar_todo.sql

echo "instalar_todo.sql generado con ${#ARCHIVOS[@]} archivos."
