import os
from dotenv import load_dotenv
import boto3
from botocore.client import Config

# Загрузка переменных окружения из файла .env
load_dotenv()

# === Настройки для Yandex Object Storage ===
YANDEX_ACCESS_KEY = os.getenv("YANDEX_AWS_ACCESS_KEY_ID")
YANDEX_SECRET_KEY = os.getenv("YANDEX_AWS_SECRET_ACCESS_KEY")
YANDEX_REGION = os.getenv("YANDEX_AWS_REGION", "ru-central1")
YANDEX_ENDPOINT_URL = os.getenv("YANDEX_AWS_ENDPOINT_URL", "https://storage.yandexcloud.net") 
YANDEX_BUCKET_NAME = os.getenv("YANDEX_AWS_BUCKET_NAME", "otus-mlops-source-data")
YANDEX_FILE_KEY = os.getenv("YANDEX_AWS_FILE_KEY", "data.csv")  # Имя файла в Yandex S3

# === Настройки для MinIO ===
MINIO_ACCESS_KEY = os.getenv("MINIO_ROOT_USER", "minioadmin")
MINIO_SECRET_KEY = os.getenv("MINIO_ROOT_PASSWORD", "minioadmin")
MINIO_ENDPOINT_URL = os.getenv("MINIO_ENDPOINT_URL", "http://localhost:9000")  # API MinIO
MINIO_BUCKET_NAME = os.getenv("MINIO_BUCKET_NAME")  # Бакет в MinIO
MINIO_FILE_KEY = os.getenv("MINIO_FILE_KEY", "uploaded_data.csv")  # Имя файла в MinIO

# Локальный путь для временного хранения файла
LOCAL_FILE_PATH = "./temp_file.csv"

# Проверка наличия обязательных переменных
if not all([YANDEX_ACCESS_KEY, YANDEX_SECRET_KEY, YANDEX_REGION, MINIO_ACCESS_KEY, MINIO_SECRET_KEY, MINIO_BUCKET_NAME]):
    raise ValueError("Ошибка: Необходимо задать все обязательные переменные в файле .env.")

# === Создание клиентов S3 ===
# Клиент для Yandex Object Storage
yandex_s3_client = boto3.client(
    's3',
    endpoint_url=YANDEX_ENDPOINT_URL,
    aws_access_key_id=YANDEX_ACCESS_KEY,
    aws_secret_access_key=YANDEX_SECRET_KEY,
    region_name=YANDEX_REGION,
    config=Config(signature_version='s3v4')
)

# Клиент для MinIO
minio_s3_client = boto3.client(
    's3',
    endpoint_url=MINIO_ENDPOINT_URL,
    aws_access_key_id=MINIO_ACCESS_KEY,
    aws_secret_access_key=MINIO_SECRET_KEY,
    config=Config(signature_version='s3v4')
)

# === Шаг 1: Скачивание файла из Yandex S3 ===
try:
    print(f"Скачивание файла {YANDEX_FILE_KEY} из Yandex S3...")
    yandex_s3_client.download_file(YANDEX_BUCKET_NAME, YANDEX_FILE_KEY, LOCAL_FILE_PATH)
    print(f"Файл успешно скачан в {LOCAL_FILE_PATH}.")
except Exception as e:
    print(f"Ошибка при скачивании файла из Yandex S3: {e}")
    exit(1)

# === Шаг 2: Загрузка файла в MinIO ===
try:
    print(f"Загрузка файла {LOCAL_FILE_PATH} в MinIO бакет {MINIO_BUCKET_NAME} как {MINIO_FILE_KEY}...")
    minio_s3_client.upload_file(LOCAL_FILE_PATH, MINIO_BUCKET_NAME, MINIO_FILE_KEY)
    print(f"Файл успешно загружен в MinIO бакет {MINIO_BUCKET_NAME} как {MINIO_FILE_KEY}.")
except Exception as e:
    print(f"Ошибка при загрузке файла в MinIO: {e}")
    exit(1)

# === Очистка: Удаление временного файла ===
try:
    os.remove(LOCAL_FILE_PATH)
    print(f"Временный файл {LOCAL_FILE_PATH} удален.")
except Exception as e:
    print(f"Ошибка при удалении временного файла: {e}")