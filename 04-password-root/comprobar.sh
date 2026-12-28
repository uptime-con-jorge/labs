#!/usr/bin/env bash
# Lab 04 · Comprueba si recuperaste la contraseña de root y si SELinux quedó bien.
set -uo pipefail

LAB_DIR=/var/lib/uptime-lab04

if [[ $EUID -ne 0 ]]; then
  echo "Ejecútalo con sudo: sudo bash comprobar.sh" >&2
  exit 1
fi

if [[ ! -d "$LAB_DIR" ]]; then
  echo "❌ El lab no está preparado. Primero: sudo bash preparar.sh"
  exit 1
fi

if [[ "$(cat /proc/sys/kernel/random/boot_id)" == "$(cat "$LAB_DIR/arranque")" ]]; then
  echo "❌ Todavía no has reiniciado. La recuperación se hace desde el menú de arranque."
  exit 1
fi

if [[ "$(getent shadow root | cut -d: -f2 | sha256sum)" == "$(cat "$LAB_DIR/clave-perdida.sha256")" ]]; then
  echo "❌ La contraseña de root sigue siendo la que nadie sabe."
  echo "   Pista: ¿hiciste chroot /sysroot antes de passwd?"
  exit 1
fi

if [[ -e /.autorelabel ]]; then
  echo "❌ Falta que el sistema termine de reetiquetar los archivos. Reinicia y espera."
  exit 1
fi

if [[ "$(getenforce 2>/dev/null)" != Enforcing ]]; then
  echo "✅ Aprobado: la contraseña cambió."
  echo "   Pero SELinux no está en modo Enforcing, así que no practicaste el paso que casi todos olvidan."
  exit 0
fi

if [[ "$(stat -c %C /etc/shadow)" != *:shadow_t:* ]]; then
  echo "❌ La contraseña cambió, pero /etc/shadow no tiene la etiqueta correcta de SELinux."
  echo "   Te faltó touch /.autorelabel. Lo arreglas con: sudo restorecon -v /etc/shadow"
  exit 1
fi

echo "🏆 Excelente: la contraseña es nueva y SELinux está en orden."
echo "   Última prueba: escribe  su -  y entra con ella."

if grep -qs GRUB2_PASSWORD /boot/grub2/user.cfg; then
  echo "🔒 Y además protegiste GRUB con contraseña."
else
  echo "   Reto extra: protege el menú de arranque con  sudo grub2-setpassword"
fi
