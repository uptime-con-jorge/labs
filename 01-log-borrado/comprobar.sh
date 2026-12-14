#!/usr/bin/env bash
# Lab 01 · Comprueba si liberaste el espacio.
set -uo pipefail

MNT=/mnt/lab01

if [[ $EUID -ne 0 ]]; then
  echo "Ejecútalo como root: sudo bash comprobar.sh" >&2
  exit 1
fi

if ! mountpoint -q "$MNT"; then
  echo "❌ El lab no está montado. Primero: sudo bash montar.sh"
  exit 1
fi

uso=$(df --output=pcent "$MNT" | tail -1 | tr -dc '0-9')
echo "Uso de $MNT: ${uso}%"

if (( uso >= 20 )); then
  echo "❌ Todavía no. El espacio sigue ocupado."
  echo "   Pista: el archivo ya no tiene nombre, pero alguien lo sigue teniendo abierto."
  exit 1
fi

if pgrep -f /usr/local/bin/lab01-app >/dev/null; then
  echo "🏆 Excelente: liberaste el espacio y la aplicación sigue viva."
  echo "   Así se hace en producción: sin cortar el servicio."
else
  echo "✅ Aprobado: el espacio está libre."
  echo "   Pero la aplicación ya no corre. En producción eso es un corte de servicio."
  echo "   Reto: sudo bash limpiar.sh && sudo bash montar.sh, y hazlo sin matarla."
fi
