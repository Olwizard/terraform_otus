
# Базовый образ Airflow
FROM apache/airflow:2.8.1-python3.9 AS base

# Создаем новую ступень для установки зависимостей
FROM debian:bullseye-slim AS builder

# Устанавливаем зависимости
USER root
# Устанавливаем chrony вместо ntp
RUN apt-get update && \
    apt-get install -y chrony && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Проверяем, что файл существует
RUN test -f /usr/sbin/chronyd || (echo "/usr/sbin/chronyd not found" && exit 1)

# Копируем установленные зависимости в базовый образ
FROM base
COPY --from=builder /usr/sbin/chronyd /usr/sbin/chronyd
COPY --from=builder /etc/chrony/chrony.conf /etc/chrony/chrony.conf

# Переключаемся обратно на пользователя airflow
USER airflow

# Копируем requirements.txt в образ
COPY requirements.txt /opt/airflow/requirements.txt

# Устанавливаем зависимости
# Обновляем pip и устанавливаем зависимости
RUN pip install --upgrade pip && \
    pip install --no-cache-dir -r /opt/airflow/requirements.txt