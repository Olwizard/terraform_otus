# FROM tiangolo/uvicorn-gunicorn-fastapi:python3.9
# # Установка системных пакетов
# RUN apt-get update && \
#     apt-get install -y \
#         openjdk-11-jdk \
#         nano \
#         curl \
#         net-tools \
#         procps \
#         iputils-ping &&\
#     apt-get clean && \
#     rm -rf /var/lib/apt/lists/*

# # Копирование requirements.txt
# COPY requirements.txt .

# # Установка Python-пакетов
# RUN pip install --upgrade pip

# RUN pip install --no-cache-dir -r requirements.txt

FROM tiangolo/uvicorn-gunicorn-fastapi:python3.9

# Установка системных пакетов
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        default-jdk \
        nano \
        curl \
        net-tools \
        procps \
        iputils-ping && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Копирование requirements.txt
COPY requirements.txt .

# RUN ln -sf /usr/bin/python3.9 /usr/bin/python && \
#     ln -sf /usr/bin/pip3.9 /usr/bin/pip

# Установка Python-пакетов
RUN pip install --upgrade pip && \
    pip install --no-cache-dir -r requirements.txt