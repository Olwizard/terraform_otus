#!/bin/bash

# === Загрузка переменных окружения из файла .env ===
ENV_FILE="/home/wizardol/ml_airflow/.env"
if [ -f "$ENV_FILE" ]; then
  echo "Файл $ENV_FILE найден."
  cat "$ENV_FILE"
  export $(grep -v '^#' "$ENV_FILE" | xargs)
  echo "Файл $ENV_FILE загружен."
else
  echo "Ошибка: Файл $ENV_FILE не найден."
  exit 1
fi

# Проверка загруженных переменных
echo "MINIO_ENDPOINT_URL=${MINIO_ENDPOINT_URL}"
echo "MINIO_ACCESS_KEY=${MINIO_ACCESS_KEY}"
echo "MINIO_SECRET_KEY=${MINIO_SECRET_KEY}"

mkdir -p ~/ml_airflow && cd ~/ml_airflow
cat <<EOF > docker-compose.yml

services:
  fastapi_terra:
    build:
      context: /home/wizardol/ml_airflow/dockerfiles/fast_api
      dockerfile: Dockerfile
    container_name: fastapi_terra
    ports:
      - "8445:80"
    environment:
      - DATABASE_URL=postgresql://postgres:password@db:5432/appdb
      - MINIO_ENDPOINT=${MINIO_ENDPOINT_URL}
      - MINIO_ACCESS_KEY=${MINIO_ACCESS_KEY}
      - MINIO_SECRET_KEY=${MINIO_SECRET_KEY}
      - MINIO_SECURE="False"         # Внутри Docker-сети используем HTTP
    networks:
      internal:
        ipv4_address: 172.32.0.4
    # depends_on:
    #   - db
    volumes:
      - /home/wizardol/ml_airflow:/app/ml_airflow  # Монтируем папку ml_airflow в контейнер

  postgres-terra:
    image: postgres:16
    container_name: postgres-terra
    environment:
      - POSTGRES_USER=${POSTGRES_USER}
      - POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
      - POSTGRES_DB=${POSTGRES_DB}
    networks:
      internal:
        ipv4_address: 172.32.0.5

  minio:
    image: minio/minio
    container_name: minio_terra
    restart: always
    command: server /data --address ":9007" --console-address ":9008"
    environment:
      MINIO_ROOT_USER: ${MINIO_ACCESS_KEY}
      MINIO_ROOT_PASSWORD: ${MINIO_SECRET_KEY}
    volumes:
      - /home/wizardol/ml_airflow/data:/data
    networks:
      internal:
         ipv4_address: 172.32.0.6

  # Добавление Airflow
  airflow-postgres:
    image: postgres:16
    container_name: airflow-postgres
    # expose:
    #   - "5433"
    environment:
      - POSTGRES_USER=${AIR_POSTGRES_USER}
      - POSTGRES_PASSWORD=${AIR_POSTGRES_PASSWORD}
      - POSTGRES_DB=${AIR_POSTGRES_DB}
      # - AIRFLOW__WEBSERVER__SECRET_KEY=${AIRFLOW__WEBSERVER__SECRET_KEY}
    volumes:
      - /home/wizardol/ml_airflow/data/airflow-postgres-db-volume:/var/lib/postgresql/data
    networks:
      internal:
        ipv4_address: 172.32.0.7

  airflow-redis:
    image: redis:latest
    container_name: airflow_redis
    networks:
      internal:
        ipv4_address: 172.32.0.8

  airflow-webserver:
    # image: apache/airflow:2.8.1-python3.9
    build:
      context: /home/wizardol/ml_airflow/dockerfiles/airflow
      dockerfile: Dockerfile
    container_name: airflow_webserver
    mem_limit: "6g"
    entrypoint: >
      bash -c "
      airflow db migrate &&
      airflow users create \
        --username ${AIRFLOW_ADMIN_USER} \
        --password ${AIRFLOW_ADMIN_PASSWORD} \
        --firstname ${AIRFLOW_ADMIN_FIRSTNAME} \
        --lastname ${AIRFLOW_ADMIN_LASTNAME} \
        --role Admin \
        --email ${AIRFLOW_ADMIN_EMAIL} ||
      echo 'User already exists' &&
      airflow webserver
      "
    environment:
      - AIRFLOW__CORE__EXECUTOR=CeleryExecutor
      - AIRFLOW__DATABASE__SQL_ALCHEMY_CONN=postgresql+psycopg2://${AIR_POSTGRES_USER}:${AIR_POSTGRES_PASSWORD}@airflow-postgres:5432/${AIR_POSTGRES_DB}
      - AIRFLOW__CELERY__RESULT_BACKEND=db+postgresql://${AIR_POSTGRES_USER}:${AIR_POSTGRES_PASSWORD}@airflow-postgres:5432/${AIR_POSTGRES_DB}
      - AIRFLOW__CELERY__BROKER_URL=redis://airflow-redis:6379/0
      - AIRFLOW__CORE__LOAD_EXAMPLES=False
      - AIRFLOW__CORE__FERNET_KEY=${AIRFLOW__CORE__FERNET_KEY}
      - AIRFLOW__WEBSERVER__SECRET_KEY=${AIRFLOW__WEBSERVER__SECRET_KEY}
      - AIRFLOW__LOGGING__WORKER_LOG_SERVER_PORT=${WORKER_LOG_SERVER_PORT}
    volumes:
      - /home/wizardol/ml_airflow/dags:/opt/airflow/dags
      - /home/wizardol/ml_airflow/dockerfiles/airflow/requirements.txt:/opt/airflow/requirements.txt
    # ports:
    #   - "8080:8080"
    depends_on:
      - airflow-postgres
      - airflow-redis
    networks:
      internal:
        ipv4_address: 172.32.0.9

  airflow-scheduler:
    # image: apache/airflow:2.8.1-python3.9
    build:
      context: /home/wizardol/ml_airflow/dockerfiles/airflow
      dockerfile: Dockerfile
    container_name: airflow_scheduler
    command: airflow scheduler
    environment:
      - AIRFLOW__CORE__EXECUTOR=CeleryExecutor
      - AIRFLOW__DATABASE__SQL_ALCHEMY_CONN=postgresql+psycopg2://${AIR_POSTGRES_USER}:${AIR_POSTGRES_PASSWORD}@airflow-postgres:5432/${AIR_POSTGRES_DB}
      - AIRFLOW__CELERY__RESULT_BACKEND=db+postgresql://${AIR_POSTGRES_USER}:${AIR_POSTGRES_PASSWORD}@airflow-postgres:5432/${AIR_POSTGRES_DB}
      - AIRFLOW__CELERY__BROKER_URL=redis://airflow-redis:6379/0
      - AIRFLOW__CORE__LOAD_EXAMPLES=False
      - AIRFLOW__CORE__FERNET_KEY=${AIRFLOW__CORE__FERNET_KEY}
      - AIRFLOW__WEBSERVER__SECRET_KEY=${AIRFLOW__WEBSERVER__SECRET_KEY}
      - AIRFLOW__LOGGING__WORKER_LOG_SERVER_PORT=${WORKER_LOG_SERVER_PORT}
    volumes:
      - /home/wizardol/ml_airflow/dags:/opt/airflow/dags
    depends_on:
      - airflow-postgres
      - airflow-redis
    networks:
      internal:
        ipv4_address: 172.32.0.10

  airflow-worker:
    # image: apache/airflow:2.8.1-python3.9
    # user: root
    build:
      context: /home/wizardol/ml_airflow/dockerfiles/airflow/worker
      dockerfile: Dockerfile
    container_name: airflow_worker
    command: airflow celery worker
    environment:
      - AIRFLOW__CORE__EXECUTOR=CeleryExecutor
      - AIRFLOW__DATABASE__SQL_ALCHEMY_CONN=postgresql+psycopg2://${AIR_POSTGRES_USER}:${AIR_POSTGRES_PASSWORD}@airflow-postgres:5432/${AIR_POSTGRES_DB}
      - AIRFLOW__CELERY__RESULT_BACKEND=db+postgresql://${AIR_POSTGRES_USER}:${AIR_POSTGRES_PASSWORD}@airflow-postgres:5432/${AIR_POSTGRES_DB}
      - AIRFLOW__CELERY__BROKER_URL=redis://airflow-redis:6379/0
      - AIRFLOW__CORE__LOAD_EXAMPLES=False
      - AIRFLOW__CORE__FERNET_KEY=${AIRFLOW__CORE__FERNET_KEY}
      - AIRFLOW__WEBSERVER__SECRET_KEY=${AIRFLOW__WEBSERVER__SECRET_KEY}
      - AIRFLOW__LOGGING__WORKER_LOG_SERVER_PORT=${WORKER_LOG_SERVER_PORT}
    volumes:
      - /home/wizardol/ml_airflow/dags:/opt/airflow/dags
      - /home/wizardol/ml_airflow/tmp:/opt/airflow/data
    depends_on:
      - airflow-postgres
      - airflow-redis
    networks:
      internal:
        ipv4_address: 172.32.0.11

  postgres_mlflow:
    image: postgres:16
    container_name: postgres_mlflow
    restart: always
    environment:
      POSTGRES_USER: ${POSTGRES_USER_ML}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD_ML}
      POSTGRES_DB: ${POSTGRES_DB_ML}
      # POSTGRES_PORT_ML: 5433
    expose:
      - "5433"
    volumes:
      - ${POSTGRES_DATA_DIR_ML}:/var/lib/postgresql/data
      - ${BACKUP_DIR_ML}:/backup
    command: postgres -p 5433
    networks:
      internal:
        ipv4_address: 172.32.0.12

  minio_mlflow:
    image: minio/minio
    container_name: minio_mlflow
    restart: always
    command: server /data --address ":9002" --console-address ":9003"
    environment:
      MINIO_ROOT_USER: ${MINIO_ACCESS_KEY_ML}
      MINIO_ROOT_PASSWORD: ${MINIO_SECRET_KEY_ML}
      MINIO_ADDRESS: ":9002"
    volumes:
      - ${MINIO_DATA_DIR_ML}:/data
    networks:
      internal:
         ipv4_address: 172.32.0.13

  mlflow:
    build:
      context: /home/wizardol/ml_airflow/dockerfiles/mlflow
      dockerfile: Dockerfile_mlflow
    # image: ghcr.io/mlflow/mlflow:latest
    container_name: mlflow
    restart: always
    environment:
      AWS_ACCESS_KEY_ID: ${MINIO_ACCESS_KEY_ML}
      AWS_SECRET_ACCESS_KEY: ${MINIO_SECRET_KEY_ML}
      MLFLOW_S3_ENDPOINT_URL: http://172.32.0.13:9002
      MINIO_ROOT_USER: ${MINIO_ACCESS_KEY_ML}
      MINIO_ROOT_PASSWORD: ${MINIO_SECRET_KEY_ML}
      MLFLOW_TRACKING_URI: postgresql://${POSTGRES_USER_ML}:${POSTGRES_PASSWORD_ML}@postgres_mlflow:5433/${POSTGRES_DB_ML}
    volumes:
      - ./data/mlflow_db:/mlflow
    command: mlflow server 
      --backend-store-uri postgresql://${POSTGRES_USER_ML}:${POSTGRES_PASSWORD_ML}@postgres_mlflow:5433/${POSTGRES_DB_ML}
      --host 172.32.0.14
      --port 5000
      --artifacts-destination s3://mlflow
    depends_on:
      - minio_mlflow
      - postgres_mlflow
    networks:
      internal:
         ipv4_address: 172.32.0.14

  adminer:
    image: adminer
    # build: 
    # contex: ./dockerfile_adminer
    # dockerfile: Dockerfile_adminer
    # image: adminer
    # port:
    # 8080:8080
    restart: always
    depends_on:
      - postgres-terra
      - airflow-postgres
      - postgres_mlflow
    networks:
      internal:
         ipv4_address: 172.32.0.15


# volumes:
#   dags:

networks:
  internal:
    driver: bridge
    ipam:
      config:
        - subnet: 172.32.0.0/27
          gateway: 172.32.0.1

EOF
# docker-compose build --no-cache
docker-compose up -d
# docker exec -it airflow_worker bash -c "apt-get update && apt-get install -y default-jre"