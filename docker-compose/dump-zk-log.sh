#!/bin/bash
# Copies current ZK internal log files to the persistent host directory.
# Reads all paths and the container name from .env — no manual input needed.
# Files not yet on the host are copied with their standard name.
# Files already present are copied with a _dump_HHMMSS suffix.

if [ ! -f .env ]; then
    ./generate-env.sh override.env .env
fi
source .env

if ! docker ps --format "{{.Names}}" | grep -q "^${ADEMPIERE_ZK_CONTAINER_NAME}$"; then
    echo "ZK container is not running."
    exit 1
fi

mkdir -p "${ADEMPIERE_ZK_LOG_INTERNAL_PATH_ON_HOST}"

FILES=$(docker exec "${ADEMPIERE_ZK_CONTAINER_NAME}" ls /opt/Adempiere/log/ 2>/dev/null)
if [ -z "$FILES" ]; then
    echo "No log files found inside container."
    exit 0
fi

TIMESTAMP=$(date +"%H%M%S")
CURRENT_FILE=$(docker exec "${ADEMPIERE_ZK_CONTAINER_NAME}" ls -t /opt/Adempiere/log/ 2>/dev/null | head -1)

COPIED=0
DUMPED=0
for FILE in $FILES; do
    DEST="${ADEMPIERE_ZK_LOG_INTERNAL_PATH_ON_HOST}/${FILE}"
    if [ -f "$DEST" ]; then
        if [ "$FILE" = "$CURRENT_FILE" ]; then
            BASENAME="${FILE%.log}"
            DUMP_DEST="${ADEMPIERE_ZK_LOG_INTERNAL_PATH_ON_HOST}/${BASENAME}_dump_${TIMESTAMP}.log"
            docker exec "${ADEMPIERE_ZK_CONTAINER_NAME}" cat "/opt/Adempiere/log/${FILE}" > "$DUMP_DEST"
            DUMPED=$((DUMPED+1))
        fi
    else
        docker exec "${ADEMPIERE_ZK_CONTAINER_NAME}" cat "/opt/Adempiere/log/${FILE}" > "$DEST"
        COPIED=$((COPIED+1))
    fi
done

echo "ZK internal log copied to ${ADEMPIERE_ZK_LOG_INTERNAL_PATH_ON_HOST} (new: ${COPIED}, dumped with timestamp: ${DUMPED})"
ls -lh "${ADEMPIERE_ZK_LOG_INTERNAL_PATH_ON_HOST}"
