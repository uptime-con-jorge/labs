#!/usr/bin/env bash
# Lab 02 · «Hay espacio en el disco, pero no puedo crear un archivo»
# Monta el fallo en un disco virtual de 256 MB (no toca tu disco real).
# Úsalo SOLO en una máquina virtual de laboratorio.
set -euo pipefail

LAB_DIR=/var/lib/uptime-lab02
IMG="$LAB_DIR/disco.img"
MNT=/mnt/lab02
SES="$MNT/app/tmp/sesiones"
INODOS=4096
ACTIVAS=150

if [[ $EUID -ne 0 ]]; then
  echo "Ejecútalo como root: sudo bash montar.sh" >&2
  exit 1
fi

if mountpoint -q "$MNT"; then
  echo "El lab ya está montado en $MNT. Para empezar de cero: sudo bash limpiar.sh" >&2
  exit 1
fi

for cmd in mkfs.ext4 mount dd sha256sum; do
  command -v "$cmd" >/dev/null || { echo "Falta el comando: $cmd" >&2; exit 1; }
done

echo "[1/4] Creando un disco virtual de 256 MB con solo $INODOS inodos"
mkdir -p "$LAB_DIR" "$MNT"
rm -f "$IMG"
truncate -s 256M "$IMG"
mkfs.ext4 -q -F -b 4096 -m 0 -N "$INODOS" "$IMG"
mount -o loop "$IMG" "$MNT"

echo "[2/4] Copiando los datos de la «aplicación»"
mkdir -p "$SES" "$MNT/app/config" "$MNT/facturas" "$MNT/respaldos"
echo "entorno=produccion" > "$MNT/app/config/app.conf"
for i in {1..12}; do
  echo "Factura de ejemplo número $i" > "$MNT/facturas/factura-$i.txt"
done
dd if=/dev/zero of="$MNT/respaldos/base-de-datos.sql" bs=1M count=70 status=none
(cd "$MNT" && sha256sum app/config/app.conf facturas/*.txt respaldos/base-de-datos.sql) > "$LAB_DIR/datos.sha256"

echo "[3/4] La aplicación guarda sesiones y nadie las limpia..."
n=0
while (( n < INODOS )); do
  printf -v nombre 'sess_%04x%04x%04x' "$RANDOM" "$RANDOM" "$n"
  { echo "usuario=$n" > "$SES/$nombre"; } 2>/dev/null || break
  n=$((n + 1))
done

echo "[4/4] Poniendo fechas: casi todas son viejas, $ACTIVAS son de hoy"
archivos=("$SES"/sess_*)
touch -d '45 days ago' "${archivos[@]}"
touch "${archivos[@]:0:ACTIVAS}"
printf '%s\n' "${archivos[@]:0:ACTIVAS}" > "$LAB_DIR/activas.txt"
sync

if [[ $(df --output=iavail "$MNT" | tail -1 | tr -dc '0-9') -ne 0 ]]; then
  echo "Algo salió mal: todavía quedan inodos libres. Ejecuta: sudo bash limpiar.sh" >&2
  exit 1
fi

cat <<EOF

Listo. Mira lo que pasa ahora:

  sudo touch $MNT/nuevo.txt   -> No space left on device
  df -h $MNT                  -> pero sobra espacio

Tu misión: que se puedan volver a crear archivos en $MNT.
Para nota máxima: sin borrar las sesiones de hoy, porque son usuarios conectados.
Las facturas, la configuración y los respaldos no se tocan.

Cuando creas que está, comprueba con: sudo bash comprobar.sh
EOF
