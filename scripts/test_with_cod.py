from airflow import DAG
from airflow.operators.python import PythonOperator
from datetime import datetime

def print_hello():
    print("Hello from Airflow!")

# Определение DAG
with DAG(
    dag_id="in_cod",  # Уникальное имя DAG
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