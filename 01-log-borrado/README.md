# Lab 01 · «Borré un log y el disco sigue lleno»

**Nivel:** principiante · **Tiempo:** 15-20 minutos · **Pensado para:** Ubuntu 22.04/24.04 y RHEL/Rocky/Alma 9 (máquina virtual)

## La historia
Son las 3 de la mañana. Salta la alerta: **la partición de la aplicación está casi llena**.
Tu compañero del turno anterior te deja una nota: *«Ya lo arreglé, borré el log que pesaba un montón»*.
Pero la alerta sigue sonando. `df` dice que el disco está lleno y `du` dice que está casi vacío.

¿Dónde está el espacio? ¿Y cómo lo recuperas **sin tirar la aplicación**?

## La idea que vas a aprender
Un archivo en Linux tiene dos partes:
- **El nombre** (`app.log`): lo que ves con `ls`.
- **Los datos** en el disco (el *inodo*).

`rm` solo borra **el nombre**. Los datos se liberan cuando se cumplen dos cosas: el archivo ya no tiene nombre **y** ningún programa lo tiene abierto.
Si una aplicación sigue escribiendo en él, los datos se quedan ahí: ocupan disco, pero ya no tienen nombre.

Por eso dos comandos no se ponen de acuerdo:
- **`df`** pregunta al sistema de archivos cuánto espacio está ocupado, y **sí cuenta** ese archivo fantasma.
- **`du`** recorre las carpetas sumando archivos **con nombre**, así que **no lo ve**.

---

## Paso 0 · Una máquina Linux de pruebas
**Nunca hagas este lab en un servidor de verdad.** Usa una máquina virtual. Lo más rápido es **Multipass**, que funciona en Mac, Windows y Linux y crea una máquina Ubuntu con un solo comando.

1. Instala Multipass:
   - Mac: `brew install --cask multipass`
   - Windows y Linux: descárgalo de [multipass.run](https://multipass.run).
2. Crea la máquina (solo la primera vez, tarda 1-2 minutos):
   ```bash
   multipass launch --name lab 24.04
   ```
3. Entra en ella:
   ```bash
   multipass shell lab
   ```
   Sabrás que ya estás dentro porque la línea de la terminal cambia a algo como `ubuntu@lab:~$`.
   **Todos los comandos de aquí en adelante van dentro de la máquina**, no en tu ordenador.
4. Instala lo que necesita el lab:
   - Ubuntu / Debian: `sudo apt update && sudo apt install -y git lsof`
   - RHEL / Rocky / Alma: `sudo dnf install -y git lsof`

## Paso 1 · Descargar y leer
```bash
git clone https://github.com/uptime-con-jorge/labs.git
cd labs/01-log-borrado
less montar.sh
```
Antes de ejecutar un script con `sudo`, **léelo**. Es el primer hábito de un sysadmin. Para salir de `less`, pulsa `q`.

## Paso 2 · Montar el fallo
```bash
sudo bash montar.sh
```
El script hace 4 cosas, y las va anunciando en pantalla:

**[1/4] Crea un disco de mentira de 256 MB.**
- `truncate -s 256M disco.img` crea un archivo de 256 MB.
- `mkfs.ext4` lo formatea como si fuera un disco.
- `mount -o loop` lo «enchufa» en `/mnt/lab01`.

`/mnt/lab01` se comporta como una partición aparte: si se llena, tu disco real no se entera.

**[2/4] Arranca una «aplicación» de mentira** (`/usr/local/bin/lab01-app`).
- `exec 3>>/mnt/lab01/app.log` abre el log **una sola vez** y lo deja abierto como *descriptor 3*. Así se comportan los servicios de verdad (nginx, Java, bases de datos…).
- Después, cada 5 segundos, escribe una línea en ese descriptor.
- `setsid` la deja corriendo en segundo plano, separada de tu terminal, como un servicio.

**[3/4] Llena el log.** `dd` le añade 200 MB de golpe, así que el disco queda casi lleno.

**[4/4] Repite el error del compañero:** hace `rm` del log. El nombre desaparece, pero la aplicación sigue con el descriptor 3 abierto, así que los 200 MB siguen ocupados.

## Paso 3 · Ver el síntoma
```bash
df -h /mnt/lab01     # cerca del 85-90 % ocupado
du -sh /mnt/lab01    # casi nada (unos KB)
ls -la /mnt/lab01    # app.log ya no existe
```
Esa contradicción es el problema. Si en tu máquina los números salen algo distintos, no pasa nada: lo importante es que `df` diga «lleno» y `du` diga «vacío».

## Paso 4 · Tu misión
1. Encuentra **qué proceso** sigue ocupando el espacio.
2. Libera el espacio de `/mnt/lab01`.
3. **Nota máxima:** hazlo **sin matar ni reiniciar** la aplicación. En producción, matarla es un corte de servicio.

Si te atascas, abre las pistas de abajo, de una en una.

## Paso 5 · Comprobar tu resultado
```bash
sudo bash comprobar.sh
```
El script mira dos cosas:
1. **¿`/mnt/lab01` está por debajo del 20 % de uso?** Si no, sale ❌ y una pista.
2. **¿La aplicación sigue viva?**
   - Sí: 🏆 **Excelente**. Así se hace en producción.
   - No (la mataste): ✅ **Aprobado**, con un reto para repetirlo sin matarla.

## Paso 6 · Limpiar
```bash
sudo bash limpiar.sh
```
Para la aplicación de mentira, desmonta el disco de mentira y borra todo lo que creó el lab.
Para repetirlo desde cero: `sudo bash limpiar.sh` y luego `sudo bash montar.sh`.

Cuando termines, sal de la máquina con `exit`. Si ya no la quieres: `multipass delete lab && multipass purge`.

---

## Pistas (ábrelas solo si te atascas)
<details><summary>Pista 1</summary>
Borrar un archivo quita su nombre, no sus datos. Los datos se liberan cuando nadie lo tiene abierto. ¿Quién podría tenerlo abierto?
</details>

<details><summary>Pista 2</summary>
<code>lsof</code> lista archivos abiertos. Con la opción <code>+L1</code> solo enseña los que ya no tienen ningún nombre en el disco. Fíjate en las columnas PID y FD.
</details>

<details><summary>Pista 3</summary>
Cada proceso tiene en <code>/proc/PID/fd/</code> un acceso directo a cada archivo que tiene abierto… aunque ya esté borrado. ¿Qué pasa si vacías el archivo a través de ese acceso?
</details>

La solución completa, explicada paso a paso, está en [`SOLUCION.md`](SOLUCION.md). Intenta no abrirla antes de tiempo.

## Si algo falla
- **`df: /mnt/lab01: No such file or directory`**: estás en tu ordenador y no dentro de la máquina virtual (`multipass shell lab`), o todavía no ejecutaste `montar.sh`.
- **`El lab ya está montado`**: ya lo habías montado. Para empezar de cero: `sudo bash limpiar.sh`.
- **`Falta el comando: …`**: instala el paquete que falta con `apt` o `dnf`.

---
Más fallos reales cada semana en Instagram y TikTok: **@uptimeconjorge**
