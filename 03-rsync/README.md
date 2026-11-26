# Laboratorio 03 — Sincronización y respaldos versionados con `rsync`

## Objetivo

Practiqué sincronización de directorios locales y remotos mediante SSH, detección de cambios, respaldos versionados mediante `--link-dest` y automatización con Bash y `cron` en una máquina Debian de laboratorio.

## 1. Sincronización local

Preparé los directorios `~/laboratorio-rsync/origen/` y `~/laboratorio-rsync/destino/`, con archivos de prueba como `informe.txt` y `servidor.conf`.

Para reproducir la preparación desde cero, se pueden crear los directorios y estos contenidos de ejemplo. Los comandos con `>` escriben los archivos de prueba de nuevo.

```bash
mkdir -p ~/laboratorio-rsync/origen/ ~/laboratorio-rsync/destino/
echo "Informe de prueba del laboratorio rsync" > ~/laboratorio-rsync/origen/informe.txt
echo "Configuracion de prueba del servidor" > ~/laboratorio-rsync/origen/servidor.conf
```

```bash
rsync -av ~/laboratorio-rsync/origen/ ~/laboratorio-rsync/destino/
```

- `-a` (*archive*) preserva atributos y copia recursivamente.
- `-v` muestra detalles de la ejecución.
- La barra final de `origen/` indica que se copia su **contenido** al destino; sin esa barra, se puede copiar el directorio `origen` como subdirectorio.

Probé modificar archivos y repetir la sincronización. `rsync` evitó volver a transferir los archivos que consideró sin cambios.

## 2. Inspección y seguridad antes de sincronizar

```bash
rsync -avn ~/laboratorio-rsync/origen/ ~/laboratorio-rsync/destino/
rsync -avi ~/laboratorio-rsync/origen/ ~/laboratorio-rsync/destino/
```

- `-n` (`--dry-run`) simula la ejecución sin transferir archivos.
- `-i` (`--itemize-changes`) muestra un resumen de los cambios.
- `--delete` elimina del destino archivos que ya no existen en el origen. Debe probarse primero con `--dry-run` y verificando las rutas; **no es necesario para este script de snapshots**.
- `--checksum` permite comparar contenido mediante sumas de verificación en vez de basarse solo en tamaño y fecha de modificación; puede requerir más lectura de datos.

## 3. Sincronización remota con SSH

También practiqué `rsync` sobre SSH entre los equipos del laboratorio. El formato general es:

```bash
rsync -av -e ssh /ruta/local/ usuario@servidor:/ruta/remota/
```

La ruta, el usuario y el host son ilustrativos: deben adaptarse al entorno. La conexión SSH debe funcionar y la cuenta remota debe tener permisos sobre el destino.

## 4. Respaldos versionados con `--link-dest`

Para conservar distintas versiones sin duplicar archivos idénticos, utilicé `--link-dest` apuntando al **respaldo anterior**:

Primero se prepara el directorio que contendrá las versiones.

```bash
mkdir -p ~/laboratorio-cron/backups-versionados
rsync -av ~/laboratorio-rsync/origen/ ~/laboratorio-cron/backups-versionados/prueba-01/
rsync -av --link-dest="$HOME/laboratorio-cron/backups-versionados/prueba-01" \
  ~/laboratorio-rsync/origen/ ~/laboratorio-cron/backups-versionados/prueba-02/
```

`--link-dest` permite crear *hard links* para archivos sin cambios que coincidan con la referencia, siempre que se cumplan las condiciones de contenido, metadatos y sistema de archivos. Los archivos modificados se almacenan por separado. **Los enlaces se crean entre respaldos, no con los archivos vivos del origen.**

Verifiqué el resultado con `ls -li`. En la prueba automatizada, después de generar una nueva versión sin modificar los archivos, obtuve:

| Archivo | Inodo en ambos respaldos | Enlaces |
| --- | ---: | ---: |
| `informe.txt` | `131671` | `2` |
| `servidor.conf` | `131672` | `2` |

La coincidencia de inodos y el contador `2` confirmaron que los dos snapshots compartían los mismos archivos físicos mediante enlaces duros. No deben editarse archivos dentro de un snapshot, porque otro snapshot enlazado vería esos cambios.

## 5. Automatización mediante Bash

El script de práctica se encuentra en [`scripts/backup-versionado.sh`](scripts/backup-versionado.sh).

Su funcionamiento es:

1. Crea el directorio de respaldos y sus directorios superiores.
2. Lee e incrementa un contador de **intentos** y comprueba que pueda guardarlo.
3. Registra el inicio en `backup.log` y comprueba que pueda escribirlo.
4. Comprueba que exista el origen.
5. Recupera de `ultimo-respaldo.txt` la ruta del último respaldo exitoso.
6. Ejecuta `rsync -av`, con `--link-dest` cuando hay una referencia válida.
7. Copia inicialmente a `.incompleto-FECHA` y, si finaliza correctamente, renombra ese directorio al nombre definitivo.
8. Actualiza la referencia solo después del éxito; si `rsync` falla, elimina el temporal.

El código de salida se recupera con `$?`; `0` indica éxito. Por ejemplo, `23` en `rsync` significa transferencia parcial por errores y no necesariamente una ruta inexistente.

> **Alcance:** es un script educativo para ejecuciones controladas. Usa rutas fijas del laboratorio, no implementa bloqueo contra ejecuciones simultáneas ni una política de retención. No está diseñado como solución de producción.

## 6. Programación con `cron`

Para colocar el script en la ruta usada por la tarea, estos comandos se ejecutan desde la raíz del repositorio, donde están las carpetas `01-dd`, `02-tar` y `03-rsync`.

```bash
mkdir -p ~/laboratorio-cron
cp 03-rsync/scripts/backup-versionado.sh ~/laboratorio-cron/backup-versionado.sh
```

El script usa rutas de `/home/dumpingcore`, correspondientes a mi usuario de laboratorio. Para ejecutarlo con otro usuario, primero hay que adaptar las cinco rutas del principio del script y la ruta de la tarea de cron. El usuario debe tener permisos de lectura sobre el origen y de escritura en el directorio de trabajo.

Antes de programarlo, se puede comprobar la sintaxis y hacer una ejecución manual con los archivos de prueba preparados.

```bash
bash -n ~/laboratorio-cron/backup-versionado.sh
/bin/bash ~/laboratorio-cron/backup-versionado.sh
echo $?
```

Verifiqué el servicio mediante:

```bash
systemctl is-active cron
crontab -l
```

Para agregar la tarea se abre el editor del crontab del usuario.

```bash
crontab -e
```

La tarea programada en el laboratorio fue:

```cron
0 0 * * * /bin/bash /home/dumpingcore/laboratorio-cron/backup-versionado.sh
```

Ejecuta el script diariamente a las **00:00**, según el reloj del servidor.

## 7. Pruebas y resultados

- `bash -n ~/laboratorio-cron/backup-versionado.sh`: sin errores de sintaxis.
- Respaldo N.º 11: primera versión automática creada sin referencia previa.
- Respaldo N.º 12: detectó la versión anterior y copió los dos archivos modificados.
- Respaldo N.º 13: sin cambios, reutilizó los archivos mediante *hard links* (inodos `131671` y `131672`).
- Respaldo N.º 14: renombré temporalmente `origen/` como `origen-prueba/`. El script detectó la ausencia del origen y devolvió `1`; **no actualizó** `ultimo-respaldo.txt`.
- Respaldo N.º 15: restauré el origen y la ejecución devolvió `0`. El log mostró que tomó como referencia el respaldo exitoso N.º 13, no el intento fallido N.º 14.
- `cron.service`: activo; la tarea quedó configurada para ejecutarse a medianoche. No se verificó en esta sesión una ejecución real disparada por cron a las 00:00.

## Conclusiones

`rsync` permite sincronizar archivos y reducir transferencias innecesarias. Con `--link-dest`, se pueden conservar versiones completas desde el punto de vista del usuario sin duplicar los datos de archivos idénticos. Bash permite controlar errores y registrar resultados; `cron` programa la ejecución. La validación del origen, el uso de un directorio temporal y la actualización condicionada de la referencia evitan considerar exitoso un intento fallido.
