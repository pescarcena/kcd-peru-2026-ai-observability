#!/bin/bash
# ============================================================
# Step 04 — Verificar stack de observabilidad
# ============================================================
# Comprueba que Prometheus, Grafana y los ServiceMonitors
# estan desplegados y accesibles correctamente.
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
echo -e "${YELLOW}  Verificando Step 04 — Observabilidad${RESET}"
echo ""

# ── Verificar deployments ────────────────────────────────────
check "Deployment prometheus-operator existe" \
    kubectl get deployment prometheus-kube-prometheus-operator -n observability

check "Deployment grafana existe" \
    kubectl get deployment prometheus-grafana -n observability

check "Deployment kube-state-metrics existe" \
    kubectl get deployment prometheus-kube-state-metrics -n observability

# ── Verificar StatefulSets (Prometheus usa StatefulSet) ──────
check "StatefulSet prometheus existe" \
    kubectl get statefulset prometheus-prometheus-kube-prometheus-prometheus -n observability

# ── Verificar que los pods estan Running ─────────────────────
check "Pod prometheus-operator Running" \
    kubectl get pods -n observability -l app.kubernetes.io/name=kube-prometheus-stack-operator \
    -o jsonpath='{.items[0].status.phase}' | grep -q Running

check "Pod grafana Running" \
    kubectl get pods -n observability -l app.kubernetes.io/name=grafana \
    -o jsonpath='{.items[0].status.phase}' | grep -q Running

check "Pod prometheus Running" \
    kubectl get pods -n observability -l app.kubernetes.io/name=prometheus \
    -o jsonpath='{.items[0].status.phase}' | grep -q Running

# ── Verificar servicios ─────────────────────────────────────
check "Service grafana (NodePort 30031)" \
    kubectl get service prometheus-grafana -n observability

check "Service prometheus (NodePort 30090)" \
    kubectl get service prometheus-kube-prometheus-prometheus -n observability

# ── Verificar ServiceMonitor del proxy ───────────────────────
check "ServiceMonitor llm-proxy-monitor existe" \
    kubectl get servicemonitor llm-proxy-monitor -n observability

# ── Verificar ConfigMap del dashboard ────────────────────────
check "ConfigMap grafana-llm-dashboard existe" \
    kubectl get configmap grafana-llm-dashboard -n observability

# ── Verificar acceso a Grafana ───────────────────────────────
echo ""
echo -e "${YELLOW}  Probando acceso a servicios...${RESET}"

# Intentar acceder a Grafana via NodePort
if curl -s --max-time 5 http://localhost:3001/api/health 2>/dev/null | grep -q "ok"; then
    echo -e "  ${GREEN}✓${RESET} Grafana accesible en http://localhost:3001"
    PASS=$((PASS + 1))
else
    echo -e "  ${RED}✗${RESET} Grafana no accesible en http://localhost:3001"
    FAIL=$((FAIL + 1))
fi

# Intentar acceder a Prometheus via NodePort
if curl -s --max-time 5 http://localhost:9090/-/healthy 2>/dev/null | grep -q "Healthy"; then
    echo -e "  ${GREEN}✓${RESET} Prometheus accesible en http://localhost:9090"
    PASS=$((PASS + 1))
else
    echo -e "  ${RED}✗${RESET} Prometheus no accesible en http://localhost:9090"
    FAIL=$((FAIL + 1))
fi

# ── Resumen ──────────────────────────────────────────────────
echo ""
echo -e "  Resultado: ${GREEN}${PASS} passed${RESET}, ${RED}${FAIL} failed${RESET}"

# Mostrar pods del namespace
echo ""
echo -e "${YELLOW}  Pods en namespace observability:${RESET}"
kubectl get pods -n observability -o wide 2>/dev/null | sed 's/^/    /'

# Mostrar servicios
echo ""
echo -e "${YELLOW}  Servicios:${RESET}"
kubectl get services -n observability 2>/dev/null | sed 's/^/    /'

exit ${FAIL}
