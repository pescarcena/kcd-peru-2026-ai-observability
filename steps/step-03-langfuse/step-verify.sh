#!/bin/bash
# ============================================================
# Step 03 — Verificar LangFuse
# ============================================================
set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
RESET='\033[0m'

NAMESPACE="observability"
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
echo -e "${YELLOW}  Verificando Step 03 — LangFuse Observabilidad LLM${RESET}"
echo ""

# Verificar que el deployment existe (el chart crea langfuse-web)
check "Deployment langfuse-web existe" kubectl get deployment langfuse-web -n "${NAMESPACE}"

# Verificar que los pods estan corriendo
check "Pod langfuse Running" bash -c "kubectl get pods -n ${NAMESPACE} -l app.kubernetes.io/name=langfuse -o jsonpath='{.items[0].status.phase}' | grep -q Running"

# Verificar que el pod de PostgreSQL esta corriendo
check "Pod PostgreSQL Running" bash -c "kubectl get pods -n ${NAMESPACE} -l app.kubernetes.io/name=postgresql -o jsonpath='{.items[0].status.phase}' | grep -q Running"

# Verificar que el service existe (el chart crea langfuse-web)
check "Service langfuse-web existe" kubectl get service langfuse-web -n "${NAMESPACE}"

# Verificar que el service tiene el NodePort correcto
check "NodePort 30030 configurado" bash -c "kubectl get service langfuse-web -n ${NAMESPACE} -o jsonpath='{.spec.ports[0].nodePort}' | grep -q 30030"

# Verificar health endpoint
echo ""
echo -e "${YELLOW}  Probando health endpoint...${RESET}"
HEALTH_RESPONSE=$(curl -s --max-time 10 http://localhost:3000/api/public/health 2>/dev/null || echo "")

if echo "${HEALTH_RESPONSE}" | grep -qi "ok\|healthy\|status"; then
    echo -e "  ${GREEN}✓${RESET} Health endpoint respondiendo"
    PASS=$((PASS + 1))
    echo "${HEALTH_RESPONSE}" | python3 -m json.tool 2>/dev/null | head -10 | sed 's/^/    /' || true
else
    echo -e "  ${RED}✗${RESET} Health endpoint no responde (LangFuse puede estar iniciando)"
    FAIL=$((FAIL + 1))
fi

echo ""
echo -e "  Resultado: ${GREEN}${PASS} passed${RESET}, ${RED}${FAIL} failed${RESET}"

# Mostrar info de los pods
echo ""
echo -e "${YELLOW}  Pods en namespace ${NAMESPACE}:${RESET}"
kubectl get pods -n "${NAMESPACE}" -o wide 2>/dev/null | sed 's/^/    /'
echo ""
echo -e "${YELLOW}  Services en namespace ${NAMESPACE}:${RESET}"
kubectl get services -n "${NAMESPACE}" 2>/dev/null | sed 's/^/    /'

exit ${FAIL}
