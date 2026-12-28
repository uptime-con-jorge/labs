#!/usr/bin/env bash
# Lab 04 · «Nadie sabe la contraseña de root»
# Le pone a root una contraseña al azar que NADIE ve, para que tengas que recuperarla.
# Úsalo SOLO en una máquina virtual tuya, con Rocky, Alma o RHEL 9 y pantalla de arranque.
set -euo pipefail

LAB_DIR=/var/lib/uptime-lab04

if [[ $EUID -ne 0 ]]; then
  echo "Ejecútalo con tu usuario y sudo: sudo bash preparar.sh" >&2
  exit 1
fi

# Red de seguridad: tu usuario conserva sudo aunque root se quede sin contraseña conocida.
if [[ -z ${SUDO_USER:-} || ${SUDO_USER:-} == root ]]; then
  echo "No entres como root. Hazlo desde tu usuario normal, con sudo." >&2
  echo "Así conservas una forma de entrar si algo sale mal." >&2
  exit 1
fi

. /etc/os-release
if [[ " ${ID:-} ${ID_LIKE:-} " != *" rhel "* || ${VERSION_ID:-} != 9* ]]; then
  echo "Este lab es para Rocky, Alma o RHEL 9. Aquí hay: ${PRETTY_NAME:-desconocido}" >&2
  exit 1
fi

if ! systemd-detect-virt --vm --quiet; then
  echo "Esto no parece una máquina virtual. No sigo." >&2
  exit 1
fi

if [[ -d "$LAB_DIR" ]]; then
  echo "El lab ya está preparado. Para empezar de cero: sudo bash limpiar.sh" >&2
  exit 1
fi

echo "Voy a cambiar la contraseña de root por una al azar que no te voy a enseñar."
echo "Antes, apaga la máquina y haz una copia (clónala). ¿Ya la tienes?"
read -r -p "Escribe SI para continuar: " respuesta
[[ "$respuesta" == SI ]] || { echo "Cancelado. No cambié nada."; exit 1; }

azar=$(head -c 24 /dev/urandom | base64)
printf 'root:%s\n' "$azar" | chpasswd
unset azar

mkdir -p "$LAB_DIR"
chmod 700 "$LAB_DIR"
getent shadow root | cut -d: -f2 | sha256sum > "$LAB_DIR/clave-perdida.sha256"
cat /proc/sys/kernel/random/boot_id > "$LAB_DIR/arranque"
sync

cat <<EOF

Listo. Ya nadie sabe la contraseña de root.

Compruébalo:   su -        (ninguna contraseña funciona)

Tu misión: recuperarla desde el menú de arranque, como si tampoco tuvieras sudo.
Empieza con:   sudo reboot

Cuando vuelvas a entrar con tu usuario: sudo bash comprobar.sh
EOF
