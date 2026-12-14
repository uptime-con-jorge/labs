# Lab 01 · «Borré un log y el disco sigue lleno»

**Nivel:** principiante · **Tiempo:** 15 minutos · **Pensado para:** RHEL/Rocky/Alma 9 y Ubuntu 22.04/24.04 (máquina virtual)

## La historia
Son las 3 de la mañana. Salta la alerta: **la partición de la aplicación está casi llena**.
Tu compañero del turno anterior te deja una nota: *«Ya lo arreglé, borré el log que pesaba un montón»*.
Pero la alerta sigue sonando. `df` dice que el disco está lleno y `du` dice que está casi vacío.

¿Dónde está el espacio? ¿Y cómo lo recuperas **sin tirar la aplicación**?

## Antes de empezar
- **Usa una máquina virtual de laboratorio**, nunca un servidor de verdad. El lab crea un disco virtual de 256 MB y no toca el tuyo, pero aun así.
- Necesitas `sudo`.
- Instala `lsof` si no lo tienes:
  - RHEL / Rocky / Alma: `sudo dnf install -y lsof`
  - Ubuntu / Debian: `sudo apt install -y lsof`

## Descarga
Antes de ejecutar un script con `sudo`, **léelo**. Es el primer hábito de un sysadmin.

```bash
git clone https://github.com/uptime-con-jorge/labs.git
cd labs/01-log-borrado
less montar.sh
sudo bash montar.sh
```

## La misión
1. Comprueba el síntoma: `df -h /mnt/lab01` y `du -sh /mnt/lab01`.
2. Encuentra **quién** sigue ocupando el espacio.
3. Libera el espacio.
4. **Nota máxima:** hazlo sin matar ni reiniciar la aplicación.

Comprueba tu resultado:
```bash
sudo bash comprobar.sh
```

Para empezar de cero o borrarlo todo:
```bash
sudo bash limpiar.sh
```

## Pistas (ábrelas solo si te atascas)
<details><summary>Pista 1</summary>
En Linux, borrar un archivo quita su nombre, no sus datos. Los datos se liberan cuando nadie lo tiene abierto.
</details>

<details><summary>Pista 2</summary>
Hay un comando que lista archivos abiertos que ya no tienen ningún nombre en el disco. Busca la opción <code>+L1</code>.
</details>

<details><summary>Pista 3</summary>
Cada proceso tiene en <code>/proc/PID/fd/</code> un enlace a cada archivo que tiene abierto… aunque ya esté borrado.
</details>

La solución completa está en `SOLUCION.md`. Intenta no abrirla antes de tiempo.

---
Más fallos reales cada semana en Instagram, TikTok y YouTube: **@uptimeconjorge**
