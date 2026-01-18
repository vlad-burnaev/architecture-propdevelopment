#!/bin/bash

# Скрипт для создания пользователей Kubernetes с сертификатами
# Для аутентификации в Kubernetes используются клиентские сертификаты

set -e

echo "=== Создание пользователей для Kubernetes кластера PropDevelopment ==="
echo ""

# Цвета для вывода
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Список пользователей для создания
# Формат: USERNAME:GROUP
USERS=(
  "devops-admin:cluster-admins"
  "sales-lead:namespace-admins"
  "tenants-lead:namespace-admins"
  "finance-lead:namespace-admins"
  "data-lead:namespace-admins"
  "developer-sales:developers"
  "developer-tenants:developers"
  "developer-finance:developers"
  "developer-data:developers"
  "analyst-viewer:viewers"
  "manager-viewer:viewers"
  "sre-monitoring:monitoring-admins"
)

# Директория для хранения сертификатов
CERT_DIR="./k8s-users-certs"
mkdir -p "$CERT_DIR"

echo -e "${YELLOW}Создание директории для сертификатов: $CERT_DIR${NC}"
echo ""

# Функция создания пользователя
create_user() {
  local USERNAME=$1
  local GROUP=$2
  
  echo -e "${GREEN}Создание пользователя: $USERNAME (группа: $GROUP)${NC}"
  
  # 1. Создание приватного ключа
  openssl genrsa -out "$CERT_DIR/${USERNAME}.key" 2048
  
  # 2. Создание Certificate Signing Request (CSR)
  openssl req -new \
    -key "$CERT_DIR/${USERNAME}.key" \
    -out "$CERT_DIR/${USERNAME}.csr" \
    -subj "/CN=${USERNAME}/O=${GROUP}"
  
  # 3. Создание Kubernetes CSR resource
  cat <<EOF > "$CERT_DIR/${USERNAME}-csr.yaml"
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata:
  name: ${USERNAME}
spec:
  request: $(cat "$CERT_DIR/${USERNAME}.csr" | base64 | tr -d '\n')
  signerName: kubernetes.io/kube-apiserver-client
  usages:
  - client auth
  groups:
  - system:authenticated
EOF
  
  # 4. Применение CSR в кластер
  kubectl apply -f "$CERT_DIR/${USERNAME}-csr.yaml"
  
  # 5. Одобрение CSR
  kubectl certificate approve "${USERNAME}"
  
  # 6. Получение подписанного сертификата
  kubectl get csr "${USERNAME}" -o jsonpath='{.status.certificate}' | base64 -d > "$CERT_DIR/${USERNAME}.crt"
  
  # 7. Создание kubeconfig для пользователя
  CLUSTER_NAME=$(kubectl config view -o jsonpath='{.clusters[0].name}')
  CLUSTER_SERVER=$(kubectl config view -o jsonpath='{.clusters[0].cluster.server}')
  CLUSTER_CA=$(kubectl config view --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')
  
  cat <<EOF > "$CERT_DIR/${USERNAME}-kubeconfig.yaml"
apiVersion: v1
kind: Config
clusters:
- cluster:
    certificate-authority-data: ${CLUSTER_CA}
    server: ${CLUSTER_SERVER}
  name: ${CLUSTER_NAME}
contexts:
- context:
    cluster: ${CLUSTER_NAME}
    user: ${USERNAME}
    namespace: default
  name: ${USERNAME}@${CLUSTER_NAME}
current-context: ${USERNAME}@${CLUSTER_NAME}
users:
- name: ${USERNAME}
  user:
    client-certificate-data: $(cat "$CERT_DIR/${USERNAME}.crt" | base64 | tr -d '\n')
    client-key-data: $(cat "$CERT_DIR/${USERNAME}.key" | base64 | tr -d '\n')
EOF
  
  echo "  ✓ Сертификат создан: $CERT_DIR/${USERNAME}.crt"
  echo "  ✓ Kubeconfig создан: $CERT_DIR/${USERNAME}-kubeconfig.yaml"
  echo ""
}

# Создание всех пользователей
for USER_ENTRY in "${USERS[@]}"; do
  USERNAME=$(echo "$USER_ENTRY" | cut -d':' -f1)
  GROUP=$(echo "$USER_ENTRY" | cut -d':' -f2)
  create_user "$USERNAME" "$GROUP"
done

echo -e "${GREEN}=== Все пользователи успешно созданы ===${NC}"
echo ""
echo "Для использования kubeconfig пользователя:"
echo "  export KUBECONFIG=$CERT_DIR/<username>-kubeconfig.yaml"
echo ""
echo "Пример:"
echo "  export KUBECONFIG=$CERT_DIR/developer-sales-kubeconfig.yaml"
echo "  kubectl get pods"
