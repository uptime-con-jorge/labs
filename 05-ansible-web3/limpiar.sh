#!/usr/bin/env bash
# Lab 05 · Borra para siempre las 4 máquinas virtuales del lab, y solo esas.
# Se ejecuta en TU COMPUTADORA, no dentro de la máquina virtual.
set -uo pipefail

if ! command -v multipass >/dev/null; then
  echo "No encuentro Multipass. ¿Estás dentro de la máquina virtual? Sal con «exit»." >&2
  exit 1
fi

fallo=0
for m in lab05-control lab05-web1 lab05-web2 lab05-web3; do
  if multipass info "$m" >/dev/null 2>&1; then
    if multipass delete --purge "$m"; then echo "Borrada: $m"; else fallo=1; fi
  fi
done

if (( fallo )); then
  echo "Alguna máquina no se pudo borrar. Revisa con: multipass list" >&2
  exit 1
fi
echo "Lab 05 eliminado."
