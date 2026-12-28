#!/usr/bin/env bash
# Lab 03 · Deja la máquina como estaba.
set -uo pipefail

LAB_DIR=/var/lib/uptime-lab03
LOCK=/run/lab03-app.lock
APP=/usr/local/bin/lab03-app
ATASCADO=/usr/local/bin/lab03-atascado

if [[ $EUID -ne 0 ]]; then
  echo "Ejecútalo como root: sudo bash limpiar.sh" >&2
  exit 1
fi

# Aquí también seguimos el orden: pedir, esperar, revisar y, al final, forzar.
pkill -f "$APP servicio" 2>/dev/null || true
for _ in {1..8}; do
  pgrep -f "$APP servicio" >/dev/null || break
  sleep 1
done
pkill -9 -f "$APP servicio" 2>/dev/null || true
pkill -9 -f "$ATASCADO" 2>/dev/null || true

rm -rf "$LAB_DIR" "$LOCK" "$APP" "$ATASCADO"
echo "Lab 03 eliminado."
