# Crypto-as-a-Playground: Ethereum Node on Kubernetes

Проект по развертыванию Full Node блокчейна Ethereum (Testnet Holesky) в домашнем облаке.
Реализован полный цикл DevOps: от поднятия виртуальных машин до настройки мониторинга в Kubernetes.

## 🏗 Архитектура

* **Infrastructure:** Proxmox VE + Terraform (IaC)
* **Configuration:** Ansible (OS Hardening, Docker, K3s)
* **Orchestration:** K3s (Single Node Kubernetes Cluster)
* **Application:** Geth (Execution Layer) + Lighthouse (Consensus Layer)
* **Observability:** Prometheus + Grafana (via Helm)

---

## 🚀 Инструкция по развертыванию

### 1. Инфраструктура (Terraform)
Перейдите в папку `terraform`.
Создайте файл секретов `credentials.auto.tfvars` на основе примера, указав API Token Proxmox и SSH-ключи.

```bash
# Инициализация и создание ВМ
terraform init
terraform apply
```

Результат: Виртуальная машина с Ubuntu 24.04 создана, IP получен.

### 2. Настройка сервера (Ansible)
Перейдите в папку ansible. Отредактируйте файл hosts.ini, указав IP-адрес новой машины.

#### Этап 1: Подготовка ОС и Сети Плейбук меняет репозитории на зеркала (Yandex) для обхода блокировок, настраивает параметры ядра (sysctl) для блокчейна и устанавливает Docker.

```bash
ansible-playbook -i hosts.ini setup_node.yml
Этап 2: Установка Kubernetes (K3s) Развертывание кластера K3s без Traefik (используем HostNetwork).
```

#### Этап 2: Установка Kubernetes (K3s) Развертывание кластера K3s без Traefik (используем HostNetwork).

```bash
ansible-playbook -i hosts.ini install_k3s.yml
```

### 3. Деплой приложения (Kubernetes)
Все действия выполняются с управляющей машины (Control Node) с настроенным kubectl.

#### Шаг 1: Создание секрета JWT Генерация токена для безопасной связи между Geth и Lighthouse.

```bash
# Генерируем токен
openssl rand -hex 32 | tr -d "\n" > jwt.hex

# Создаем секрет в кластере
kubectl create secret generic jwt-secret --from-file=jwt.hex=./jwt.hex

# Удаляем локальный файл
rm jwt.hex
```

#### Шаг 2: Запуск нод Применение манифестов StatefulSet.

```bash
kubectl apply -f k8s/geth.yaml
kubectl apply -f k8s/lighthouse.yaml
Особенности: Используется hostNetwork: true для обхода ограничений NAT и улучшения пиринга (P2P).
```

### 4. Мониторинг (Observability)
Установка стека мониторинга через Helm Chart kube-prometheus-stack.

Установка Helm Chart:

```bash
helm repo add prometheus-community [https://prometheus-community.github.io/helm-charts](https://prometheus-community.github.io/helm-charts)
helm repo update

helm install monitoring prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --create-namespace \
  --set grafana.service.type=NodePort \
  --set grafana.service.nodePort=30000 \
  --set prometheus.service.type=NodePort \
  --set prometheus.service.nodePort=30090 \
  --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false
```

Связь с приложением: Применение ServiceMonitors для сбора метрик с портов 6060 (Geth) и 5054 (Lighthouse).

```bash
kubectl apply -f k8s/monitors.yaml
```

## 🔧 Решение проблем (Troubleshooting & Notes)
В ходе реализации были решены следующие инфраструктурные вызовы:

### 1. Сеть и DNS (Bypassing ISP Blocks)
Для обхода DPI-блокировок провайдера и проблем с DHCP реализовано:

Netplan: Настроен статический IP и принудительное использование публичных DNS (8.8.8.8) вместо DNS провайдера.

Зеркала: Репозитории Ubuntu переключены на mirror.yandex.ru.

Host Network: Контейнеры запущены в режиме hostNetwork: true для прямого доступа к интерфейсу хоста.

### 2. Синхронизация (Genesis Sync)
Из-за блокировок скачивания файлов Checkpoint State, Lighthouse запущен с флагом: --allow-insecure-genesis-sync Это инициирует синхронизацию с нулевого блока (Genesis).

## 📊 Доступ к Дашбордам

Grafana:

URL: http://<NODE_IP>:30000

Login: admin

Password: (Получить из секрета k8s)

Команда для получения пароля:

```bash
kubectl get secret --namespace monitoring monitoring-grafana -o jsonpath="{.data.admin-password}" | base64 --decode
```

## Дашборды (JSON): В Grafana импортированы кастомные JSON дашборды (Geth Simple & Lighthouse Simple) для отображения:

- Peers Count

- Block Height

- Sync Distance