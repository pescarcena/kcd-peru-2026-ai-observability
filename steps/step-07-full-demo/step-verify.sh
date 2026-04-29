#!/bin/bash
# ============================================================
# Step 07 — Verificar pipeline completo
# ============================================================
set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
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
echo -e "${YELLOW}  Verificando Step 07 — Pipeline Completo${RESET}"
echo ""

# ── Verificar Deployment y Service ────────────────────────────
check "Deployment llm-proxy existe" kubectl get deployment llm-proxy -n llm-serving
check "Pod llm-proxy Running" bash -c "kubectl get pods -n llm-serving -l app=llm-proxy -o jsonpath='{.items[0].status.phase}' | grep -q Running"
check "Service llm-proxy existe" kubectl get service llm-proxy -n llm-serving
check "Service tiene NodePort 30080" bash -c "kubectl get service llm-proxy -n llm-serving -o jsonpath='{.spec.ports[0].nodePort}' | grep -q 30080"

# ── Verificar health endpoint ─────────────────────────────────
echo ""
echo -e "${YELLOW}  Probando endpoints del proxy...${RESET}"

PROXY_URL="http://localhost:8080"

HEALTH_RESPONSE=$(curl -s --max-time 5 "${PROXY_URL}/health" 2>/dev/null || echo "")
if echo "${HEALTH_RESPONSE}" | grep -q "healthy"; then
    echo -e "  ${GREEN}✓${RESET} /health respondió correctamente"
    PASS=$((PASS + 1))
else
    echo -e "  ${RED}✗${RESET} /health no respondió (¿puerto 8080 mapeado?)"
    FAIL=$((FAIL + 1))
fi

# ── Enviar request de prueba ──────────────────────────────────
echo ""
echo -e "${YELLOW}  Enviando request de prueba al pipeline...${RESET}"

RESPONSE=$(curl -s --max-time 30 "${PROXY_URL}/v1/chat/completions" \
    -H "Content-Type: application/json" \
    -d '{
        "model": "llama3.2:1b",
        "messages": [{"role": "user", "content": "Say hello in one word"}],
        "max_tokens": 10
    }' 2>/dev/null || echo "")

if echo "${RESPONSE}" | grep -q "choices"; then
    echo -e "  ${GREEN}✓${RESET} Pipeline respondió correctamente"
    PASS=$((PASS + 1))

    # Mostrar respuesta formateada
    echo ""
    echo -e "${CYAN}  Respuesta del pipeline:${RESET}"
    echo "${RESPONSE}" | python3 -m json.tool 2>/dev/null | head -25 | sed 's/^/    /'

    # Mostrar metadatos del pipeline
    echo ""
    echo -e "${CYAN}  Metadatos KCD:${RESET}"
    RISK_SCORE=$(echo "${RESPONSE}" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('kcd_metadata',{}).get('risk_score','N/A'))" 2>/dev/null || echo "N/A")
    PII_COUNT=$(echo "${RESPONSE}" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('kcd_metadata',{}).get('pii_detected','N/A'))" 2>/dev/null || echo "N/A")
    LATENCY=$(echo "${RESPONSE}" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('kcd_metadata',{}).get('latency_ms','N/A'))" 2>/dev/null || echo "N/A")
    echo -e "    Risk Score:   ${RISK_SCORE}"
    echo -e "    PII Detected: ${PII_COUNT}"
    echo -e "    Latency:      ${LATENCY}ms"
else
    echo -e "  ${RED}✗${RESET} Pipeline no respondió correctamente"
    FAIL=$((FAIL + 1))
    if [ -n "${RESPONSE}" ]; then
        echo -e "    Respuesta: ${RESPONSE}" | head -5
    fi
fi

# ── Verificar métricas Prometheus ─────────────────────────────
echo ""
echo -e "${YELLOW}  Verificando métricas Prometheus...${RESET}"

METRICS_RESPONSE=$(curl -s --max-time 5 "${PROXY_URL}/metrics" 2>/dev/null || echo "")
if echo "${METRICS_RESPONSE}" | grep -q "llm_requests_total"; then
    echo -e "  ${GREEN}✓${RESET} /metrics expone métricas Prometheus"
    PASS=$((PASS + 1))

    # Mostrar algunas métricas relevantes
    echo ""
    echo -e "${CYAN}  Métricas actuales:${RESET}"
    echo "${METRICS_RESPONSE}" | grep -E "^llm_" | head -10 | sed 's/^/    /'
else
    echo -e "  ${RED}✗${RESET} /metrics no respondió correctamente"
    FAIL=$((FAIL + 1))
fi

# ── Resultado final ───────────────────────────────────────────
echo ""
echo -e "  Resultado: ${GREEN}${PASS} passed${RESET}, ${RED}${FAIL} failed${RESET}"
exit ${FAIL}
