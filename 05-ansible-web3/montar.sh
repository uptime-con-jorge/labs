#!/usr/bin/env bash
# Lab 05 · «Tengo tres servidores y Ansible solo entra a dos»
# Se ejecuta en TU COMPUTADORA (Mac o Linux), sin sudo. Crea 4 máquinas
# virtuales de Multipass que empiezan por «lab05-» y no toca ninguna otra.
set -euo pipefail

AQUI="$(cd "$(dirname "$0")" && pwd)"
CONTROL=lab05-control
WEBS="lab05-web1 lab05-web2 lab05-web3"

if ! command -v multipass >/dev/null; then
  echo "No encuentro Multipass. Instálalo primero: https://multipass.run" >&2
  exit 1
fi

for m in $CONTROL $WEBS; do
  if multipass info "$m" >/dev/null 2>&1; then
    echo "La máquina $m ya existe. Para empezar de cero: bash limpiar.sh" >&2
    exit 1
  fi
done

trap 'echo; echo "Algo falló a la mitad. Limpia y vuelve a intentarlo: bash limpiar.sh" >&2' ERR

ip_de() { multipass info "$1" | awk '/^IPv4/ {print $2}'; }

echo "[1/4] Creando 4 máquinas virtuales. Tarda unos minutos, sobre todo la primera vez..."
for m in $CONTROL $WEBS; do
  multipass launch --name "$m" --cpus 1 --memory 1G --disk 5G 24.04 </dev/null
done

echo "[2/4] Instalando Ansible en $CONTROL..."
multipass exec "$CONTROL" -- bash -c '
  set -e
  export DEBIAN_FRONTEND=noninteractive
  sudo -E apt-get update -qq
  sudo -E apt-get install -y -qq -o DPkg::Lock::Timeout=300 ansible-core >/dev/null
  mkdir -p ~/ansible ~/.ssh
  [ -f ~/.ssh/id_ed25519 ] || ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/id_ed25519
' </dev/null

echo "[3/4] Dándole acceso por SSH a los tres servidores..."
llave=$(multipass exec "$CONTROL" -- bash -c 'cat ~/.ssh/id_ed25519.pub' </dev/null)
for m in $WEBS; do
  printf '%s\n' "$llave" | multipass exec "$m" -- bash -c 'cat >> ~/.ssh/authorized_keys'
done

ip1=$(ip_de lab05-web1); ip2=$(ip_de lab05-web2); ip3=$(ip_de lab05-web3)
# Guarda la identidad de cada servidor para que SSH no pregunte «yes/no».
multipass exec "$CONTROL" -- bash -c "ssh-keyscan -T 10 $ip1 $ip2 $ip3 2>/dev/null >> ~/.ssh/known_hosts" </dev/null

echo "[4/4] Copiando la lista y la receta..."
# Ojo: en esta lista está el fallo del lab. Si quieres descubrirlo por tu
# cuenta, no la leas todavía.
multipass exec "$CONTROL" -- bash -c 'cat > ~/ansible/servidores.ini' <<EOF
[servidores]
web1 ansible_host=$ip1 ansible_user=ubuntu
web2 ansible_host=$ip2 ansible_user=ubuntu
web3 ansible_host=$ip3 ansible_user=admin
EOF
multipass exec "$CONTROL" -- bash -c 'cat > ~/ansible/revisar.yml' < "$AQUI/revisar.yml"
multipass exec "$CONTROL" -- bash -c 'cat > ~/ansible/ansible.cfg' <<'EOF'
[defaults]
# No avisar cada vez de qué Python encontró en el servidor.
interpreter_python = auto_silent
EOF

trap - ERR
cat <<EOF

Listo. Tienes tres servidores, pero Ansible solo puede entrar a dos.

Entra a la máquina de control:
  multipass shell $CONTROL

Y ahí dentro, corre la receta:
  cd ~/ansible
  ansible-playbook -i servidores.ini revisar.yml

Tu misión: descubre por qué falla web3 y consigue el reporte de los tres.
Cuando creas que está, sal con «exit» y comprueba con: bash comprobar.sh
EOF
