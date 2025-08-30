terraform {
  required_providers {
    ssh = {
      source = "loafoe/ssh"
      version = "0.4.0"
    }
  }
}

provider "ssh" {}

resource "null_resource" "setup_docker_compose" {
  connection {
    type        = "ssh"
    host        = "103.74.94.207"
    user        = "cyberops"
    private_key = file("~/.ssh/cyber.rsa")
  }

  provisioner "remote-exec" {
    inline = [
      #"sudo apt-get update -y",
      #"sudo apt-get install -y docker.io docker-compose",
      "mkdir -p ~/fastapi-service && cd ~/fastapi-service",
      "cat <<EOF > docker-compose.yml\n" +
      <<EOF

services:
  fastapi:
    image: tiangolo/uvicorn-gunicorn-fastapi:python3.9
    container_name: fastapi
    ports:
      - "8443:80"
    environment:
      - DATABASE_URL=postgresql://postgres:password@db:5432/appdb
      - MINIO_ENDPOINT=http://minio:9000
      - MINIO_ACCESS_KEY=minioadmin
      - MINIO_SECRET_KEY=minioadmin
    networks:
      - app-network
    depends_on:
      - db
      - minio

  db:
    image: postgres:14
    container_name: postgres
    environment:
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: password
      POSTGRES_DB: appdb
    networks:
      - app-network

  minio:
    image: minio/minio:latest
    container_name: minio
    environment:
      MINIO_ROOT_USER: minioadmin
      MINIO_ROOT_PASSWORD: minioadmin
    command: server /data --console-address ":9001"
    ports:
      - "9001:9001" # Console (локально, не публикуется наружу)
    networks:
      - app-network

networks:
  app-network:
    driver: bridge
EOF
,

    # Запуск контейнеров
    "docker-compose up -d"
      ]
    }
}