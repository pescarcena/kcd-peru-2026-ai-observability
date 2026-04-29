#!/bin/bash
# ============================================================
# Step 02 — Verificar Ollama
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
echo -e "${YELLOW}  Verificando Step 02 — Ollama LLM Serving${RESET}"
echo ""

# Verificar deployment
check "Deployment ollama existe" kubectl get deployment ollama -n llm-serving
check "Pod ollama Running" bash -c "kubectl get pods -n llm-serving -l app=ollama -o jsonpath='{.items[0].status.phase}' | grep -q Running"
check "Service ollama existe" kubectl get service ollama -n llm-serving

# Verificar que el modelo está cargado
OLLAMA_POD=$(kubectl get pods -n llm-serving -l app=ollama -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
if [ -n "${OLLAMA_POD}" ]; then
    check "Modelo llama3.2:1b disponible" bash -c "kubectl exec -n llm-serving '${OLLAMA_POD}' -- ollama list | grep -q llama3.2"
fi

# Test de inferencia rápido
echo ""
echo -e "${YELLOW}  Probando inferencia...${RESET}"
if [ -n "${OLLAMA_POD}" ]; then
    # Usar un pod temporal con curl ya que la imagen de Ollama no lo incluye
    RESPONSE=$(kubectl run curl-test --rm -i --restart=Never \
        --image=curlimages/curl:latest \
        -n llm-serving -- \
        curl -s --max-time 30 http://ollama:11434/v1/chat/completions \
        -H "Content-Type: application/json" \
        -d '{"model":"llama3.2:1b","messages":[{"role":"user","content":"Say hello in one word"}],"max_tokens":10}' 2>/dev/null || true)

    if echo "${RESPONSE}" | grep -q "choices"; then
        echo -e "  ${GREEN}✓${RESET} Inferencia funcionando"
        PASS=$((PASS + 1))
        # Mostrar respuesta (filtrar linea de cleanup del pod temporal)
        echo "${RESPONSE}" | head -1 | python3 -m json.tool 2>/dev/null | head -20 | sed 's/^/    /' || true
    else
        echo -e "  ${RED}✗${RESET} Inferencia no respondió correctamente"
        FAIL=$((FAIL + 1))
    fi
fi

echo ""
echo -e "  Resultado: ${GREEN}${PASS} passed${RESET}, ${RED}${FAIL} failed${RESET}"
exit ${FAIL}
