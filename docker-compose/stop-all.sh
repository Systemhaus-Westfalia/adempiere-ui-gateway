#!/bin/bash

# Script to stop all services started with the Docker Compose file.
# The services were called with this Docker Compose file via script "start-all.sh".

DOCKER_COMPOSE_FILE=docker-compose.yml

echo "All services started with the Docker Compose file \"$DOCKER_COMPOSE_FILE\" will be stopped!"
# Export Docker logs before shutdown
if [ -f .env ]; then
    source .env
    TODAY=$(date +%Y-%m-%d)
    echo "Exporting Docker logs for $TODAY..."

    export_docker_log() {
        local CONTAINER="$1"
        local LOG_DIR="$2"
        local SINCE_FILE="${LOG_DIR}/.last_export"
        if docker ps --format "{{.Names}}" | grep -q "^${CONTAINER}$"; then
            mkdir -p "${LOG_DIR}"
            local SINCE
            if [ -f "${SINCE_FILE}" ]; then
                SINCE=$(cat "${SINCE_FILE}")
            else
                SINCE="${TODAY}T00:00:00"
            fi
            local N=0
            while [ -f "${LOG_DIR}/${TODAY}_${N}.log" ]; do N=$((N+1)); done
            docker logs "${CONTAINER}" --since "${SINCE}" > "${LOG_DIR}/${TODAY}_${N}.log" 2>&1
            date +%Y-%m-%dT%H:%M:%S > "${SINCE_FILE}"
            echo "Exported ${CONTAINER} log to ${LOG_DIR}/${TODAY}_${N}.log (since ${SINCE})"
        else
            echo "${CONTAINER} not running — skipping log export"
        fi
    }

    export_docker_log "${ADEMPIERE_ZK_CONTAINER_NAME}"        "${ADEMPIERE_ZK_LOG_DOCKER_PATH_ON_HOST}"
    export_docker_log "${ADEMPIERE_PROCESSOR_CONTAINER_NAME}" "${ADEMPIERE_PROCESSOR_LOG_DOCKER_PATH_ON_HOST}"


    if [ -n "${LOG_RETENTION_DAYS}" ] && [ -d "${POSTGRES_CONTEXT_PATH_ON_HOST}/logs" ]; then
        echo "Removing log files older than ${LOG_RETENTION_DAYS} days..."
        find "${POSTGRES_CONTEXT_PATH_ON_HOST}/logs" -name "*.log" -mtime "+${LOG_RETENTION_DAYS}" -delete
    fi
fi

docker compose -f $DOCKER_COMPOSE_FILE down

# Clean up .env to ensure fresh generation on next start
if [ -f .env ]; then
    echo 'Removing .env file to ensure fresh configuration on next start'
    rm -f .env
fi
