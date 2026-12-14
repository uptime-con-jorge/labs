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

La columna **FD** dice `3w`: es el descriptor 3 del proceso 1234, abierto para escribir.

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
Escribir en `/proc/PID/fd/N` llega al archivo real aunque ya no tenga nombre. Lo dejas en 0 bytes y la aplicación sigue escribiendo como si nada.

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
