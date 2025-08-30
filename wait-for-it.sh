#!/bin/bash

# wait-for-it.sh
# Этот скрипт ожидает, пока хост:порт станет доступным.
#
# Использование:
#   ./wait-for-it.sh host:port [--timeout=<seconds>] [--strict] [-- command args]
#   --timeout=<seconds>: Максимальное время ожидания в секундах (по умолчанию: бесконечно).
#   --strict: Если указано, завершится с ошибкой, если хост:порт недоступен по истечении времени ожидания.
#   -- command args: Команда, которая будет выполнена после успешного подключения.

set -e

# Функция для вывода сообщений
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') [wait-for-it] $*"
}

# Разбор аргументов
TIMEOUT=0
STRICT=0
COMMAND=""
HOST_PORT=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --timeout=*)
            TIMEOUT="${1#*=}"
            shift
            ;;
        --strict)
            STRICT=1
            shift
            ;;
        --)
            shift
            COMMAND="$@"
            break
            ;;
        *)
            if [[ -z "$HOST_PORT" ]]; then
                HOST_PORT="$1"
            else
                log "Неизвестный аргумент: $1"
                exit 1
            fi
            shift
            ;;
    esac
done

if [[ -z "$HOST_PORT" ]]; then
    log "Ошибка: Не указан хост:порт."
    exit 1
fi

# Разделение хоста и порта
HOST="$(echo "$HOST_PORT" | cut -d':' -f1)"
PORT="$(echo "$HOST_PORT" | cut -d':' -f2)"

if [[ -z "$PORT" ]]; then
    log "Ошибка: Порт не указан. Формат должен быть 'хост:порт'."
    exit 1
fi

log "Ожидание доступности $HOST:$PORT..."

# Проверка доступности хоста:порта
WAIT_TIME=0
until nc -z "$HOST" "$PORT"; do
    if [[ "$TIMEOUT" -ne 0 && "$WAIT_TIME" -ge "$TIMEOUT" ]]; then
        log "Таймаут: $HOST:$PORT недоступен после $TIMEOUT секунд."
        if [[ "$STRICT" -eq 1 ]]; then
            exit 1
        fi
        break
    fi
    sleep 1
    WAIT_TIME=$((WAIT_TIME + 1))
done

if nc -z "$HOST" "$PORT"; then
    log "$HOST:$PORT доступен!"
else
    log "$HOST:$PORT все еще недоступен."
    exit 1
fi

# Выполнение команды, если она указана
if [[ -n "$COMMAND" ]]; then
    log "Выполнение команды: $COMMAND"
    exec $COMMAND
fi