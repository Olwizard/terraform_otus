terraform {
  required_providers {
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2.4"
    }
  }
}

provider "null" {}

# Ресурс для настройки Docker Compose на удаленном сервере
resource "null_resource" "setup_docker_compose" {
  connection {
    type        = "ssh"
    host        = "192.168.30.170" # IP-адрес сервера
    user        = "wizardol"     # Пользователь для подключения
    private_key = file("/home/wizardol/.ssh/vpn_wizard_priv") # Путь к приватному ключу SSH
  }

    # Создание директории перед копированием файла
  provisioner "remote-exec" {
    inline = [
      "mkdir -p /home/wizardol/ml_airflow/dags",
      "mkdir -p /home/wizardol/ml_airflow/data", # Создаем директорию, если она не существует
      "mkdir -p /home/wizardol/ml_airflow/dockerfiles/fast_api", # Создаем директорию dockerfiles
      "mkdir -p /home/wizardol/ml_airflow/dockerfiles/airflow", # Создаем директорию dockerfiles
      "mkdir -p /home/wizardol/ml_airflow/dockerfiles/mlflow" 
    ]
  }

  # Копирование файла .env на удаленный сервер
  provisioner "file" {
    source      = "${path.module}/.env" # Локальный путь к файлу .env
    destination = "/home/wizardol/ml_airflow/.env" # Путь на удаленном сервере
  }

  # Копирование содержимого папки docckerfiles на удаленный сервер
  provisioner "file" {
    source      = "${path.module}/dockerfiles/mlflow/" # Локальный путь к папке dockerfiles
    destination = "/home/wizardol/ml_airflow/dockerfiles/mlflow/" # Путь на удаленном сервере
  }

  # Копирование содержимого папки docckerfiles на удаленный сервер
  provisioner "file" {
    source      = "${path.module}/dockerfiles/fast_api/" # Локальный путь к папке dockerfiles
    destination = "/home/wizardol/ml_airflow/dockerfiles/fast_api/" # Путь на удаленном сервере
  }

    # Копирование содержимого папки docckerfiles на удаленный сервер
  provisioner "file" {
    source      = "${path.module}/dockerfiles/airflow/" # Локальный путь к папке dockerfiles
    destination = "/home/wizardol/ml_airflow/dockerfiles/airflow/" # Путь на удаленном сервере
  }


#  provisioner "remote-exec" {
#    inline = [
#    "echo 'Checking directory...'",
#    "ls -la /home/wizardol/ml_airflow/dockerfiles",
#    "cat /home/wizardol/ml_airflow/dockerfiles/requirements.txt"
# ]
#  }


  provisioner "remote-exec" {
    script = "setup.sh"
  }

#  provisioner "remote-exec" {
#  inline = [
#    "docker exec airflow_worker bash -c 'apt-get update && apt-get install -y default-jre --fix-missing'"
#  ]
#}

      # Копирование файла test.py на удаленный сервер
  provisioner "file" {
    source      = "${path.module}/scripts/shift_data.py" # Локальный путь к файлу shift_data.py
    destination = "/home/wizardol/ml_airflow/dags/shift_data.py" # Путь на удаленном сервере
  }

        # Копирование файла shift.py на удаленный сервер
  provisioner "file" {
    source      = "${path.module}/scripts/shift.py" # Локальный путь к файлу shift.py
    destination = "/home/wizardol/ml_airflow/dags/shift.py" # Путь на удаленном сервере
  }

  provisioner "remote-exec" {
    inline = [
      "chmod +x /home/wizardol/ml_airflow/dags/shift_data.py"
    ]
  }  

  provisioner "remote-exec" {
    script = "copy_s3_to_minio.sh"
  }

  # Инициализация базы данных Airflow
  #provisioner "remote-exec" {
  #  inline = [
  #    "/home/wizardol/ml_airflow/wait-for-it.sh 172.32.0.7:5432 --timeout=60",
  #    "docker exec airflow_webserver airflow db migrate",
  #    "docker exec airflow_webserver airflow users create --username admin --password admin --firstname Admin --lastname User --role Admin --email admin@example.com"
  #  ]
  #}
}