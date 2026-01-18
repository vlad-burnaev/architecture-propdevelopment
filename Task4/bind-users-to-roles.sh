#!/bin/bash

# Скрипт для связывания пользователей с ролями (RoleBinding / ClusterRoleBinding)

set -e

echo "=== Связывание пользователей с ролями ==="
echo ""

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 1. ClusterRoleBinding для cluster-admin
echo -e "${YELLOW}Шаг 1: Связывание cluster-admins с ClusterRole cluster-admin${NC}"

cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: cluster-admin-binding
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: cluster-admin
subjects:
- kind: User
  name: devops-admin
  apiGroup: rbac.authorization.k8s.io
EOF

echo "  ✓ Пользователь devops-admin → cluster-admin"
echo ""

# 2. ClusterRoleBinding для viewer
echo -e "${YELLOW}Шаг 2: Связывание viewers с ClusterRole viewer${NC}"

cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: viewer-binding
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: viewer
subjects:
- kind: User
  name: analyst-viewer
  apiGroup: rbac.authorization.k8s.io
- kind: User
  name: manager-viewer
  apiGroup: rbac.authorization.k8s.io
EOF

echo "  ✓ Пользователи analyst-viewer, manager-viewer → viewer"
echo ""

# 3. RoleBinding для namespace-admin (для каждого домена)
echo -e "${YELLOW}Шаг 3: Связывание namespace-admins с Role namespace-admin${NC}"

# Sales domain
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: namespace-admin-binding
  namespace: sales
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: namespace-admin
subjects:
- kind: User
  name: sales-lead
  apiGroup: rbac.authorization.k8s.io
EOF
echo "  ✓ Пользователь sales-lead → namespace-admin (sales)"

# Tenants domain
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: namespace-admin-binding
  namespace: tenants
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: namespace-admin
subjects:
- kind: User
  name: tenants-lead
  apiGroup: rbac.authorization.k8s.io
EOF
echo "  ✓ Пользователь tenants-lead → namespace-admin (tenants)"

# Finance domain
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: namespace-admin-binding
  namespace: finance
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: namespace-admin
subjects:
- kind: User
  name: finance-lead
  apiGroup: rbac.authorization.k8s.io
EOF
echo "  ✓ Пользователь finance-lead → namespace-admin (finance)"

# Data domain
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: namespace-admin-binding
  namespace: data
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: namespace-admin
subjects:
- kind: User
  name: data-lead
  apiGroup: rbac.authorization.k8s.io
EOF
echo "  ✓ Пользователь data-lead → namespace-admin (data)"
echo ""

# 4. RoleBinding для developer (для каждого домена)
echo -e "${YELLOW}Шаг 4: Связывание developers с Role developer${NC}"

# Sales domain
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: developer-binding
  namespace: sales
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: developer
subjects:
- kind: User
  name: developer-sales
  apiGroup: rbac.authorization.k8s.io
EOF
echo "  ✓ Пользователь developer-sales → developer (sales)"

# Tenants domain
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: developer-binding
  namespace: tenants
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: developer
subjects:
- kind: User
  name: developer-tenants
  apiGroup: rbac.authorization.k8s.io
EOF
echo "  ✓ Пользователь developer-tenants → developer (tenants)"

# Finance domain
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: developer-binding
  namespace: finance
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: developer
subjects:
- kind: User
  name: developer-finance
  apiGroup: rbac.authorization.k8s.io
EOF
echo "  ✓ Пользователь developer-finance → developer (finance)"

# Data domain
cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: developer-binding
  namespace: data
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: developer
subjects:
- kind: User
  name: developer-data
  apiGroup: rbac.authorization.k8s.io
EOF
echo "  ✓ Пользователь developer-data → developer (data)"
echo ""

# 5. RoleBinding для monitoring-admin
echo -e "${YELLOW}Шаг 5: Связывание monitoring-admins с Role monitoring-admin${NC}"

cat <<EOF | kubectl apply -f -
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: monitoring-admin-binding
  namespace: monitoring
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: monitoring-admin
subjects:
- kind: User
  name: sre-monitoring
  apiGroup: rbac.authorization.k8s.io
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: monitoring-metrics-reader-binding
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: monitoring-metrics-reader
subjects:
- kind: User
  name: sre-monitoring
  apiGroup: rbac.authorization.k8s.io
EOF

echo "  ✓ Пользователь sre-monitoring → monitoring-admin (monitoring)"
echo "  ✓ Пользователь sre-monitoring → monitoring-metrics-reader (cluster-wide)"
echo ""

echo -e "${GREEN}=== Все пользователи успешно связаны с ролями ===${NC}"
echo ""
echo "Проверка привязок:"
echo "  kubectl get clusterrolebindings cluster-admin-binding,viewer-binding"
echo "  kubectl get rolebindings -n sales"
echo "  kubectl get rolebindings -n tenants"
echo ""
echo "Проверка доступа пользователя:"
echo "  kubectl auth can-i get pods --namespace=sales --as=developer-sales"
echo "  kubectl auth can-i get secrets --namespace=sales --as=developer-sales"
echo "  kubectl auth can-i list nodes --as=analyst-viewer"
