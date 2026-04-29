#!/bin/bash
# ============================================================
# Step 01 — Verificar cluster Kind
# ============================================================
set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
RESET='\033[0m'

PASS=0
FAIL=0

check() {
    local desc="$1"
    shift
    if "$@" > /dev/null 2>&1; then
        echo -e "  ${GREEN}✓${RESET} ${desc}"
        PASS=$((PASS + 1))
    else
        echo -e "  ${RED}✗${RESET} ${desc}"
        FAIL=$((FAIL + 1))
    fi
}

echo ""
echo -e "${YELLOW}  Verificando Step 01 — Cluster Kubernetes${RESET}"
echo ""

# Verificar que el cluster existe
check "Cluster kind-kcd-peru-2026 existe" kind get clusters

# Verificar nodos
check "Nodo control-plane Ready" bash -c "kubectl get nodes -o jsonpath='{.items[0].status.conditions[?(@.type==\"Ready\")].status}' | grep -q True"

# Verificar namespaces
check "Namespace llm-serving existe" kubectl get namespace llm-serving
check "Namespace observability existe" kubectl get namespace observability
check "Namespace security existe" kubectl get namespace security

# Verificar que kube-system está sano
check "CoreDNS funcionando" bash -c "kubectl get pods -n kube-system -l k8s-app=kube-dns -o jsonpath='{.items[0].status.phase}' | grep -q Running"

echo ""
echo -e "  Resultado: ${GREEN}${PASS} passed${RESET}, ${RED}${FAIL} failed${RESET}"

# Mostrar info del cluster
echo ""
echo -e "${YELLOW}  Info del cluster:${RESET}"
kubectl get nodes -o wide 2>/dev/null | sed 's/^/    /'
echo ""
kubectl get namespaces -l project=kcd-peru-2026 2>/dev/null | sed 's/^/    /'

exit ${FAIL}
