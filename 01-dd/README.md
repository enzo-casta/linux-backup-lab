# Laboratorio 01 — Respaldo y recuperación con `dd`

## Objetivo

En esta práctica creé una imagen de disco de prueba, preparé un sistema de archivos ext4, realicé una copia por bloques con `dd` y verifiqué que podía recuperar los archivos.

> **Precaución:** todos los dispositivos y rutas corresponden al laboratorio. `dd` puede sobrescribir datos sin pedir confirmación. Antes de usarlo, es imprescindible verificar `if=` y `of=`.

## 1. Crear una imagen de prueba

```bash
mkdir -p ~/laboratorio-backups
cd ~/laboratorio-backups
truncate -s 100M disco-prueba.img
```

`truncate` creó un archivo de tamaño aparente de 100 MiB. Al ser disperso (*sparse*), inicialmente no necesitó ocupar todos esos bloques físicos.

## 2. Asociar la imagen a un dispositivo loop

```bash
sudo losetup -fP disco-prueba.img
sudo losetup -l
```

En mi laboratorio, el dispositivo asignado fue `/dev/loop0`. El nombre puede variar según el sistema.

Preparé un sistema de archivos ext4 y lo monté:

```bash
sudo mkfs.ext4 /dev/loop0
sudo mkdir -p /mnt/disco-prueba
sudo mount /dev/loop0 /mnt/disco-prueba
```

Dentro del sistema de archivos creé archivos de prueba, incluyendo:

```text
/mnt/disco-prueba/
├── documentos/
│   ├── importante.txt
│   └── fecha-backup.txt
└── configuraciones/
    └── servidor.conf
```

## 3. Crear el respaldo por bloques

Antes de copiar, desmonté el sistema de archivos para trabajar con una imagen consistente:

```bash
sudo umount /mnt/disco-prueba
sudo dd if=/dev/loop0 of=backup-disco.img bs=4M status=progress
```

- `if=` indica el origen (*input file*).
- `of=` indica el destino (*output file*).
- `bs=4M` establece bloques de entrada/salida de 4 MiB.
- `status=progress` muestra el avance de la copia.

`dd` copia los bloques del dispositivo, incluyendo los espacios no utilizados por los archivos. Por eso, el respaldo ocupó mucho más espacio físico que la imagen dispersa original.

## 4. Comparar origen y respaldo

```bash
ls -lh disco-prueba.img backup-disco.img
du -h disco-prueba.img backup-disco.img
diff disco-prueba.img backup-disco.img
```

Observé que ambos archivos tenían un tamaño aparente de 100 MiB, pero `du` mostraba aproximadamente 4,5 MiB para la imagen dispersa y 100 MiB para la copia. `diff` no mostró diferencias: el contenido de ambas imágenes coincidía.

## 5. Recuperar y verificar los archivos

Monté el respaldo en modo de solo lectura, sin reproducir el journal de ext4:

```bash
sudo mkdir -p /mnt/recuperacion
sudo mount -o loop,ro,noload backup-disco.img /mnt/recuperacion
```

Verifiqué que estaban presentes los archivos creados en el sistema de archivos original y pude consultar su contenido.

La opción `ro` solicita un montaje de solo lectura. `noload` evita la reproducción del journal de ext4 durante el montaje; es útil cuando quiero inspeccionar una imagen sin modificarla, aunque un sistema de archivos que necesite recuperación puede no presentar el estado más reciente.

## 6. Limpieza

```bash
sudo umount /mnt/recuperacion
sudo losetup -d /dev/loop0
sudo losetup -l
```

Al terminar, desmonté el respaldo y liberé el dispositivo loop. Verifiqué que ya no aparecían dispositivos loop asociados al ejercicio.

## Conclusiones

- Comprendí la diferencia entre una copia a nivel de bloques y una copia de archivos.
- Comprobé que el tamaño aparente y el espacio físico utilizado no siempre coinciden.
- Verifiqué la integridad de la copia comparando las imágenes.
- Practiqué la recuperación de archivos desde una imagen montada de forma conservadora.
- Confirmé la importancia de desmontar el sistema de archivos antes de realizar una copia por bloques consistente.
