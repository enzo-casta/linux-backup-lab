# Laboratorio 02 — Archivado, compresión y recuperación con `tar`

## Objetivo

En este laboratorio utilicé GNU tar para crear respaldos de archivos, comprimirlos, restaurarlos, actualizar un archivo tar y explorar los respaldos incrementales.

## 1. Preparar los archivos de prueba

Trabajé en `~/laboratorio-tar` y generé un archivo de texto repetitivo:

```bash
mkdir -p ~/laboratorio-tar/documentos
cd ~/laboratorio-tar
yes "Este es un archivo de prueba para estudiar compresion con tar" | head -n 100000 > documentos/prueba.txt
```

El archivo resultante ocupaba 6.200.000 bytes. Su contenido repetitivo permitió observar claramente el efecto de la compresión.

## 2. Crear archivos tar y comprimirlos

```bash
tar -cvf respaldo.tar documentos/
tar -czvf respaldo.tar.gz documentos/
tar -cJvf respaldo.tar.xz documentos/
ls -lh respaldo.tar respaldo.tar.gz respaldo.tar.xz
```

- `-c`: crea el archivo.
- `-v`: muestra los nombres procesados.
- `-f`: indica el nombre del archivo de salida.
- `-z`: utiliza gzip.
- `-J`: utiliza xz.

Observé tamaños aproximados de 6 MiB para el tar sin comprimir, 18 KiB para gzip y 1,2 KiB para xz. **Estos resultados dependen del contenido:** no representan tasas de compresión habituales para cualquier archivo.

## 3. Inspeccionar y extraer

```bash
tar -tJvf respaldo.tar.xz
mkdir -p recuperacion-xz
tar -xJvf respaldo.tar.xz -C recuperacion-xz/
```

También probé la extracción desde gzip y desde el tar sin comprimir. Comparé los archivos recuperados con `cmp`; el código de salida `0` confirmó que eran idénticos.

Para extraer un solo archivo:

```bash
mkdir -p recuperacion-individual
tar -xzvf respaldo.tar.gz -C recuperacion-individual/ documentos/prueba.txt
cmp documentos/prueba.txt recuperacion-individual/documentos/prueba.txt
echo $?
```

## 4. Actualizar un archivo tar con `-u`

Agregué un archivo de configuración:

```bash
echo "Configuracion del servidor Debian" > documentos/servidor.conf
tar -uvf respaldo.tar documentos/
```

Luego agregué una línea a `prueba.txt` y actualicé esa entrada:

```bash
echo "esta es una nueva linea agregada despues del backup" >> documentos/prueba.txt
tar -uvf respaldo.tar documentos/prueba.txt
```

Al listar el archivo observé **dos entradas con la misma ruta**: una de 6.200.000 bytes y otra de 6.200.052 bytes.

```bash
tar -tvf respaldo.tar | numfmt --field=3 --to=iec-i --suffix=B
```

`tar -u` **agrega una nueva copia completa** de los archivos modificados; no almacena solamente los bytes que cambiaron.

## 5. Restaurar versiones

Al extraer normalmente el respaldo completo, la última aparición de `documentos/prueba.txt` reemplazó a la anterior. Comparé el archivo recuperado con el original y `cmp` devolvió `0`.

También recuperé la primera versión de manera independiente:

```bash
mkdir -p recuperacion-version1
tar -xvf respaldo.tar --occurrence=1 -C recuperacion-version1 documentos/prueba.txt
tail -n 2 recuperacion-version1/documentos/prueba.txt
tail -n 2 documentos/prueba.txt
```

La primera versión no contenía la línea agregada posteriormente, lo que confirmó que podía seleccionar una aparición anterior almacenada en el tar.

## 6. Introducción a respaldos incrementales

Preparé una carpeta independiente:

```bash
mkdir -p backups-incrementales
tar --listed-incremental=backups-incrementales/estado.snar \
    -cvf backups-incrementales/completo.tar documentos/
```

La primera ejecución generó un respaldo completo de aproximadamente 6 MiB y un archivo de control `estado.snar` de 111 bytes.

Después creé un archivo nuevo y modifiqué otro existente:

```bash
echo "archivo creado despues del respaldo completo" >> documentos/nuevo.txt
echo "nueva configuracion del servidor" >> documentos/servidor.conf

tar --listed-incremental=backups-incrementales/estado.snar \
    -cvf backups-incrementales/incremental-01.tar documentos/
```

El incremental ocupó 10 KiB e incluyó `documentos/nuevo.txt` y `documentos/servidor.conf`, pero no `documentos/prueba.txt`, que no había cambiado.

Inspeccioné `estado.snar` con:

```bash
od -b backups-incrementales/estado.snar
```

Comprobé que el archivo de control pasó de 111 a 122 bytes después del incremental. `od -b` representa los bytes en octal; el archivo `.snar` no es un documento de texto ordinario.

### Restauración incremental: procedimiento de referencia

**No ejecuté ni verifiqué esta restauración durante el laboratorio.** Queda documentada como procedimiento a probar en una sesión posterior, si fuera necesario:

```bash
mkdir -p recuperacion-incremental
tar --extract --listed-incremental=/dev/null \
    -vf backups-incrementales/completo.tar \
    -C recuperacion-incremental/
tar --extract --listed-incremental=/dev/null \
    -vf backups-incrementales/incremental-01.tar \
    -C recuperacion-incremental/

diff -r documentos/ recuperacion-incremental/documentos/
```

La restauración de una cadena incremental exige aplicar el respaldo completo y luego los incrementales en orden. En escenarios reales también deben considerarse las eliminaciones de archivos y la conservación de toda la cadena necesaria.

## Conclusiones

- `tar` permite agrupar archivos y conservar su estructura.
- gzip y xz ofrecen distintas relaciones entre compresión y costo de procesamiento.
- `tar -u` agrega versiones completas de archivos modificados y puede hacer crecer mucho el respaldo.
- `--occurrence` permite recuperar apariciones específicas de una ruta repetida.
- `--listed-incremental` evita volver a incluir archivos sin cambios, pero agrega complejidad a la administración y recuperación.
- Decidí no profundizar por ahora en este último método y continuar el estudio con `rsync`.
