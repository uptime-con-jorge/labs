#!/usr/bin/env bash
# Lab 02 · Deja la máquina como estaba.
set -uo pipefail

LAB_DIR=/var/lib/uptime-lab02
MNT=/mnt/lab02

if [[ $EUID -ne 0 ]]; then
  echo "Ejecútalo como root: sudo bash limpiar.sh" >&2
  exit 1
fi

if mountpoint -q "$MNT"; then
  umount "$MNT" || umount -l "$MNT"
fi

rm -rf "$LAB_DIR"
rmdir "$MNT" 2>/dev/null || true
echo "Lab 02 eliminado."
