#!/usr/bin/env bash
# Lab 01 · Deja la máquina como estaba.
set -uo pipefail

LAB_DIR=/var/lib/uptime-lab01
MNT=/mnt/lab01

if [[ $EUID -ne 0 ]]; then
  echo "Ejecútalo como root: sudo bash limpiar.sh" >&2
  exit 1
fi

pkill -f /usr/local/bin/lab01-app 2>/dev/null || true
sleep 1

if mountpoint -q "$MNT"; then
  umount "$MNT" || umount -l "$MNT"
fi

rm -rf "$LAB_DIR" /usr/local/bin/lab01-app
rmdir "$MNT" 2>/dev/null || true
echo "Lab 01 eliminado."
