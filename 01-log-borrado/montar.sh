#!/usr/bin/env bash
# Lab 01 · «Borré un log de 20 GB y el disco sigue lleno»
# Monta el fallo en un disco virtual de 256 MB (no toca tu disco real).
# Úsalo SOLO en una máquina virtual de laboratorio.
set -euo pipefail

LAB_DIR=/var/lib/uptime-lab01
IMG="$LAB_DIR/disco.img"
MNT=/mnt/lab01
APP=/usr/local/bin/lab01-app
PIDFILE="$LAB_DIR/app.pid"

if [[ $EUID -ne 0 ]]; then
  echo "Ejecútalo como root: sudo bash montar.sh" >&2
  exit 1
fi

if mountpoint -q "$MNT"; then
  echo "El lab ya está montado en $MNT. Para empezar de cero: sudo bash limpiar.sh" >&2
  exit 1
fi

for cmd in mkfs.ext4 mount dd setsid pgrep; do
  command -v "$cmd" >/dev/null || { echo "Falta el comando: $cmd" >&2; exit 1; }
done

echo "[1/4] Creando un disco virtual de 256 MB en $IMG"
mkdir -p "$LAB_DIR" "$MNT"
truncate -s 256M "$IMG"
mkfs.ext4 -q -F "$IMG"
mount -o loop "$IMG" "$MNT"

echo "[2/4] Arrancando la «aplicación» que escribe en $MNT/app.log"
cat > "$APP" <<'EOF'
#!/usr/bin/env bash
# Aplicación de mentira: abre su log una sola vez y escribe cada 5 segundos.
exec 3>>/mnt/lab01/app.log
while true; do
  echo "$(date '+%F %T') INFO petición atendida" >&3
  sleep 5
done
EOF
chmod 755 "$APP"
setsid "$APP" </dev/null >/dev/null 2>&1 &
sleep 1
pgrep -f "$APP" > "$PIDFILE" || { echo "La aplicación no arrancó" >&2; exit 1; }

echo "[3/4] Llenando el log (200 MB)"
dd if=/dev/zero bs=1M count=200 status=none >> "$MNT/app.log"
sync

echo "[4/4] El compañero del turno anterior «arregló» el disco borrando el log..."
rm -f "$MNT/app.log"
sync

cat <<EOF

Listo. Mira lo que ves ahora:

  df -h $MNT     -> el disco sigue casi lleno
  du -sh $MNT    -> pero no hay casi nada

Tu misión: liberar el espacio de $MNT.
Para nota máxima: sin matar ni reiniciar la aplicación.

Cuando creas que está, comprueba con: sudo bash comprobar.sh
EOF
