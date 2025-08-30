import os
from dotenv import load_dotenv
from minio import Minio
from minio.error import S3Error
import pandas as pd

import matplotlib.pyplot as plt
import seaborn as sns

import boto3
from botocore.exceptions import NoCredentialsError, ClientError

# Загрузка переменных окружения из файла .env
load_dotenv(dotenv_path='../.env')

from pyspark.sql import SparkSession
from pyspark.sql.types import StructType, StructField, IntegerType, FloatType, TimestampType, StringType
from pyspark.sql import functions as f
from pyspark.sql.functions import to_date, col, when

from scipy.stats import ks_2samp

def spark_sd():
    # === Настройки для MinIO ===
    # MINIO_ACCESS_KEY = os.getenv("MINIO_ACCESS_KEY")
    # MINIO_SECRET_KEY = os.getenv("MINIO_SECRET_KEY")
    # MINIO_ENDPOINT_URL = os.getenv("MINIO_ENDPOINT_URL")  # API MinIO
    # MINIO_BUCKET_NAME = os.getenv("MINIO_BUCKET_NAME")  # Бакет в MinIO
    # MINIO_FILE_KEY = os.getenv("MINIO_FILE_KEY")  # Имя файла в MinIO
    
        # === Настройки для MinIO ===
    MINIO_ACCESS_KEY = "cyberstore"
    MINIO_SECRET_KEY = "326159487cyber"
    MINIO_ENDPOINT_URL = "172.32.0.6:9007"  # API MinIO
    MINIO_BUCKET_NAME = "data"  # Бакет в MinIO
    MINIO_FILE_KEY = "2022-11-04.csv"  # Имя файла в MinIO

    minio_client = Minio(
        endpoint=MINIO_ENDPOINT_URL,  # Внутренний адрес MinIO
        access_key=MINIO_ACCESS_KEY,
        secret_key=MINIO_SECRET_KEY,
        secure=False  # Используем HTTP внутри сети
    )

    # Параметры загрузки файла
    bucket_name = "spark-data"  # Имя бакета

    def save_minio(bucket_name, object_name, file_path):
        try:
            # Проверка существования бакета
            if not minio_client.bucket_exists(bucket_name):
                minio_client.make_bucket(bucket_name)
                print(f"Бакет '{bucket_name}' создан.")

            # Загрузка файла в MinIO
            minio_client.fput_object(bucket_name, object_name, file_path)
            print(f"Файл '{file_path}' успешно загружен в MinIO: {bucket_name}/{object_name}")

        except S3Error as e:
            print(f"Ошибка при работе с MinIO: {e}")
   
    def download_file_from_minio():
        try:
            bucket_name = MINIO_BUCKET_NAME
            object_name = MINIO_FILE_KEY
            local_file_path = "/opt/airflow/data/temp_file_1.csv"

            # Создаем директорию для локального файла, если она не существует
            os.makedirs(os.path.dirname(local_file_path), exist_ok=True)

            # Скачиваем файл
            print(f"Скачивание файла '{object_name}' из бакета '{bucket_name}'...")
            minio_client.fget_object(bucket_name, object_name, local_file_path)
            print(f"Файл успешно сохранен локально: {local_file_path}")

        except S3Error as e:
            print(f"Ошибка MinIO: {e}")
        except Exception as e:
            print(f"Неожиданная ошибка: {e}")  
    
    # download_file_from_minio()    

    # spark = SparkSession.builder \
    #     .master("local[*]") \
    #     .appName("Spark ML Research") \
    #     .config("spark.driver.memory", "32g") \
    #     .config("spark.executor.memory", "32g") \
    #     .config("spark.jars", "/opt/spark/jars/hadoop-aws-3.3.1.jar,/opt/spark/jars/aws-java-sdk-bundle-1.12.569.jar") \
    #     .config("spark.hadoop.fs.s3a.endpoint", MINIO_ENDPOINT_URL) \
    #     .config("spark.hadoop.fs.s3a.access.key", MINIO_ACCESS_KEY) \
    #     .config("spark.hadoop.fs.s3a.secret.key", MINIO_SECRET_KEY) \
    #     .config("spark.hadoop.fs.s3a.path.style.access", "true") \
    #     .config("spark.hadoop.fs.s3a.impl", "org.apache.hadoop.fs.s3a.S3AFileSystem") \
    #     .getOrCreate()

    spark = SparkSession.builder \
        .master("local[*]") \
        .appName("Spark ML Research") \
        .config("spark.driver.memory", "32g") \
        .config("spark.executor.memory", "32g") \
        .config("spark.hadoop.fs.s3a.impl", "org.apache.hadoop.fs.s3a.S3AFileSystem") \
        .config("spark.hadoop.fs.s3a.endpoint", MINIO_ENDPOINT_URL) \
        .config("spark.hadoop.fs.s3a.access.key", MINIO_ACCESS_KEY) \
        .config("spark.hadoop.fs.s3a.secret.key", MINIO_SECRET_KEY) \
        .config("spark.hadoop.fs.s3a.path.style.access", "true") \
        .config("spark.hadoop.fs.s3a.connection.ssl.enabled", "true") \
        .getOrCreate()

        
    # Определение схемы
    schema = StructType([
        StructField("tranaction_id", IntegerType(), True),
        StructField("tx_datetime", TimestampType(), True),
        StructField("customer_id", IntegerType(), True),
        StructField("terminal_id", IntegerType(), True),
        StructField("tx_amount", FloatType(), True),
        StructField("tx_time_seconds", IntegerType(), True),
        StructField("tx_time_days", IntegerType(), True),
        StructField("tx_fraud", IntegerType(), True),
        StructField("tx_fraud_scenario", IntegerType(), True)
    ])

    
    # Первая строка не является заголовком
    # Отключаем автоматическое определение схемы
    raw = spark\
        .read\
        .option("header", "false")\
        .option("inferSchema", "false")\
        .csv("/opt/airflow/data/temp_file.csv", sep=',', schema=schema)

    # Чтение файла из MinIO
    # raw = spark.read \
    #     .option("header", "false") \
    #     .option("inferSchema", "false") \
    #     .option("sep", ",") \
    #     .schema(schema) \
    #     .csv(f"s3a://{MINIO_BUCKET_NAME}/2022-11-04.csv")

    # # Абсолютный путь к файлу
    # file_path = "/opt/airflow/data/temp_file.csv"
    # print(f"Чтение файла из: {file_path}")

    # # Чтение данных
    # raw = spark.read \
    #     .option("header", "false") \
    #     .option("inferSchema", "false") \
    #     .csv(file_path, sep=',', schema=schema)
        
        
    # Удаление строк, где все значения равны NULL
    filtered_data = raw.filter(
        raw.tranaction_id.isNotNull() |  # Проверяем, что tranaction_id не NULLP
        raw.tx_datetime.isNotNull() |    # Проверяем, что tx_datetime не NULL
        raw.customer_id.isNotNull() |    # Проверяем, что customer_id не NULL
        raw.terminal_id.isNotNull() |    # Проверяем, что terminal_id не NULL
        raw.tx_amount.isNotNull() |      # Проверяем, что tx_amount не NULL
        raw.tx_time_seconds.isNotNull() |# Проверяем, что tx_time_seconds не NULL
        raw.tx_time_days.isNotNull() |   # Проверяем, что tx_time_days не NULL
        raw.tx_fraud.isNotNull() |       # Проверяем, что tx_fraud не NULL
        raw.tx_fraud_scenario.isNotNull()# Проверяем, что tx_fraud_scenario не NULL
    )

    print("Удаление строк с пропусками и дубликатов")
    final_data = (
        filtered_data
        .dropna()  # Удаление строк с пропусками
        .dropDuplicates()  # Удаление дубликатов
    )

    print("Выбор числового столбца для анализа")
    numeric_column = "tx_amount"
    # Выборка 10% данных
    sampled_data = final_data.sample(fraction=0.2, seed=42)

    # Преобразование в Pandas DataFrame
    pandas_df = sampled_data.select(numeric_column).toPandas()

    # Построение boxplot
    plt.figure(figsize=(8, 6))
    sns.boxplot(data=pandas_df, y=numeric_column)
    plt.title(f"Boxplot для столбца {numeric_column} (выборка)")
    plt.ylabel(numeric_column)
    # Сохранение графика в локальный файл
    local_file_path = "boxplot_tx_amount.png"
    plt.savefig(local_file_path, dpi=300, bbox_inches='tight')


    object_name = "graphs/boxplot_tx_amount.png"  # Путь внутри бакета
    file_path = local_file_path  # Локальный путь к файлу

    save_minio(bucket_name, object_name, file_path)
        
    print("Преобразование столбца timestamp в дату без времени")
    final_data_dt = final_data.withColumn("date", to_date(col("tx_datetime")))

    print("Группировка данных по датам")
    grouped_data = final_data_dt.groupBy("date").agg({"tx_amount": "collect_list"})

    print("Сортировка данных по временной метке")
    sorted_data = final_data.orderBy(col("tx_datetime"))

    print("Разделение на две части")
    historical_data = sorted_data.limit(sorted_data.count() // 2)
    current_data = sorted_data.subtract(historical_data)

    def ks_test(column):
        historical_values = historical_data.select(column).rdd.flatMap(lambda x: x).collect()
        current_values = current_data.select(column).rdd.flatMap(lambda x: x).collect()
        statistic, p_value = ks_2samp(historical_values, current_values)
        return statistic, p_value

    statistic, p_value = ks_test('tx_amount')
    print(f"Column: tx_amount, KS Statistic: {statistic}, P-value: {p_value}")

    def plot_histogram(df, column, bins=10):
        histogram = df.select(column).rdd.flatMap(lambda x: x).histogram(bins)
        return histogram

    # Пример использования
    historical_hist = plot_histogram(historical_data, "tx_amount")
    current_hist = plot_histogram(current_data, "tx_amount")

    # Выберите колонку для построения гистограммы
    column_name = 'tx_amount'

    # Построение гистограммы
    plt.figure(figsize=(10, 6))
    sns.barplot(historical_hist[0], color='green')
    sns.barplot(current_hist[0], color='yellow', alpha=0.6)

    # Отображение графика
    plt.grid(axis='y', linestyle='--', alpha=0.7)

    # Сохранение графика в локальный файл
    local_file_path = "historical_his.png"
    plt.savefig(local_file_path, dpi=300, bbox_inches='tight')

    # Параметры загрузки файла
    object_name = "graphs/historical_his.png"  # Путь внутри бакета
    file_path = local_file_path  # Локальный путь к файлу

    save_minio(bucket_name, object_name, file_path)
        
    # Построение линейного графика
    plt.figure(figsize=(10, 6))
    plt.plot(historical_hist[0], color='green', label='Historical Data', alpha=0.7)
    plt.plot(current_hist[0], color='red', label='Current Data', alpha=0.7)

    # Добавление заголовков и меток
    plt.title('Линейный график значений', fontsize=16)
    plt.xlabel('Индекс', fontsize=14)
    plt.ylabel('Значения', fontsize=14)

    # Добавление легенды
    plt.legend(fontsize=12)

    # Отображение графика
    plt.grid(axis='y', linestyle='--', alpha=0.7)

    # Сохранение графика в локальный файл
    local_file_path = "historical_line.png"
    plt.savefig(local_file_path, dpi=300, bbox_inches='tight')

    # Параметры загрузки файла
    object_name = "graphs/historical_line.png"  # Путь внутри бакета
    file_path = local_file_path  # Локальный путь к файлу

    save_minio(bucket_name, object_name, file_path)