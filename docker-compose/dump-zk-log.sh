#!/bin/bash
# Copies current ZK internal log files to the persistent host directory.
# Reads all paths and the container name from .env — no manual input needed.
# Files already present on the host (via volume mount) are skipped.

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

COPIED=0
SKIPPED=0
for FILE in $FILES; do
    DEST="${ADEMPIERE_ZK_LOG_INTERNAL_PATH_ON_HOST}/${FILE}"
    if [ -f "$DEST" ]; then
        SKIPPED=$((SKIPPED+1))
    else
        docker exec "${ADEMPIERE_ZK_CONTAINER_NAME}" cat "/opt/Adempiere/log/${FILE}"             > "$DEST"
        COPIED=$((COPIED+1))
    fi
done

echo "ZK internal log copied to ${ADEMPIERE_ZK_LOG_INTERNAL_PATH_ON_HOST} (copied: ${COPIED}, already present: ${SKIPPED})"
ls -lh "${ADEMPIERE_ZK_LOG_INTERNAL_PATH_ON_HOST}"
