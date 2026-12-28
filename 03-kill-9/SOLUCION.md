# Lab 03 · Solución

En los ejemplos, `1234` y `1300` son PID inventados: usa los que te salgan a ti.

## Qué pasó
La aplicación crea un archivo de bloqueo al arrancar y lo quita al cerrar. Con `kill -9`, el kernel la eliminó sin avisarle, así que:
- **No guardó** los pedidos que llevaba en memoria.
- **No quitó** el bloqueo `/run/lab03-app.lock`.

Al arrancar de nuevo, ve el bloqueo y cree que hay otra copia funcionando.

## 1. ¿Quién dejó el bloqueo?
```bash
cat /run/lab03-app.lock
```
Dentro está el PID de quien lo creó, por ejemplo `1234`. Ahora mira si sigue vivo:
```bash
ps -p 1234
```
Si solo sale la línea de títulos, ese proceso **ya no existe**. El bloqueo está huérfano.

Confírmalo también por nombre:
```bash
pgrep -af lab03-app
```
No debe salir nada.

**No te saltes este paso.** Si el proceso siguiera vivo y borraras el bloqueo, tendrías dos copias escribiendo los mismos datos. Eso es peor que el problema original.

## 2. Quitar el bloqueo y arrancar
```bash
sudo rm /run/lab03-app.lock
sudo /usr/local/bin/lab03-app iniciar
```
```
Aplicación en marcha (PID 1300). Pedidos recuperados: 100
```
Recuperó solo los 100 que estaban guardados. Los que atendió antes del `kill -9` **se perdieron**, y ya no hay forma de recuperarlos.

## 3. Reiniciarla bien
```bash
sudo kill 1300
sleep 5
sudo tail -3 /var/lib/uptime-lab03/app.log
```
```
... INICIO (PID 1300): 100 pedidos recuperados
... SIGTERM recibida (PID 1300): cerrando con calma
... CIERRE LIMPIO (PID 1300): 142 pedidos guardados
```
Esta vez guardó y quitó el bloqueo ella sola. Arráncala otra vez, sin borrar nada:
```bash
sudo /usr/local/bin/lab03-app iniciar
```
Ahora recupera todos los pedidos.

## 4. Terminar el proceso atascado
**Primero, por las buenas:**
```bash
pgrep -af lab03-atascado
sudo kill 1250
```
**Espera y revisa:**
```bash
sleep 5
pgrep -af lab03-atascado
```
Sigue ahí. Su log lo confirma:
```bash
sudo cat /var/lib/uptime-lab03/atascado.log
```
**Ahora sí, a la fuerza:**
```bash
sudo kill -9 1250
```
Aquí `kill -9` está justificado: se lo pediste, le diste tiempo y no respondió.

Comprueba:
```bash
sudo bash comprobar.sh
```

## 5. El orden correcto
1. `kill PID`
2. Esperar unos segundos. Una base de datos puede necesitar bastante más.
3. Revisar con `pgrep` o `ps`, y mirar el log.
4. `kill -9 PID`, solo si sigue vivo.
5. Después de un `kill -9`, revisar qué dejó a medias: bloqueos, archivos temporales y datos.

## En un servidor de verdad
- **Si es un servicio, usa `systemctl restart`.** Por defecto, systemd ya sigue este orden: envía SIGTERM, espera (normalmente 90 segundos) y solo entonces usa SIGKILL.
- **Muchos programas serios detectan un bloqueo huérfano solos,** porque comprueban si el PID sigue vivo. El de este lab no lo hace, y todavía hay muchos así.
- **Si `kill -9` tampoco funciona,** mira el estado con `ps -o stat,cmd -p PID`. Con `D` está esperando al disco o a la red y no muere hasta que eso termina. Con `Z` es un zombi: ya murió, y falta que su proceso padre lo recoja.

## Para la entrevista
> «¿Qué diferencia hay entre `kill` y `kill -9`?»

Respuesta corta: `kill` envía SIGTERM, que el programa puede atender para guardar y cerrar bien. `kill -9` envía SIGKILL, que no se puede atender ni ignorar, así que puede dejar datos a medias y bloqueos huérfanos. Por eso empiezo con SIGTERM, espero, reviso y dejo `kill -9` como último recurso.
