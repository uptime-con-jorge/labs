# Lab 02 · «Hay espacio en el disco, pero no puedo crear un archivo»

**Nivel:** principiante · **Tiempo:** 15-20 minutos · **Pensado para:** Ubuntu 22.04/24.04 y RHEL/Rocky/Alma 9 (máquina virtual)

## La historia
La aplicación dejó de guardar. Nadie puede iniciar sesión ni subir archivos, y el error dice **«No space left on device»**: no queda espacio.
Revisas el disco con `df -h`… y **más de la mitad está libre**.

¿Qué se acabó, si no fue el espacio? ¿Y cómo lo arreglas **sin sacar a los usuarios que están conectados**?

## La idea que vas a aprender
Piensa en una biblioteca. Para guardar un libro necesitas dos cosas:
- **Un hueco en el estante:** el espacio en disco.
- **Una ficha para registrarlo:** el *inodo*.

Cada archivo gasta **una ficha, pese lo que pese**. Un respaldo de 70 MB usa una ficha y un archivo de 10 bytes también.
Si llegan miles de folletos, se acaban las fichas aunque los estantes estén casi vacíos. Entonces ya no cabe ni un libro más.

Por eso hay dos comandos parecidos que miden cosas distintas:
- **`df -h`** mide el **espacio** (los estantes).
- **`df -i`** mide los **inodos** (las fichas).

En ext4, el sistema de archivos que usa este lab, el número de inodos se decide **al formatear** el disco.

---

## Paso 0 · Una máquina Linux de pruebas
**Nunca hagas este lab en un servidor de verdad.** Usa una máquina virtual.

**Si ya hiciste el Lab 01,** en tu ordenador enciende la misma máquina y entra:
```bash
multipass start lab
multipass shell lab
```

**Si es tu primer lab:**
1. Instala Multipass:
   - Mac: `brew install --cask multipass`
   - Windows y Linux: descárgalo de [multipass.run](https://multipass.run).
2. Crea la máquina y entra:
   ```bash
   multipass launch --name lab 24.04
   multipass shell lab
   ```

Sabrás que ya estás dentro porque la línea de la terminal cambia a algo como `ubuntu@lab:~$`.
**Todos los comandos de aquí en adelante van dentro de la máquina**, no en tu ordenador.

Si falta `git`: `sudo apt update && sudo apt install -y git` (en RHEL / Rocky / Alma, `sudo dnf install -y git`).

## Paso 1 · Descargar y leer
```bash
cd ~
git clone https://github.com/uptime-con-jorge/labs.git
cd labs/02-inodos-agotados
less montar.sh
```
Si ya tenías la carpeta `labs` del lab anterior, en vez de `git clone` actualízala:
```bash
cd ~/labs && git pull
cd 02-inodos-agotados
```
Antes de ejecutar un script con `sudo`, **léelo**. Para salir de `less`, pulsa `q`.

## Paso 2 · Montar el fallo
```bash
sudo bash montar.sh
```
El script hace 4 cosas, y las va anunciando en pantalla:

**[1/4] Crea un disco de mentira de 256 MB con muy pocos inodos.**
- `truncate -s 256M disco.img` crea un archivo de 256 MB.
- `mkfs.ext4 -N 4096` lo formatea con solo 4096 inodos. Un disco normal tiene muchísimos más; aquí son pocos para que se acaben en segundos.
- `mount -o loop` lo «enchufa» en `/mnt/lab02`.

`/mnt/lab02` se comporta como una partición aparte: si se llena, tu disco real no se entera.

**[2/4] Copia los datos de la «aplicación»:** su configuración, 12 facturas y un respaldo de 70 MB. Esto **no** se debe borrar.

**[3/4] Crea archivos de sesión hasta que se acaban los inodos.** Es lo que pasa cuando una web guarda un archivo por cada visita y nadie los limpia.

**[4/4] Les pone fecha.** Casi todas las sesiones son de hace 45 días. Hay 150 de hoy: son usuarios conectados en este momento.

## Paso 3 · Ver el síntoma
```bash
sudo touch /mnt/lab02/nuevo.txt    # No space left on device
df -h /mnt/lab02                   # pero más de la mitad está libre
```
El mensaje de error habla de espacio, pero espacio hay. Esa contradicción es el problema.

## Paso 4 · Tu misión
1. Averigua **qué se agotó**.
2. Encuentra **qué carpeta** lo está gastando.
3. Haz que se puedan volver a crear archivos en `/mnt/lab02`.
4. **Nota máxima:** no borres las sesiones de hoy.

No toques las facturas, los respaldos ni la configuración: son los datos del cliente.

Si te atascas, abre las pistas de abajo, de una en una.

## Paso 5 · Comprobar tu resultado
```bash
sudo bash comprobar.sh
```
El script mira cuatro cosas:
1. **¿Siguen intactos los datos?** Si falta una factura, el respaldo o la configuración, sale ❌.
2. **¿Los inodos están por debajo del 50 %?** Si no, sale ❌ y una pista.
3. **¿Se puede crear un archivo?**
4. **¿Siguen ahí las sesiones de hoy?**
   - Sí: 🏆 **Excelente**. Así se hace en producción.
   - No: ✅ **Aprobado**, con un reto para repetirlo sin sacar a nadie.

## Paso 6 · Limpiar
```bash
sudo bash limpiar.sh
```
Desmonta el disco de mentira y borra todo lo que creó el lab. Si te dice que está ocupado, sal antes de esa carpeta con `cd ~/labs/02-inodos-agotados`.
Para repetirlo desde cero: `sudo bash limpiar.sh` y luego `sudo bash montar.sh`.

Cuando termines, sal de la máquina con `exit` y apágala con `multipass stop lab`. Así la tienes lista para el siguiente lab.

---

## Pistas (ábrelas solo si te atascas)
<details><summary>Pista 1</summary>
<code>df</code> tiene una opción que no mide espacio, sino inodos. Fíjate en la columna <code>IUse%</code>.
</details>

<details><summary>Pista 2</summary>
No busques el archivo más pesado: el respaldo de 70 MB gasta un solo inodo. Busca la carpeta con más archivos. <code>du</code> sabe contar inodos con la opción <code>--inodes</code>.
</details>

<details><summary>Pista 3</summary>
<code>find</code> puede elegir archivos por antigüedad con <code>-mtime</code>. Mira primero qué encuentra y borra después.
</details>

La solución completa, explicada paso a paso, está en [`SOLUCION.md`](SOLUCION.md). Intenta no abrirla antes de tiempo.

## Si algo falla
- **`touch` sí crea el archivo**: seguramente no estás escribiendo en `/mnt/lab02`, o todavía no ejecutaste `montar.sh`.
- **`El lab ya está montado`**: ya lo habías montado. Para empezar de cero: `sudo bash limpiar.sh`.
- **`Falta el comando: mkfs.ext4`**: instala el paquete `e2fsprogs` con `apt` o `dnf`.

---
Más fallos reales cada semana en Instagram y TikTok: **@uptimeconjorge**
