#!/usr/bin/env bash
# Lab 04 · Borra los archivos del lab. No cambia ninguna contraseña.
set -uo pipefail

LAB_DIR=/var/lib/uptime-lab04

if [[ $EUID -ne 0 ]]; then
  echo "Ejecútalo con sudo: sudo bash limpiar.sh" >&2
  exit 1
fi

rm -rf "$LAB_DIR"
echo "Lab 04 eliminado."
echo "La contraseña de root se queda como está. Si quieres otra: sudo passwd root"
if grep -qs GRUB2_PASSWORD /boot/grub2/user.cfg; then
  echo "GRUB sigue con contraseña. Para quitarla: sudo rm /boot/grub2/user.cfg"
fi
