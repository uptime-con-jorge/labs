# Lab 05 · «Tengo tres servidores y Ansible solo entra a dos»

**Nivel:** principiante · **Tiempo:** 20-30 minutos · **Pensado para:** una computadora Mac o Linux con Multipass y unos 4 GB de memoria libre

## La historia
Te piden revisar tres servidores: qué kernel tienen y cuánto llevan encendidos.
En vez de entrar uno por uno, usas Ansible. Un comando y… dos responden. **`web3` sale en rojo.**

¿Por qué falla? ¿Y cómo consigues el reporte de los tres?

## La idea que vas a aprender
Imagina que mandas a alguien a hacer el mismo encargo en tres casas. Le das:

| Pieza | Qué es | En este lab |
|---|---|---|
| **1. La lista** | A qué casas ir y con qué nombre presentarse | `servidores.ini` |
| **2. La receta** | Qué hacer en cada una | `revisar.yml` |
| **3. El comando** | «Ve» | `ansible-playbook` |

En Ansible, la lista se llama **inventario** y la receta se llama **playbook**.

No hay que instalar Ansible en los servidores: **entra por SSH**, igual que tú. Si SSH no puede entrar, Ansible tampoco.

---

## Paso 0 · Lo que necesitas
A diferencia de los otros labs, **los scripts se ejecutan en tu computadora**, no dentro de una máquina virtual, y **sin `sudo`**. Crean 4 máquinas nuevas y no tocan las que ya tengas.

1. Instala Multipass, si no lo tienes:
   - Mac: `brew install --cask multipass`
   - Linux: descárgalo de [multipass.run](https://multipass.run).
2. Comprueba que tienes unos 4 GB de memoria libre. Si tienes encendida la máquina de otro lab, apágala: `multipass stop lab`

**¿Usas Windows?** Los scripts son para Mac y Linux. Al final tienes los [pasos a mano](#si-usas-windows).

## Paso 1 · Descargar y leer
En tu computadora:
```bash
cd ~
git clone https://github.com/uptime-con-jorge/labs.git
cd labs/05-ansible-web3
```
Si ya tenías la carpeta `labs` en tu computadora, en vez de `git clone` actualízala:
```bash
cd ~/labs && git pull
cd 05-ansible-web3
```
Antes de ejecutar un script, **léelo** con `less montar.sh` (para salir, pulsa `q`). **Aviso:** en la parte `[4/4]` se ve cuál es el fallo. Si quieres descubrirlo por tu cuenta, detente ahí.

## Paso 2 · Montar los servidores
```bash
bash montar.sh
```
Tarda varios minutos, sobre todo la primera vez. Hace 4 cosas:

1. **Crea 4 máquinas virtuales:** `lab05-control`, desde donde das las órdenes, y tres servidores, `lab05-web1`, `lab05-web2` y `lab05-web3`.
2. **Instala Ansible,** solo en la de control.
3. **Prepara el acceso por SSH** con una llave, para no escribir contraseñas.
4. **Copia la lista y la receta** en la carpeta `~/ansible`.

## Paso 3 · Ver el fallo
Entra a la máquina de control:
```bash
multipass shell lab05-control
```
La línea de la terminal cambia a `ubuntu@lab05-control:~$`. Ahí dentro, mira la receta y córrela:
```bash
cd ~/ansible
cat revisar.yml
ansible-playbook -i servidores.ini revisar.yml
```
**Esta receta no cambia nada:** solo pregunta.

Al final sale un resumen, el *PLAY RECAP*:

| Palabra | Qué significa |
|---|---|
| `ok` | Pasos que salieron bien |
| `changed` | Pasos que cambiaron algo en el servidor |
| `unreachable` | No pudo **entrar** al servidor |
| `failed` | Entró, pero un paso salió mal |

`web1` y `web2` están bien. `web3` tiene `unreachable=1`.

## Paso 4 · Tu misión
1. Lee el error de `web3` completo.
2. Descubre por qué no puede entrar.
3. Arréglalo y vuelve a correr la receta hasta tener **el reporte de los tres**.

Para editar un archivo: `nano servidores.ini`. Se guarda con `Ctrl + O` y `Enter`, y se sale con `Ctrl + X`.

## Paso 5 · Comprobar tu resultado
Sal de la máquina de control y comprueba **desde tu computadora**:
```bash
exit
```
```bash
bash comprobar.sh
```
- 🏆 **Excelente:** los tres responden y encontraste el error donde estaba.
- ✅ **Aprobado:** los tres responden, pero cambiaste el servidor en vez de corregir el error.
- ❌ Todavía falta uno, o está apuntando a otra máquina.

## Paso 6 · Limpiar
```bash
bash limpiar.sh
```
Borra **para siempre** las 4 máquinas que empiezan por `lab05-`, y solo esas. Para repetir el lab, vuelve a ejecutar `bash montar.sh`.

¿Quieres seguir otro día? Apágalas sin borrarlas:
```bash
multipass stop lab05-control lab05-web1 lab05-web2 lab05-web3
```

---

## Pistas (ábrelas solo si te atascas)
<details><summary>Pista 1</summary>
<code>unreachable</code> no es un problema de la receta: Ansible ni siquiera entró. Busca en cómo entra, no en qué hace.
</details>

<details><summary>Pista 2</summary>
En el error hay algo con forma de <code>alguien@dirección</code>. ¿Quién es ese alguien?
</details>

<details><summary>Pista 3</summary>
Pon las tres líneas de <code>servidores.ini</code> una debajo de otra y compáralas. La IP siempre cambia. ¿Qué más es distinto?
</details>

La solución completa, explicada paso a paso, está en [`SOLUCION.md`](SOLUCION.md). Intenta no abrirla antes de tiempo.

## Si algo falla
- **`multipass: command not found` al usar un script:** no lo tienes instalado, o estás dentro de la máquina virtual. Sal con `exit`.
- **`La máquina lab05-… ya existe`:** quedó de un intento anterior. Usa `bash limpiar.sh` y vuelve a montar.
- **Se detuvo a la mitad:** casi siempre es falta de memoria o de internet. Limpia, cierra programas y repite.
- **Los tres salen `unreachable` después de apagar las máquinas:** puede que cambiaran de IP. Compárala con `multipass list`, o limpia y monta de nuevo.

## Si usas Windows
Los scripts no están hechos para PowerShell, pero puedes montarlo a mano. No podrás usar `comprobar.sh`: sabrás que lo lograste cuando los tres salgan sin `unreachable`.

<details><summary>Pasos a mano (incluyen el fallo, así que la sorpresa se pierde)</summary>

1. En PowerShell, crea las 4 máquinas y apunta las IP que te salgan en la lista:
   ```powershell
   multipass launch --name lab05-control 24.04
   multipass launch --name lab05-web1 24.04
   multipass launch --name lab05-web2 24.04
   multipass launch --name lab05-web3 24.04
   multipass list
   ```
2. Entra con `multipass shell lab05-control`, instala Ansible, crea la llave y cópiala:
   ```bash
   sudo apt update && sudo apt install -y ansible-core
   ssh-keygen -t ed25519
   cat ~/.ssh/id_ed25519.pub
   ```
3. En cada servidor (`multipass shell lab05-web1`, y luego `web2` y `web3`), pega la llave entre las comillas:
   ```bash
   echo 'PEGA_AQUÍ_LA_LLAVE' >> ~/.ssh/authorized_keys
   ```
4. De vuelta en `lab05-control`, crea la carpeta `~/ansible` y dentro los archivos `servidores.ini` y `revisar.yml`. La receta está en este repositorio. La lista es:
   ```ini
   [servidores]
   web1 ansible_host=IP_1 ansible_user=ubuntu
   web2 ansible_host=IP_2 ansible_user=ubuntu
   web3 ansible_host=IP_3 ansible_user=admin
   ```
5. La primera vez, SSH te preguntará si confías en cada servidor: escribe `yes`.

Al terminar, borra solo las máquinas del lab:
```powershell
multipass delete --purge lab05-control lab05-web1 lab05-web2 lab05-web3
```
</details>

---

## ¿Y ahora qué?
Ya sabes **preguntarles** a varios servidores a la vez. Lo siguiente es **cambiarlos** sin tirar todo: actualizar por grupos, reiniciar y saber qué hacer si uno no vuelve.

Estoy viendo si preparo esa segunda parte. **Si la quieres, mándame un mensaje en Instagram con «ANSIBLE 2»** y te aviso si sale.

Más fallos reales de Linux en Instagram y TikTok: **@uptimeconjorge**
