#!/usr/bin/env bash
# Lab 05 · Comprueba si Ansible ya entra a los tres servidores.
# Se ejecuta en TU COMPUTADORA, no dentro de la máquina virtual.
set -uo pipefail

CONTROL=lab05-control

if ! multipass info "$CONTROL" >/dev/null 2>&1; then
  echo "❌ El lab no está montado (o estás dentro de la máquina: sal con «exit»)."
  echo "   Para montarlo: bash montar.sh"
  exit 1
fi

# Le pide algo a un servidor a través de Ansible y devuelve solo la respuesta.
preguntar() { # servidor, comando
  multipass exec "$CONTROL" -- bash -c "
    export LC_ALL=C.UTF-8 ANSIBLE_NOCOLOR=1
    cd ~/ansible && ansible $1 -i servidores.ini -o -m ansible.builtin.command -a '$2'
  " </dev/null 2>/dev/null | sed -n 's/.*(stdout) //p' | tr -d '\r'
}

echo "Entrando a los tres servidores con tu lista..."
mal=0
for n in 1 2 3; do
  nombre=$(preguntar "web$n" hostname)
  if [[ "$nombre" == "lab05-web$n" ]]; then
    echo "  web$n responde"
  elif [[ -z "$nombre" ]]; then
    echo "  web$n NO responde (o no está en la lista)"; mal=1
  else
    echo "  web$n apunta a otra máquina: $nombre"; mal=1
  fi
done

if (( mal )); then
  echo "❌ Todavía falta. Los tres tienen que estar en la lista y responder."
  echo "   Pista: en el error de Ansible, mira qué hay justo antes de la arroba (@)."
  exit 1
fi

if ! multipass exec "$CONTROL" -- bash -c '
  export LC_ALL=C.UTF-8
  cd ~/ansible && ansible-playbook -i servidores.ini revisar.yml' </dev/null; then
  echo "❌ Ansible entra a los tres, pero la receta falló. Lee el error de arriba."
  exit 1
fi

if [[ "$(preguntar web3 whoami)" == ubuntu ]]; then
  echo "🏆 Excelente: corregiste la lista y tienes el reporte de los tres."
else
  echo "✅ Aprobado: los tres responden, aunque web3 entra con un usuario distinto."
  echo "   Funciona, pero el error estaba en la lista. Reto: arréglalo sin tocar el servidor."
fi
