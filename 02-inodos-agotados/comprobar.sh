#!/usr/bin/env bash
# Lab 02 · Comprueba si liberaste inodos sin perder datos.
set -uo pipefail

LAB_DIR=/var/lib/uptime-lab02
MNT=/mnt/lab02

if [[ $EUID -ne 0 ]]; then
  echo "Ejecútalo como root: sudo bash comprobar.sh" >&2
  exit 1
fi

if ! mountpoint -q "$MNT"; then
  echo "❌ El lab no está montado. Primero: sudo bash montar.sh"
  exit 1
fi

inodos=$(df --output=ipcent "$MNT" | tail -1 | tr -dc '0-9')
espacio=$(df --output=pcent "$MNT" | tail -1 | tr -dc '0-9')
echo "Inodos usados: ${inodos}%  ·  Espacio usado: ${espacio}%"

if ! (cd "$MNT" && sha256sum --status -c "$LAB_DIR/datos.sha256" 2>/dev/null); then
  echo "❌ Falta o cambió algún dato: revisa facturas, respaldos y app/config."
  echo "   En producción necesitarías una copia de seguridad."
  echo "   Repítelo: sudo bash limpiar.sh && sudo bash montar.sh"
  exit 1
fi

if (( inodos >= 50 )); then
  echo "❌ Todavía no. Casi no quedan inodos libres."
  echo "   Pista: no busques el archivo más grande, busca la carpeta con MÁS archivos."
  exit 1
fi

if ! prueba=$(mktemp "$MNT/.prueba.XXXXXX" 2>/dev/null); then
  echo "❌ Hay inodos libres, pero no puedo crear un archivo en $MNT."
  exit 1
fi
rm -f "$prueba"

perdidas=0
while IFS= read -r archivo; do
  [[ -e "$archivo" ]] || perdidas=$((perdidas + 1))
done < "$LAB_DIR/activas.txt"

if (( perdidas == 0 )); then
  echo "🏆 Excelente: ya se pueden crear archivos y nadie perdió su sesión."
  echo "   Así se hace en producción: borrar solo lo viejo."
else
  echo "✅ Aprobado: ya se pueden crear archivos."
  echo "   Pero borraste $perdidas sesiones de hoy: esos usuarios tendrían que volver a entrar."
  echo "   Reto: sudo bash limpiar.sh && sudo bash montar.sh, y borra solo las viejas."
fi
