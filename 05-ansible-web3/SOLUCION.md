# Lab 05 · Solución

La IP `192.0.2.13` es un ejemplo: usa la que te salga a ti.

## Qué pasó
En la lista, `web3` tiene un usuario distinto al de los otros dos: `admin`. Ese usuario **no existe** en el servidor, así que SSH lo rechaza y Ansible no puede entrar.

El servidor está bien. La receta está bien. **El error está en la lista.**

## 1. Leer el error
```bash
cd ~/ansible
ansible-playbook -i servidores.ini revisar.yml
```
El error de `web3` se parece a este:
```
fatal: [web3]: UNREACHABLE! => {"changed": false, "msg": "Failed to connect to the host via ssh: admin@192.0.2.13: Permission denied (publickey).", "unreachable": true}
```
Léelo por partes:
- **`UNREACHABLE`**: no pudo entrar. No es un fallo de la receta.
- **`via ssh`**: el problema está en la conexión.
- **`admin@192.0.2.13`**: intentó entrar con el usuario `admin`.
- **`Permission denied (publickey)`**: el servidor **contestó**, pero no aceptó a ese usuario con esa llave.

Ese último detalle descarta mucho: si el servidor estuviera apagado o la IP fuera otra, normalmente verías `Connection timed out` o `No route to host`.

## 2. Probar sin Ansible
Ansible usa SSH, así que prueba lo mismo a mano:
```bash
ssh admin@192.0.2.13
```
Falla igual. Entonces el problema **no es de Ansible**. Ahora con el usuario de los otros dos:
```bash
ssh ubuntu@192.0.2.13
```
Entra. Sal con `exit`.

## 3. Comparar la lista
```bash
cat servidores.ini
```
```ini
[servidores]
web1 ansible_host=192.0.2.11 ansible_user=ubuntu
web2 ansible_host=192.0.2.12 ansible_user=ubuntu
web3 ansible_host=192.0.2.13 ansible_user=admin
```
Ahí está: `admin` en lugar de `ubuntu`.

## 4. Arreglarlo
Edítalo con `nano servidores.ini`, o en una línea:
```bash
sed -i 's/ansible_user=admin/ansible_user=ubuntu/' servidores.ini
```
Antes de correr la receta, haz una prueba rápida:
```bash
ansible servidores -i servidores.ini -m ping
```
Los tres deben contestar `pong`. Este `ping` no es el de red: comprueba que Ansible puede entrar y usar Python en el servidor.

Ahora sí:
```bash
ansible-playbook -i servidores.ini revisar.yml
```
Los tres salen con `unreachable=0`, y cada uno con su línea en el reporte:
```
"msg": "lab05-web3 | kernel 6.8.0-… | up 12 minutes"
```

Sal con `exit` y comprueba desde tu computadora:
```bash
bash comprobar.sh
```

## ¿Por qué no crear el usuario `admin` en web3?
También funcionaría, pero estarías cambiando un servidor sano para que encaje con un error de la lista. Tendrías una cuenta de más que alguien debe cuidar, y un servidor distinto a los otros. **Arregla el error donde está.**

## La receta, línea por línea
```yaml
- name: Revisar los servidores
  hosts: servidores          # el grupo [servidores] de la lista
  tasks:
    - name: Preguntar cuánto llevan encendidos
      ansible.builtin.command: uptime -p
      register: encendido    # guarda la respuesta
      changed_when: false    # solo pregunta: no lo cuentes como un cambio

    - name: Reporte
      ansible.builtin.debug:
        msg: "{{ ansible_facts['hostname'] }} | kernel {{ ansible_facts['kernel'] }} | {{ encendido.stdout }}"
```
`ansible_facts` son datos que Ansible junta de cada servidor al empezar, en el paso *Gathering Facts*.

## En servidores de verdad
- **Un `unreachable` no detiene a los demás.** Por defecto, la receta sigue en los que sí responden. Revisa siempre el resumen final.
- **No escribas contraseñas en la lista.** Usa llaves SSH y, para otros secretos, Ansible Vault.
- **Si el usuario se repite, ponlo una sola vez** para todo el grupo. Así es más difícil equivocarse en una línea:
  ```ini
  [servidores]
  web1 ansible_host=192.0.2.11
  web2 ansible_host=192.0.2.12
  web3 ansible_host=192.0.2.13

  [servidores:vars]
  ansible_user=ubuntu
  ```

## Para la entrevista
> «Ansible te marca un servidor como *unreachable*. ¿Qué haces?»

Respuesta corta: *unreachable* significa que no pudo conectarse, no que fallara una tarea. Leo el mensaje para saber si es la red o el acceso, y pruebo la misma conexión con `ssh`. Si dice *Permission denied*, reviso usuario y llave; si dice *timed out*, reviso IP, firewall y si está encendido. Lo confirmo con el módulo `ping` antes de repetir la receta.
