# Lab 03 · «Hice kill -9 y ahora la aplicación no arranca»

**Nivel:** principiante · **Tiempo:** 15-20 minutos · **Pensado para:** Ubuntu 22.04/24.04 y RHEL/Rocky/Alma 9 (máquina virtual)

## La historia
Tu compañero quería reiniciar la aplicación de pedidos. Tardaba en cerrar, así que hizo `kill -9`.
El proceso murió al instante… pero ahora **la aplicación no arranca**: dice que ya hay otra copia en uso. Y se perdieron los últimos pedidos.

Además, en el mismo servidor hay otro proceso atascado que alguien tiene que terminar.

¿Por qué no arranca? ¿Y cómo se hace bien?

## La idea que vas a aprender
Imagina a una empleada en su oficina, con un letrero de «ocupado» en la puerta:
- **`kill`** le pide que termine. Ella guarda, apaga la luz, **quita el letrero** y sale.
- **`kill -9`** le corta la luz y la saca de inmediato. No guarda nada y **el letrero se queda puesto**.

En Linux, `kill` no «mata»: **envía una señal** a un proceso.

| Comando | Señal | Qué pasa |
|---|---|---|
| `kill PID` | SIGTERM (15) | El programa la recibe y puede guardar y cerrar |
| `kill -9 PID` | SIGKILL (9) | El kernel lo elimina. El programa ni se entera |

El letrero es un **archivo de bloqueo** (*lock*). Muchos programas lo crean al arrancar, con su PID dentro, para que no corran dos copias a la vez.

---

## Paso 0 · Una máquina Linux de pruebas
**Nunca hagas este lab en un servidor de verdad.** Usa una máquina virtual.

**Si ya hiciste otro lab,** en tu ordenador enciende la misma máquina y entra:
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
cd labs/03-kill-9
less montar.sh
```
Si ya tenías la carpeta `labs` de otro lab, en vez de `git clone` actualízala:
```bash
cd ~/labs && git pull
cd 03-kill-9
```
Antes de ejecutar un script con `sudo`, **léelo**. Para salir de `less`, pulsa `q`.

## Paso 2 · Montar el fallo
```bash
sudo bash montar.sh
```
El script hace 4 cosas, y las va anunciando en pantalla:

**[1/4] Instala una «aplicación» de mentira** (`/usr/local/bin/lab03-app`).
- Al arrancar crea su bloqueo en `/run/lab03-app.lock`, con su PID dentro.
- Atiende un pedido por segundo y los lleva **en memoria**. Solo los guarda en disco al cerrar bien.
- Si el bloqueo ya existe, se niega a arrancar.

**[2/4] La arranca** y la deja atender pedidos unos segundos.

**[3/4] Repite el error del compañero:** `kill -9`. El proceso desaparece, pero nadie guardó los pedidos ni quitó el bloqueo.

**[4/4] Intenta arrancarla otra vez,** y falla. También deja corriendo `lab03-atascado`, un proceso que no hace caso cuando le piden cerrar.

## Paso 3 · Ver el síntoma
```bash
sudo /usr/local/bin/lab03-app iniciar      # ERROR: ya existe el bloqueo
pgrep -af lab03                            # solo aparece lab03-atascado
sudo cat /var/lib/uptime-lab03/app.log     # la historia de lo que pasó
```
La aplicación dice que otra copia está en uso, pero **esa copia ya no existe**. Esa contradicción es el problema.

## Paso 4 · Tu misión
1. Averigua **quién** dejó el bloqueo y si ese proceso **sigue vivo**.
2. Pon la aplicación en marcha: `sudo /usr/local/bin/lab03-app iniciar`
3. **Reiníciala bien:** ciérrala sin perder pedidos y arráncala otra vez.
4. **Termina `lab03-atascado`** siguiendo el orden correcto.

Si te atascas tú también, abre las pistas de abajo, de una en una.

## Paso 5 · Comprobar tu resultado
```bash
sudo bash comprobar.sh
```
El script mira cuatro cosas:
1. **¿Está en marcha la aplicación, y una sola copia?** Si no, sale ❌.
2. **¿Terminaste `lab03-atascado`?** Si no, sale ❌.
3. **¿El último reinicio fue limpio?**
4. **¿Probaste `kill` antes de `kill -9`?**

Si cumples las cuatro: 🏆 **Excelente**. Si solo funcionan las dos primeras: ✅ **Aprobado**, y te dice qué te faltó.

## Paso 6 · Limpiar
```bash
sudo bash limpiar.sh
```
Cierra los dos programas de mentira y borra todo lo que creó el lab.
Para repetirlo desde cero: `sudo bash limpiar.sh` y luego `sudo bash montar.sh`.

Cuando termines, sal de la máquina con `exit` y apágala con `multipass stop lab`.

---

## Pistas (ábrelas solo si te atascas)
<details><summary>Pista 1</summary>
Lee el error completo: te dice qué archivo le molesta y qué PID lo creó. ¿Existe ese proceso? <code>ps -p PID</code> te lo dice.
</details>

<details><summary>Pista 2</summary>
Si el proceso que puso el letrero ya no existe, el letrero sobra. Pero compruébalo <b>antes</b> de quitarlo.
</details>

<details><summary>Pista 3</summary>
Guardar lleva unos segundos. Después de <code>kill</code>, espera y mira el log antes de pensar que no funcionó.
</details>

<details><summary>Pista 4</summary>
El orden es: <code>kill</code>, esperar, revisar con <code>pgrep</code> y, solo si sigue vivo, <code>kill -9</code>.
</details>

La solución completa, explicada paso a paso, está en [`SOLUCION.md`](SOLUCION.md). Intenta no abrirla antes de tiempo.

## Si algo falla
- **`lab03-app: No such file or directory`**: estás en tu ordenador y no dentro de la máquina virtual, o todavía no ejecutaste `montar.sh`.
- **`Operation not permitted` al usar `kill`**: los procesos son de root. Usa `sudo kill`.
- **`El lab ya está montado`**: para empezar de cero, `sudo bash limpiar.sh`.

---
Más fallos reales cada semana en Instagram y TikTok: **@uptimeconjorge**
