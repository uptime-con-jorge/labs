# Lab 01 · Solución

## Qué pasó
En Linux, `rm` no borra los datos de un archivo: **quita su nombre** (el enlace en el directorio).
El espacio solo se libera cuando el archivo ya no tiene ningún nombre **y** ningún proceso lo tiene abierto.

La aplicación abrió `app.log` al arrancar y lo sigue teniendo abierto. Tu compañero borró el nombre, pero los 200 MB siguen ahí, sin nombre, ocupando disco.

Por eso:
- `du` no los ve: `du` recorre nombres de archivo, y este ya no tiene.
- `df` sí los ve: `df` pregunta al sistema de archivos cuántos bloques están ocupados.

## 1. Encontrar al culpable
```bash
sudo lsof +L1
```
`+L1` lista los archivos abiertos con menos de 1 enlace, es decir, borrados. Verás algo así:

```
COMMAND   PID USER   FD   TYPE DEVICE  SIZE/OFF NLINK  NODE NAME
lab01-app 1234 root   3w   REG   7,0  209715200     0    12 /mnt/lab01/app.log (deleted)
```

Cómo se lee (tu PID será otro número):
- **COMMAND `lab01-app`**: el programa que lo tiene abierto.
- **PID `1234`**: el número del proceso. Lo vas a necesitar en el paso 2.
- **FD `3w`**: lo tiene abierto como descriptor **3**, para escribir (**w**).
- **SIZE/OFF `209715200`**: 200 MB, en bytes.
- **NLINK `0`**: no le queda ningún nombre.
- **NAME `(deleted)`**: borrado, pero todavía vivo.

Compruébalo mirando dentro del proceso:
```bash
sudo ls -l /proc/1234/fd/
```
Verás una línea `3 -> /mnt/lab01/app.log (deleted)`: ese `3` es el acceso directo al archivo fantasma.

**Sin `lsof`** (en servidores mínimos a veces no está):
```bash
sudo find /proc/*/fd -ls 2>/dev/null | grep '(deleted)'
```

## 2. Liberar el espacio

### ✅ Opción buena: vaciar el archivo sin parar nada
```bash
sudo truncate -s 0 /proc/1234/fd/3
# o bien
sudo sh -c ': > /proc/1234/fd/3'
```
Escribir en `/proc/PID/fd/N` llega al archivo real aunque ya no tenga nombre. `truncate -s 0` lo deja en 0 bytes: los 200 MB se liberan al momento, y la aplicación sigue escribiendo en el mismo descriptor sin enterarse.

El archivo sigue sin nombre y la aplicación sigue escribiendo en él, así que volverá a crecer. Es un parche para salir de la alerta de las 3 de la mañana: el arreglo definitivo es reiniciar el servicio en una ventana de mantenimiento, para que abra un log nuevo con nombre.

### ⚠️ Opción que funciona, pero corta el servicio
```bash
sudo kill 1234        # o reiniciar el servicio: systemctl restart <servicio>
```
Al cerrarse el proceso, el kernel libera el archivo. En producción eso es un corte, aunque sea de segundos.

Comprueba:
```bash
df -h /mnt/lab01
sudo bash comprobar.sh
```

## 3. Que no vuelva a pasar
- **Nunca `rm` a un log que alguien tiene abierto.** Para vaciarlo:
  ```bash
  truncate -s 0 /ruta/al/archivo.log
  ```
- **logrotate**: si la aplicación no sabe reabrir su log, usa `copytruncate`. Si sabe hacerlo (con una señal o un `reload`), es mejor rotar y avisarle con `postrotate`.
- Cuando `df` y `du` no cuadran, lo primero que tienes que pensar es: **archivo borrado pero abierto.**

## Para la entrevista
> «df dice que el disco está lleno y du dice que no. ¿Qué pasa?»

Respuesta corta: hay un archivo borrado que algún proceso todavía tiene abierto. Lo encuentro con `lsof +L1` y lo vacío con `truncate` sobre `/proc/PID/fd/N`, sin reiniciar el servicio.
