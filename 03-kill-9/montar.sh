#!/usr/bin/env bash
# Lab 03 · «Hice kill -9 y ahora la aplicación no arranca»
# Instala dos programas de mentira y deja uno roto y otro atascado.
# Úsalo SOLO en una máquina virtual de laboratorio.
set -euo pipefail

LAB_DIR=/var/lib/uptime-lab03
LOCK=/run/lab03-app.lock
APP=/usr/local/bin/lab03-app
ATASCADO=/usr/local/bin/lab03-atascado

if [[ $EUID -ne 0 ]]; then
  echo "Ejecútalo como root: sudo bash montar.sh" >&2
  exit 1
fi

if [[ -d "$LAB_DIR" ]]; then
  echo "El lab ya está montado. Para empezar de cero: sudo bash limpiar.sh" >&2
  exit 1
fi

for cmd in setsid pgrep; do
  command -v "$cmd" >/dev/null || { echo "Falta el comando: $cmd" >&2; exit 1; }
done

echo "[1/4] Instalando la «aplicación» en $APP"
mkdir -p "$LAB_DIR"
echo 100 > "$LAB_DIR/pedidos.guardados"

cat > "$APP" <<'EOF'
#!/bin/bash
# Aplicación de mentira: atiende un pedido por segundo y solo los guarda al cerrar bien.
LOCK=/run/lab03-app.lock
DATOS=/var/lib/uptime-lab03/pedidos.guardados
LOG=/var/lib/uptime-lab03/app.log

anota() { printf '%(%F %T)T  %s\n' -1 "$1" >> "$LOG"; }

if [[ ${1:-} == iniciar ]]; then
  if [[ -e "$LOCK" ]]; then
    read -r pid < "$LOCK"
    echo "ERROR: $LOCK ya existe (PID $pid)." >&2
    echo "Otra copia parece estar en uso. No arranco." >&2
    anota "ERROR no arranco: $LOCK ya existe (PID $pid)"
    exit 1
  fi
  setsid "$0" servicio </dev/null >/dev/null 2>&1 &
  sleep 1
  if [[ ! -e "$LOCK" ]]; then
    echo "ERROR: la aplicación no arrancó. Mira $LOG" >&2
    exit 1
  fi
  read -r pid < "$LOCK"
  read -r n < "$DATOS"
  echo "Aplicación en marcha (PID $pid). Pedidos recuperados: $n"
  exit 0
fi

if [[ ${1:-} != servicio ]]; then
  echo "Uso: sudo $0 iniciar" >&2
  exit 1
fi

# --- a partir de aquí, el servicio ---
set -o noclobber
{ echo $$ > "$LOCK"; } 2>/dev/null || exit 1     # cuelga el letrero de «ocupado»
set +o noclobber
read -r pedidos < "$DATOS"

cerrar() {
  anota "SIGTERM recibida (PID $$): cerrando con calma"
  sleep 3                                        # guardar lleva su tiempo
  echo "$pedidos" > "$DATOS"
  rm -f "$LOCK"                                  # quita el letrero
  anota "CIERRE LIMPIO (PID $$): $pedidos pedidos guardados"
  exit 0
}
trap cerrar TERM

anota "INICIO (PID $$): $pedidos pedidos recuperados"
while true; do
  sleep 1
  pedidos=$((pedidos + 1))                       # solo en memoria
done
EOF

cat > "$ATASCADO" <<'EOF'
#!/bin/bash
# Proceso de mentira que se quedó atascado: recibe la petición de cerrar y no hace caso.
LOG=/var/lib/uptime-lab03/atascado.log
trap 'printf "%(%F %T)T  SIGTERM recibida, pero sigo atascado\n" -1 >> "$LOG"' TERM
while true; do sleep 1; done
EOF
chmod 755 "$APP" "$ATASCADO"

echo "[2/4] Arrancando la aplicación y atendiendo pedidos (unos segundos)..."
"$APP" iniciar
sleep 5

echo "[3/4] Tu compañero quiere reiniciarla y usa kill -9..."
read -r viejo < "$LOCK"
kill -9 "$viejo"
sleep 1

echo "[4/4] Ahora intenta arrancarla otra vez:"
echo
"$APP" iniciar || true
setsid "$ATASCADO" </dev/null >/dev/null 2>&1 &
sleep 1

cat <<EOF

Listo. La aplicación no arranca, y además hay un proceso atascado: lab03-atascado.

Tu misión:
  1. Averigua por qué no arranca y vuelve a ponerla en marcha.
       sudo $APP iniciar
  2. Reiníciala BIEN: ciérrala sin perder pedidos y arráncala otra vez.
  3. Termina el proceso lab03-atascado, siguiendo el orden correcto.

Cuando creas que está, comprueba con: sudo bash comprobar.sh
EOF
