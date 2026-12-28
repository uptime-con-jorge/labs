#!/usr/bin/env bash
# Lab 03 · Comprueba si la aplicación volvió y si usaste kill en el orden correcto.
set -uo pipefail

LAB_DIR=/var/lib/uptime-lab03
LOCK=/run/lab03-app.lock
APP=/usr/local/bin/lab03-app
ATASCADO=/usr/local/bin/lab03-atascado

if [[ $EUID -ne 0 ]]; then
  echo "Ejecútalo como root: sudo bash comprobar.sh" >&2
  exit 1
fi

if [[ ! -d "$LAB_DIR" ]]; then
  echo "❌ El lab no está montado. Primero: sudo bash montar.sh"
  exit 1
fi

mapfile -t copias < <(pgrep -f "$APP servicio")

if (( ${#copias[@]} == 0 )); then
  echo "❌ La aplicación no está en marcha."
  echo "   Pista: lee el error al arrancarla. ¿Sigue vivo el proceso que dejó ese bloqueo?"
  exit 1
fi

if (( ${#copias[@]} > 1 )); then
  echo "❌ Hay ${#copias[@]} copias de la aplicación a la vez (PID ${copias[*]})."
  echo "   Quitaste el bloqueo mientras otra copia seguía viva. Justo eso intenta evitar."
  echo "   Empieza de cero: sudo bash limpiar.sh && sudo bash montar.sh"
  exit 1
fi

dueno=$(cat "$LOCK" 2>/dev/null)
if [[ "$dueno" != "${copias[0]}" ]]; then
  echo "❌ La aplicación corre, pero su bloqueo no está bien."
  echo "   Si la acabas de cerrar, espera 5 segundos, arráncala y repite."
  exit 1
fi

echo "La aplicación está en marcha (PID $dueno)."

if pgrep -f "$ATASCADO" >/dev/null; then
  echo "❌ Falta el proceso atascado: lab03-atascado sigue vivo."
  echo "   Pista: pídeselo primero por las buenas, espera y revisa."
  exit 1
fi

# ¿Lo último que pasó fue un cierre limpio y después un arranque?
penultimo=$(grep -E 'INICIO|CIERRE LIMPIO' "$LAB_DIR/app.log" | tail -2 | head -1)
limpio=no; [[ "$penultimo" == *"CIERRE LIMPIO"* ]] && limpio=si
pidio=no; grep -q SIGTERM "$LAB_DIR/atascado.log" 2>/dev/null && pidio=si

if [[ $limpio == si && $pidio == si ]]; then
  echo "🏆 Excelente: la reiniciaste sin perder pedidos y usaste kill -9 solo como último recurso."
  exit 0
fi

echo "✅ Aprobado: todo está funcionando."
if [[ $limpio == no ]]; then
  echo "   Te falta reiniciarla bien: ciérrala con kill normal, espera, arráncala y comprueba otra vez."
fi
if [[ $pidio == no ]]; then
  echo "   Al proceso atascado le diste kill -9 directo, sin pedírselo antes."
  echo "   Reto: sudo bash limpiar.sh && sudo bash montar.sh, y prueba primero con kill."
fi
