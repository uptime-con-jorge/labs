# Lab 04 · «Nadie sabe la contraseña de root»

**Nivel:** intermedio · **Tiempo:** 20 minutos, más la instalación de la máquina · **Solo para:** Rocky, Alma o RHEL 9

> ⚠️ **Este lab es distinto a los demás.** Hay que entrar al menú de arranque, así que **Multipass no sirve**: necesitas una máquina virtual con pantalla. Tampoco vale para Ubuntu o Debian, donde los pasos cambian.

> Practica solo en máquinas tuyas, o que tengas permiso para administrar.

## La historia
Heredas un servidor con Rocky Linux. Quien lo administraba ya no está, y **nadie sabe la contraseña de root**.
No hace falta reinstalar: tienes acceso a la consola, y con eso basta.

## La idea que vas a aprender
Piensa en una casa. Perdiste la llave de la puerta principal, pero puedes entrar por la de mantenimiento y **cambiar la cerradura**.

En Linux, esa puerta es **el arranque**:
- **GRUB** es el menú que sale antes de que cargue el sistema. Desde ahí puedes cambiar cómo arranca, solo por esa vez.
- **`rd.break`** detiene el arranque muy pronto, antes de que pida contraseñas.
- **SELinux** revisa la etiqueta de cada archivo. Si cambias la contraseña desde ahí, el archivo queda sin la etiqueta correcta, y hay que avisarle.

La lección de fondo: **quien controla la consola, controla el servidor.**

---

## Paso 0 · Una máquina con Rocky 9
Si ya tienes una máquina virtual con Rocky, Alma o RHEL 9 que veas arrancar en pantalla, sáltate la instalación.

1. **Instala un programa de máquinas virtuales:**
   - Mac: [UTM](https://mac.getutm.app).
   - Windows y Linux: [VirtualBox](https://www.virtualbox.org).
2. **Descarga Rocky Linux 9** en [rockylinux.org](https://rockylinux.org/download), versión *Minimal*:
   - Mac con chip Apple (M1 o posterior): **ARM (aarch64)**.
   - Windows, y Mac con Intel: **x86_64**.
3. **Crea la máquina** con 2 GB de memoria o más, y 20 GB de disco. En UTM elige «Virtualizar» y deja desmarcada la opción de Apple Virtualization.
4. **Instala Rocky.** Crea un usuario para ti y marca **«Hacer de este usuario un administrador»**. Es tu red de seguridad.
5. **Quita la imagen ISO** al terminar, para que arranque desde el disco.

## Paso 1 · Descargar y leer
Entra con tu usuario, no con root:
```bash
sudo dnf install -y git
git clone https://github.com/uptime-con-jorge/labs.git
cd labs/04-password-root
less preparar.sh
```
Antes de ejecutar un script con `sudo`, **léelo**. Para salir de `less`, pulsa `q`.

## Paso 2 · Haz una copia de la máquina
**No te lo saltes.** Apágala con `sudo poweroff` y clónala:
- UTM: clic derecho sobre la máquina → **Clonar**.
- VirtualBox: clic derecho → **Clonar**, o toma una instantánea.

Si algo sale mal, borras la rota y sigues con la copia.

## Paso 3 · Perder la contraseña
Enciéndela otra vez, entra con tu usuario y ejecuta:
```bash
cd labs/04-password-root
sudo bash preparar.sh
```
El script:
1. Comprueba que estás en una máquina virtual con Rocky, Alma o RHEL 9 y que entraste con un usuario que tiene `sudo`.
2. Le pone a root una contraseña **al azar que no te enseña**.
3. Apunta una huella de esa contraseña, para saber después si la cambiaste.

Mira el síntoma:
```bash
su -
```
Pruebes lo que pruebes, dirá que la autenticación falló.

## Paso 4 · Tu misión
Recupera el acceso a root **desde el menú de arranque**. No uses `sudo passwd root`: en la historia, nadie tiene `sudo`.

1. Reinicia: `sudo reboot`
2. Detén el menú de GRUB y edita la entrada de arranque.
3. Interrumpe el arranque, cambia la contraseña y avisa a SELinux.
4. Deja que el sistema termine de arrancar. **La primera vez tarda unos minutos y se reinicia solo.** Es normal: está reetiquetando los archivos. No lo apagues.

Si te atascas, abre las pistas de abajo, de una en una.

## Paso 5 · Comprobar tu resultado
Entra con tu usuario y prueba la contraseña nueva:
```bash
su -
```
Sal con `exit` y ejecuta:
```bash
cd ~/labs/04-password-root
sudo bash comprobar.sh
```
El script mira tres cosas:
1. **¿Reiniciaste la máquina?**
2. **¿La contraseña de root es distinta de la perdida?**
3. **¿SELinux está activo y `/etc/shadow` tiene la etiqueta correcta?**

Si cumples las tres: 🏆 **Excelente**. El script no puede saber si hiciste trampa con `sudo`, así que eso queda entre tú y tu terminal 😄

**Reto extra:** cierra la puerta de mantenimiento con `sudo grub2-setpassword`. Reinicia, pulsa `e` y mira qué te pide ahora: el usuario es `root` y la contraseña, la que acabas de poner.

## Paso 6 · Limpiar
```bash
sudo bash limpiar.sh
```
Borra los archivos del lab. La contraseña de root se queda como la dejaste.

---

## Pistas (ábrelas solo si te atascas)
<details><summary>Pista 1</summary>
Cuando salga el menú de GRUB, pulsa una flecha para detener la cuenta atrás. Con la tecla <code>e</code> editas la entrada elegida.
</details>

<details><summary>Pista 2</summary>
Busca la línea que empieza por <code>linux</code>. Al final de esa línea, después de un espacio, se añade <code>rd.break</code>. Se arranca con <code>Ctrl + x</code>.
</details>

<details><summary>Pista 3</summary>
Tu sistema de verdad está montado en <code>/sysroot</code>, en solo lectura. Hay que poder escribir en él, y después entrar con <code>chroot</code>.
</details>

<details><summary>Pista 4</summary>
Antes de salir, crea un archivo vacío llamado <code>/.autorelabel</code>. Es el aviso para SELinux.
</details>

La solución completa, explicada paso a paso, está en [`SOLUCION.md`](SOLUCION.md). Intenta no abrirla antes de tiempo.

## Si algo falla
- **El menú de GRUB no aparece:** reinicia, haz clic dentro de la ventana y pulsa `Esc` varias veces en cuanto encienda.
- **No encuentras los símbolos en el teclado:** en GRUB el teclado suele estar en inglés. El punto de `rd.break` está en la misma tecla.
- **Después de `rd.break` te pide la contraseña de root:** pasa en algunas instalaciones de la versión 9. Prueba a pulsar Enter sin escribir nada. Si no te deja, usa el **plan B** de [`SOLUCION.md`](SOLUCION.md).
- **La pantalla se queda en negro después de `rd.break`:** reinicia y añade también `console=tty0` al final de la línea.
- **La contraseña nueva no funciona:** casi siempre falta `/.autorelabel`. Repite los pasos sin saltártelo.
- **Todo salió mal:** borra la máquina y usa la copia del paso 2.

---
Más fallos reales cada semana en Instagram y TikTok: **@uptimeconjorge**
