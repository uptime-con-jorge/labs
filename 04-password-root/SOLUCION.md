# Lab 04 · Solución

Para Rocky, Alma y RHEL 9. En Ubuntu y Debian el procedimiento es otro.

## Resumen
```
GRUB → e → al final de la línea «linux»: rd.break → Ctrl + x
mount -o remount,rw /sysroot
chroot /sysroot
passwd
touch /.autorelabel
exit
exit
```

## 1. Editar el arranque
1. Reinicia y, cuando salga el menú de GRUB, pulsa una flecha para detener la cuenta atrás.
2. Con la primera entrada elegida, pulsa **`e`**.
3. Baja hasta la línea que empieza por **`linux`**. Es larga y puede ocupar varios renglones.
4. Ve al final con **`Ctrl + e`**, deja un espacio y escribe:
   ```
   rd.break
   ```
5. Arranca con **`Ctrl + x`**.

Este cambio vale **solo para este arranque**. No se guarda nada en el disco.

## 2. Abrir el sistema en modo escritura
El arranque se detiene y te deja en una terminal mínima, la del *initramfs*. Tu sistema de verdad está en `/sysroot`, en solo lectura:
```bash
mount -o remount,rw /sysroot
```
Entra en él como si hubiera arrancado:
```bash
chroot /sysroot
```
A partir de aquí, `/` es tu sistema real. Si te saltas el `chroot`, no cambias la contraseña de tu servidor.

## 3. Cambiar la contraseña
```bash
passwd
```
Escríbela dos veces. No se ve nada mientras tecleas, y es normal.

## 4. Avisar a SELinux
```bash
touch /.autorelabel
```
**Es el paso que casi todos olvidan.** `passwd` acaba de crear de nuevo `/etc/shadow`, el archivo de las contraseñas, y en este punto SELinux todavía no está cargado. El archivo queda sin su etiqueta. Al arrancar, SELinux impide leerlo y la contraseña nueva «no funciona», aunque sea correcta.

Con ese archivo vacío, el sistema reetiqueta todo en el siguiente arranque y luego borra el aviso.

## 5. Salir y esperar
```bash
exit
exit
```
El primero sale del `chroot` y el segundo continúa el arranque. El sistema reetiqueta los archivos y **se reinicia solo**. Puede tardar unos minutos: no lo apagues.

Después entra con tu usuario, prueba `su -` y ejecuta `sudo bash comprobar.sh`.

---

## Plan B: si `rd.break` te pide la contraseña de root
Pasa en algunas instalaciones de la versión 9. Primero prueba a pulsar Enter sin escribir nada. Si no te deja:

1. Reinicia y vuelve a pulsar `e` en GRUB.
2. En la línea `linux`, cambia **`ro`** por **`rw`**. Es una palabra suelta, entre espacios.
3. Al final de la línea, en vez de `rd.break`, escribe:
   ```
   init=/bin/bash
   ```
4. Arranca con `Ctrl + x`. Entras directo a tu sistema, así que aquí **no hay `chroot`**:
   ```bash
   passwd
   touch /.autorelabel
   exec /sbin/init
   ```
El sistema sigue arrancando, reetiqueta y se reinicia.

## Cerrar la puerta de mantenimiento
Lo que acabas de hacer lo puede hacer **cualquiera que llegue a la consola**. Para protegerte:
- **Contraseña en GRUB:** `sudo grub2-setpassword`. Sin ella no se puede editar el arranque.
- **Disco cifrado (LUKS):** sin la clave, no se pueden leer los datos ni quitando el disco.
- **Contraseña en la BIOS/UEFI** y el arranque por USB desactivado.
- **Cuida la consola virtual.** En la nube, quien entra a tu panel del proveedor tiene acceso a la consola.

Guarda bien la contraseña de GRUB: si también la pierdes, tendrás que arrancar con un medio de rescate.

## Para la entrevista
> «Nadie sabe la contraseña de root de un RHEL 9. ¿Qué haces?»

Respuesta corta: si alguien tiene `sudo`, uso `sudo passwd root`. Si no, desde la consola edito GRUB, añado `rd.break`, remonto `/sysroot` en escritura, hago `chroot`, cambio la contraseña y creo `/.autorelabel` para que SELinux reetiquete. Implica reiniciar, así que lo hago en una ventana de mantenimiento y con autorización.
