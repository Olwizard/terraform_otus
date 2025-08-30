# Базовый образ Airflow
FROM apache/airflow:2.8.1-python3.9 AS base
# ARG HADOOP_VERSION=3.3.0
# ARG AWS_SDK_VERSION=1.11.375

# Создаем новую ступень для установки зависимостей
FROM debian:bullseye AS builder
ARG HADOOP_VERSION=3.3.0
ARG AWS_SDK_VERSION=1.11.375

# Устанавливаем зависимости
USER root
RUN apt-get update && \
    apt-get install -y wget chrony openjdk-17-jre-headless --no-install-recommends && \
    apt-get autoremove -yqq --purge && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* && \
    test -f /etc/java-17-openjdk/security/java.security || (echo "java.security file not found" && exit 1)

# Проверяем, что файл существует
RUN test -f /usr/sbin/chronyd || (echo "/usr/sbin/chronyd not found" && exit 1)

# Скачивание и установка Spark
ARG SPARK_VERSION=4.0.0
RUN wget https://archive.apache.org/dist/spark/spark-${SPARK_VERSION}/spark-${SPARK_VERSION}-bin-hadoop3.tgz \
    -P /tmp/ && \
    tar -xzf /tmp/spark-${SPARK_VERSION}-bin-hadoop3.tgz -C /opt/ && \
    ln -s /opt/spark-${SPARK_VERSION}-bin-hadoop3 /opt/spark && \
    rm -rf /tmp/spark-${SPARK_VERSION}-bin-hadoop3.tgz

RUN echo "Downloading Hadoop AWS JAR for version: ${HADOOP_VERSION}"

# Скачивание hadoop-aws

RUN wget https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-aws/${HADOOP_VERSION}/hadoop-aws-${HADOOP_VERSION}.jar \
    -P /opt/spark/jars/
# Скачивание aws-java-sdk-bundle
RUN wget https://repo1.maven.org/maven2/com/amazonaws/aws-java-sdk-bundle/${AWS_SDK_VERSION}/aws-java-sdk-bundle-${AWS_SDK_VERSION}.jar \
    -P /opt/spark/jars/


RUN test -f /opt/spark/jars/hadoop-aws-${HADOOP_VERSION}.jar || (echo "hadoop-aws not found" && exit 1)
RUN test -f /opt/spark/jars/aws-java-sdk-bundle-${AWS_SDK_VERSION}.jar || (echo "aws-java-sdk-bundle not found" && exit 1)

# Копируем установленные зависимости в базовый образ
FROM base

# Копируем зависимости
COPY --from=builder /usr/sbin/chronyd /usr/sbin/chronyd
COPY --from=builder /etc/chrony/chrony.conf /etc/chrony/chrony.conf
COPY --from=builder /opt/spark /opt/spark
COPY --from=builder /usr/lib/jvm/java-17-openjdk-amd64 /usr/lib/jvm/java-17-openjdk-amd64
COPY --from=builder /etc/java-17-openjdk/security/java.security /usr/lib/jvm/java-17-openjdk-amd64/conf/security/java.security

# Переключаемся на root для изменения прав доступа
USER root
# Настройка переменных окружения
ENV SPARK_HOME=/opt/spark
ENV PATH=$SPARK_HOME/bin:$PATH
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
ENV PATH=$JAVA_HOME/bin:$PATH

RUN cat /etc/group | grep airflow || (echo "Group 'airflow' not found" && exit 1)
RUN id airflow || (echo "User 'airflow' not found" && exit 1)

# Создаем группу airflow, если она отсутствует
RUN groupadd -g 50000 airflow || true
# RUN usermod -g airflow airflow || true

# Проверяем, что директория существует
RUN mkdir -p /opt/spark/jars/ && chmod 777 /opt/spark/jars/
# Изменяем владельца файлов
RUN chown -R airflow:airflow $SPARK_HOME/jars/

# Переключаемся обратно на пользователя airflow
USER airflow

# Копируем requirements.txt в образ
COPY requirements.txt /opt/airflow/requirements.txt

# Устанавливаем зависимости
RUN pip install --upgrade pip && \
    pip install --no-cache-dir -r /opt/airflow/requirements.txt