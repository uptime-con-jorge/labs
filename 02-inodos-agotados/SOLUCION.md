# Lab 02 · Solución

## Qué pasó
Cada archivo o carpeta necesita un **inodo**: la ficha donde el sistema guarda su dueño, sus permisos, sus fechas y dónde están sus datos.
La aplicación creó miles de archivos de sesión muy pequeños. Casi no ocupan espacio, pero **gastaron todos los inodos**.

Sin inodos libres no se puede crear ningún archivo, y Linux contesta con el mismo mensaje que cuando se llena el disco: `No space left on device`. Por eso confunde.

## 1. Confirmar qué se agotó
```bash
df -h /mnt/lab02
df -i /mnt/lab02
```
El primero dice que sobra espacio. El segundo enseña el problema:

```
Filesystem     Inodes IUsed IFree IUse% Mounted on
/dev/loop0       4096  4096     0  100% /mnt/lab02
```
- **Inodes `4096`**: los que hay en total.
- **IFree `0`**: no queda ninguno.
- **IUse% `100%`**: agotados.

## 2. Encontrar la carpeta culpable
```bash
sudo du --inodes -x /mnt/lab02 | sort -n | tail -5
```
- `--inodes` cuenta archivos en lugar de tamaño.
- `-x` no se sale de esta partición. Es importante cuando lo haces sobre `/`.
- `sort -n | tail -5` deja al final las carpetas con más archivos.

Verás que casi todos están en `/mnt/lab02/app/tmp/sesiones`. Las carpetas de arriba (`app`, `app/tmp`) también salen con números altos porque **incluyen** lo que tienen dentro: el culpable es la carpeta más profunda.

## 3. Mirar antes de borrar
¿Cuántas sesiones hay, y cuántas son viejas?
```bash
sudo find /mnt/lab02/app/tmp/sesiones -type f | wc -l
sudo find /mnt/lab02/app/tmp/sesiones -type f -name 'sess_*' -mtime +7 | wc -l
```
`-mtime +7` elige los archivos que se modificaron hace más de 7 días completos. La diferencia entre los dos números son las **150 sesiones de hoy**.

## 4. Liberar los inodos

### ✅ Opción buena: borrar solo las viejas
```bash
sudo find /mnt/lab02/app/tmp/sesiones -type f -name 'sess_*' -mtime +7 -delete
```
**El orden importa:** `-delete` va siempre **al final**. Si lo pones antes de los filtros, `find` borra todo lo que encuentra.

### ⚠️ Opción que funciona, pero saca a los usuarios
```bash
sudo rm -rf /mnt/lab02/app/tmp/sesiones
```
Libera los inodos, pero también borra las sesiones de hoy y hasta la carpeta que necesita la aplicación.

### ❌ Lo que no sirve
Borrar el respaldo de 70 MB. Liberas mucho espacio, que ya sobraba, y **un solo inodo**.

Comprueba:
```bash
df -i /mnt/lab02
sudo touch /mnt/lab02/nuevo.txt && echo "Ya se puede"
sudo bash comprobar.sh
```

## 5. Que no vuelva a pasar
- **Ataca la causa:** algo crea archivos y nadie los borra. Suelen ser sesiones, cachés, correos en cola o temporales.
- **Programa la limpieza.** Si la aplicación trae su propia limpieza, usa esa. Si no, una tarea diaria con el mismo `find`, o `systemd-tmpfiles`.
- **Vigila los inodos además del espacio.** Muchas alertas solo miran `df -h`, y este fallo no lo ven venir.
- **No puedes añadir inodos sin más.** En ext4 la proporción se fija al formatear: consigues más al agrandar la partición, o al formatear de nuevo con otro valor. XFS, el habitual en RHEL y Rocky, los crea según los va necesitando, aunque también tiene un límite.

**Un detalle de la vida real:** si hay cientos de miles de archivos, `rm carpeta/*` puede fallar con `Argument list too long`, porque la terminal intenta pasar todos los nombres a la vez. `find … -delete` no tiene ese problema.

## Para la entrevista
> «Un servidor dice "No space left on device", pero `df -h` muestra espacio libre. ¿Qué revisas?»

Respuesta corta: los inodos, con `df -i`. Si están al 100 %, busco la carpeta con más archivos con `du --inodes`, borro solo lo viejo con `find -mtime` y corrijo la limpieza para que no se repita.
