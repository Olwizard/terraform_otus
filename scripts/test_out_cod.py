from airflow import DAG
from airflow.operators.python import PythonOperator
from datetime import datetime
import sys

# Добавляем путь к папке scripts в PYTHONPATH
sys.path.append("/opt/airflow/dags")

# Импортируем функцию из внешнего файла
from print_test import print_hello

# Определение DAG
with DAG(
    dag_id="out_cod",  # Уникальное имя DAG
    start_date=datetime(2023, 1, 1),  # Дата начала выполнения
    schedule_interval="@daily",  # Интервал выполнения (ежедневно)
    catchup=False,  # Не выполнять пропущенные интервалы
) as dag:
    # Определение задачи
    task = PythonOperator(
        task_id="print_hello_task",
        python_callable=print_hello,
    )

    # Порядок выполнения задач
    task