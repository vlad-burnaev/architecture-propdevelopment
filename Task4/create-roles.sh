#!/bin/bash

# Скрипт для создания ролей RBAC в Kubernetes кластере PropDevelopment

set -e

echo "=== Создание ролей RBAC ==="
echo ""

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 1. Создание namespace для доменов компании
echo -e "${YELLOW}Шаг 1: Создание namespace для доменов${NC}"

NAMESPACES=("sales" "tenants" "finance" "data" "monitoring")

for NS in "${NAMESPACES[@]}"; do
  kubectl create namespace "$NS" --dry-run=client -o yaml | kubectl apply -f -
  echo "  ✓ Namespace: $NS"
done
echo ""

# 2. ClusterRole: cluster-admin (уже существует в Kubernetes, но создадим явную привязку)
echo -e "${YELLOW}Шаг 2: Настройка роли cluster-admin${NC}"
echo "  ℹ Роль cluster-admin уже существует в Kubernetes"
echo ""

# 3. ClusterRole: viewer (read-only для всего кластера, кроме Secret)
echo -e "${YELLOW}Шаг 3: Создание ClusterRole viewer${NC}"

cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: viewer
rules:
- apiGroups: [""]
  resources: ["pods", "pods/log", "services", "endpoints", "persistentvolumeclaims", "events", "configmaps", "nodes", "namespaces"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["apps"]
  resources: ["deployments", "daemonsets", "replicasets", "statefulsets"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["batch"]
  resources: ["jobs", "cronjobs"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses", "networkpolicies"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["metrics.k8s.io"]
  resources: ["pods", "nodes"]
  verbs: ["get", "list"]
EOF

echo "  ✓ ClusterRole viewer создана"
echo ""

# 4. Role: namespace-admin (полный доступ к namespace)
echo -e "${YELLOW}Шаг 4: Создание Role namespace-admin для каждого домена${NC}"

for NS in "${NAMESPACES[@]}"; do
  cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: namespace-admin
  namespace: ${NS}
rules:
- apiGroups: ["", "apps", "batch", "extensions", "networking.k8s.io"]
  resources: ["*"]
  verbs: ["*"]
EOF
  echo "  ✓ Role namespace-admin создана в namespace: $NS"
done
echo ""

# 5. Role: developer (доступ к развёртыванию, но без Secret)
echo -e "${YELLOW}Шаг 5: Создание Role developer для каждого домена${NC}"

for NS in "${NAMESPACES[@]}"; do
  cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: developer
  namespace: ${NS}
rules:
- apiGroups: [""]
  resources: ["pods", "pods/log", "services", "endpoints", "persistentvolumeclaims", "configmaps"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: ["apps"]
  resources: ["deployments", "daemonsets", "replicasets", "statefulsets"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: ["batch"]
  resources: ["jobs", "cronjobs"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: ["networking.k8s.io"]
  resources: ["ingresses"]
  verbs: ["get", "list", "watch", "create", "update", "patch", "delete"]
- apiGroups: [""]
  resources: ["pods/exec"]
  verbs: ["create"]
EOF
  echo "  ✓ Role developer создана в namespace: $NS"
done
echo ""

# 6. Role: monitoring-admin (полный доступ к namespace monitoring)
echo -e "${YELLOW}Шаг 6: Создание Role monitoring-admin${NC}"

cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: monitoring-admin
  namespace: monitoring
rules:
- apiGroups: ["*"]
  resources: ["*"]
  verbs: ["*"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: monitoring-metrics-reader
rules:
- apiGroups: [""]
  resources: ["pods", "pods/log", "nodes", "services", "endpoints"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["apps"]
  resources: ["deployments", "daemonsets", "replicasets", "statefulsets"]
  verbs: ["get", "list", "watch"]
- apiGroups: ["metrics.k8s.io"]
  resources: ["pods", "nodes"]
  verbs: ["get", "list"]
EOF

echo "  ✓ Role monitoring-admin создана"
echo "  ✓ ClusterRole monitoring-metrics-reader создана"
echo ""

# 7. Role: secret-reader (для CI/CD)
echo -e "${YELLOW}Шаг 7: Создание Role secret-reader для CI/CD${NC}"

for NS in "${NAMESPACES[@]}"; do
  cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: secret-reader
  namespace: ${NS}
rules:
- apiGroups: [""]
  resources: ["secrets"]
  verbs: ["get", "list"]
- apiGroups: [""]
  resources: ["configmaps"]
  verbs: ["get", "list"]
EOF
  echo "  ✓ Role secret-reader создана в namespace: $NS"
done
echo ""

echo -e "${GREEN}=== Все роли успешно созданы ===${NC}"
echo ""
echo "Созданные роли:"
echo "  - ClusterRole: viewer (read-only для всего кластера)"
echo "  - ClusterRole: monitoring-metrics-reader (чтение метрик)"
echo "  - Role: namespace-admin (полный доступ к namespace)"
echo "  - Role: developer (развёртывание без доступа к Secret)"
echo "  - Role: monitoring-admin (полный доступ к monitoring)"
echo "  - Role: secret-reader (чтение Secret для CI/CD)"
echo ""
echo "Для просмотра созданных ролей:"
echo "  kubectl get clusterroles viewer,monitoring-metrics-reader"
echo "  kubectl get roles -n sales"
