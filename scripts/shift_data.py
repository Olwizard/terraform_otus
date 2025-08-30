from airflow import DAG
from airflow.operators.python import PythonOperator
from datetime import datetime
import sys

# Добавляем путь к папке scripts в PYTHONPATH
sys.path.append("/opt/airflow/dags")

# Импортируем функцию из внешнего файла
from shift import spark_sd

# Определение DAG
with DAG(
    dag_id="shift_data",  # Уникальное имя DAG
    start_date=datetime(2025, 8, 14),  # Дата начала выполнения
    schedule_interval="@daily",  # Интервал выполнения (ежедневно)
    catchup=False,  # Не выполнять пропущенные интервалы
) as dag:
    # Определение задачи
    task = PythonOperator(
        task_id="shift_data_t",
        python_callable=spark_sd,
    )

    # Порядок выполнения задач
    # task