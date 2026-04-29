#!/bin/bash
# ============================================================
# Step 06 — Verificar Microsoft Presidio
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
echo -e "${YELLOW}  Verificando Step 06 — Microsoft Presidio${RESET}"
echo ""

# ── Verificar recursos de Kubernetes ─────────────────────────
check "Deployment presidio existe" kubectl get deployment presidio -n security
check "Pod presidio Running" bash -c "kubectl get pods -n security -l app=presidio -o jsonpath='{.items[0].status.phase}' | grep -q Running"
check "Service presidio-analyzer existe" kubectl get service presidio-analyzer -n security
check "Service presidio-anonymizer existe" kubectl get service presidio-anonymizer -n security

# ── Obtener el nombre del pod para las pruebas ───────────────
PRESIDIO_POD=$(kubectl get pods -n security -l app=presidio -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)

if [ -z "${PRESIDIO_POD}" ]; then
    echo -e "  ${RED}✗${RESET} No se encontró pod de Presidio"
    FAIL=$((FAIL + 1))
    echo ""
    echo -e "  Resultado: ${GREEN}${PASS} passed${RESET}, ${RED}${FAIL} failed${RESET}"
    exit ${FAIL}
fi

# ── Texto de prueba con datos personales (PII) ───────────────
# Este texto contiene: nombre, email y número de tarjeta de crédito
TEST_TEXT="Hola, soy Juan Pérez. Mi email es juan.perez@empresa.com y mi tarjeta es 4111-1111-1111-1111."

echo ""
echo -e "${YELLOW}  Probando detección de PII...${RESET}"
echo -e "  Texto de entrada: ${TEST_TEXT}"
echo ""

# ── Paso 1: Enviar al Analyzer para detectar entidades PII ──
ANALYZE_RESPONSE=$(kubectl exec -n security "${PRESIDIO_POD}" -c presidio-analyzer -- \
    curl -s http://localhost:5001/analyze \
    -H "Content-Type: application/json" \
    -d "{\"text\": \"${TEST_TEXT}\", \"language\": \"en\"}" 2>/dev/null)

if echo "${ANALYZE_RESPONSE}" | python3 -c "import sys,json; data=json.load(sys.stdin); assert len(data)>0" 2>/dev/null; then
    echo -e "  ${GREEN}✓${RESET} Analyzer detectó entidades PII"
    PASS=$((PASS + 1))
    echo -e "${YELLOW}    Entidades encontradas:${RESET}"
    echo "${ANALYZE_RESPONSE}" | python3 -m json.tool 2>/dev/null | sed 's/^/    /'
else
    echo -e "  ${RED}✗${RESET} Analyzer no detectó entidades PII"
    FAIL=$((FAIL + 1))
fi

# ── Paso 2: Enviar al Anonymizer para reemplazar PII ────────
echo ""
echo -e "${YELLOW}  Probando anonimización...${RESET}"

# Construir el payload para el Anonymizer usando los resultados del Analyzer
ANONYMIZE_RESPONSE=$(kubectl exec -n security "${PRESIDIO_POD}" -c presidio-anonymizer -- \
    curl -s http://localhost:5002/anonymize \
    -H "Content-Type: application/json" \
    -d "{\"text\": \"${TEST_TEXT}\", \"analyzer_results\": ${ANALYZE_RESPONSE}}" 2>/dev/null)

if echo "${ANONYMIZE_RESPONSE}" | python3 -c "import sys,json; data=json.load(sys.stdin); assert 'text' in data" 2>/dev/null; then
    echo -e "  ${GREEN}✓${RESET} Anonymizer anonimizó el texto"
    PASS=$((PASS + 1))
    # Mostrar el texto anonimizado
    ANON_TEXT=$(echo "${ANONYMIZE_RESPONSE}" | python3 -c "import sys,json; print(json.load(sys.stdin)['text'])" 2>/dev/null)
    echo ""
    echo -e "  ${GREEN}Resultado anonimizado:${RESET}"
    echo -e "    ${ANON_TEXT}"
else
    echo -e "  ${RED}✗${RESET} Anonymizer no pudo anonimizar el texto"
    FAIL=$((FAIL + 1))
fi

echo ""
echo -e "  Resultado: ${GREEN}${PASS} passed${RESET}, ${RED}${FAIL} failed${RESET}"
exit ${FAIL}
