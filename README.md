# Linux Backup Lab

Laboratorio práctico de respaldos, archivado y recuperación de información en GNU/Linux.

## Objetivo

En este repositorio documento ejercicios que realicé para comprender distintos métodos de respaldo y recuperación de datos. Incluyo los comandos utilizados, las verificaciones y las conclusiones obtenidas en cada práctica.

## Entorno

- Sistema de laboratorio: Debian (máquina virtual).
- Herramientas: `dd`, `losetup`, `mount`, `cmp`, `diff`, `tar`, `gzip`, `xz`, `numfmt`, `rsync`, `ssh`, Bash, `cron` y utilidades GNU/Linux.

## Laboratorios

| Laboratorio | Contenido | Estado |
| --- | --- | --- |
| [01 - dd](01-dd/README.md) | Imagen de disco, dispositivo loop, copia por bloques y restauración | Completado |
| [02 - tar](02-tar/README.md) | Archivado, compresión, actualización, recuperación de versiones e introducción a incrementales | Completado |
| [03 - rsync](03-rsync/README.md) | Sincronización local y remota, snapshots con hard links, Bash y cron | Completado |

## Enfoque

Los ejercicios se realizan en un entorno controlado. Antes de ejecutar operaciones que puedan sobrescribir datos, verifico los dispositivos y las rutas de origen y destino. Los comandos de este repositorio son ejemplos del laboratorio, no instrucciones para ejecutar sin adaptación sobre sistemas de producción.

## Diferencias entre herramientas

- **`dd`** copia datos a nivel de bloques; resulta útil para imágenes de discos o particiones, pero exige tener cuidado con el destino.
- **`tar`** agrupa archivos en un contenedor, opcionalmente comprimido; permite respaldar y restaurar archivos conservando su estructura.
- **`rsync`** sincroniza archivos locales o remotos y permite crear respaldos versionados con `--link-dest`, reutilizando mediante enlaces duros los archivos sin cambios.
