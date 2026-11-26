#!/bin/bash
# Script educativo de respaldos versionados (rutas del laboratorio Debian).
ORIGEN="/home/dumpingcore/laboratorio-rsync/origen/"
BASE="/home/dumpingcore/laboratorio-cron/backups-versionados"
LOG="/home/dumpingcore/laboratorio-cron/backup.log"
CONTADOR_ARCHIVO="/home/dumpingcore/laboratorio-cron/contador.txt"
ULTIMO_ARCHIVO="/home/dumpingcore/laboratorio-cron/ultimo-respaldo.txt"

FECHA=$(date +%Y-%m-%d_%H-%M-%S)
DESTINO="$BASE/$FECHA"
TEMPORAL="$BASE/.incompleto-$FECHA"

if ! mkdir -p "$BASE"; then
    echo "ERROR: No se pudo crear el directorio de respaldos: $BASE" >&2
    exit 1
fi

if [ -f "$CONTADOR_ARCHIVO" ]; then
    CONTADOR=$(cat "$CONTADOR_ARCHIVO")
else
    CONTADOR=0
fi
CONTADOR=$((CONTADOR + 1))
if ! echo "$CONTADOR" > "$CONTADOR_ARCHIVO"; then
    echo "ERROR: No se pudo escribir el contador: $CONTADOR_ARCHIVO" >&2
    exit 1
fi

if ! {
    echo ""
    echo "========== RESPALDO N.º $CONTADOR =========="
    echo "Inicio del respaldo: $(date)"
    echo ""
} >> "$LOG"; then
    echo "ERROR: No se pudo escribir el registro: $LOG" >&2
    exit 1
fi

if [ ! -d "$ORIGEN" ]; then
    echo "ERROR: No existe el directorio de origen: $ORIGEN" >> "$LOG"
    exit 1
fi

if [ -e "$DESTINO" ] || [ -e "$TEMPORAL" ]; then
    echo "ERROR: Ya existe un respaldo con esta fecha y hora" >> "$LOG"
    exit 1
fi

if [ -s "$ULTIMO_ARCHIVO" ]; then
    ULTIMO=$(cat "$ULTIMO_ARCHIVO")
else
    ULTIMO=""
fi

if [ -n "$ULTIMO" ] && [ -d "$ULTIMO" ]; then
    echo "Respaldo anterior encontrado: $ULTIMO" >> "$LOG"
    /usr/bin/rsync -av --link-dest="$ULTIMO" \
        "$ORIGEN" "$TEMPORAL" >> "$LOG" 2>&1
else
    echo "No hay un respaldo anterior disponible" >> "$LOG"
    /usr/bin/rsync -av "$ORIGEN" "$TEMPORAL" >> "$LOG" 2>&1
fi
RESULTADO=$?

if [ "$RESULTADO" -eq 0 ]; then
    if mv -T "$TEMPORAL" "$DESTINO"; then
        if echo "$DESTINO" > "$ULTIMO_ARCHIVO"; then
            echo "Respaldo completado correctamente: $DESTINO" >> "$LOG"
        else
            echo "ERROR: No se pudo actualizar ULTIMO_ARCHIVO" >> "$LOG"
            exit 1
        fi
    else
        echo "ERROR: No se pudo publicar el respaldo" >> "$LOG"
        exit 1
    fi
else
    echo "******** ERROR ********" >> "$LOG"
    echo "rsync finalizo con codigo: $RESULTADO" >> "$LOG"
    rm -rf -- "$TEMPORAL"
fi

echo "======== Fin del respaldo: $(date) ========" >> "$LOG"
exit "$RESULTADO"
