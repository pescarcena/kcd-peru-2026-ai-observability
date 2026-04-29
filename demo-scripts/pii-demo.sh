#!/bin/bash
# ============================================================
# PII Demo — Anonimización de datos personales en vivo
# ============================================================
set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

PROXY_URL="http://localhost:8080/v1/chat/completions"

echo ""
echo -e "${BOLD}${CYAN}╔══════════════════════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}${CYAN}║  🕵️  PII DEMO — Anonimización de Datos Personales            ║${RESET}"
echo -e "${BOLD}${CYAN}║     KCD Peru 2026                                            ║${RESET}"
echo -e "${BOLD}${CYAN}╚══════════════════════════════════════════════════════════════╝${RESET}"
echo ""

# ── Test 1: Texto con múltiples tipos de PII ─────────────────
echo -e "${BOLD}${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "${BOLD}  🕵️  Test 1: Texto con datos personales${RESET}"
echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo ""

PII_PROMPT="Mi nombre es Carlos García, mi email es carlos.garcia@gmail.com, mi teléfono es +51 999 888 777, y mi tarjeta de crédito es 4532-1234-5678-9012. Por favor, ayúdame a redactar un correo formal."

echo -e "${RED}  Prompt ORIGINAL (con PII):${RESET}"
echo -e "  ${PII_PROMPT}"
echo ""

echo -e "${YELLOW}  → Enviando al proxy (Presidio anonimiza antes del LLM)...${RESET}"
echo ""

# Usar heredoc para evitar problemas de escaping con caracteres especiales (@, +, -)
JSON_PAYLOAD=$(cat <<JSONEOF
{
  "model": "llama3.2:1b",
  "messages": [{"role": "user", "content": $(python3 -c "import json; print(json.dumps('''${PII_PROMPT}'''))")}],
  "max_tokens": 100
}
JSONEOF
)

RESPONSE=$(curl -s --max-time 30 -D /tmp/kcd-headers.txt "${PROXY_URL}" \
    -H "Content-Type: application/json" \
    -d "${JSON_PAYLOAD}" \
    2>/dev/null)

echo -e "${GREEN}  Respuesta del LLM (nunca vio los datos reales):${RESET}"
echo "${RESPONSE}" | python3 -m json.tool 2>/dev/null | head -20 | sed 's/^/    /'
echo ""

echo -e "${CYAN}  Headers de respuesta:${RESET}"
grep -i "x-pii\|x-risk\|x-tokens" /tmp/kcd-headers.txt 2>/dev/null | sed 's/^/    /' || echo "    (headers no disponibles)"
echo ""

read -p "  [Presiona ENTER para continuar] " -r

# ── Test 2: Request sin PII (comparación) ────────────────────
echo ""
echo -e "${BOLD}${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo -e "${BOLD}  ✅ Test 2: Texto sin datos personales (comparación)${RESET}"
echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
echo ""

CLEAN_PROMPT="¿Cuáles son las mejores prácticas para escribir un correo formal?"

echo -e "${GREEN}  Prompt (sin PII):${RESET}"
echo -e "  ${CLEAN_PROMPT}"
echo ""

JSON_PAYLOAD2=$(cat <<JSONEOF
{
  "model": "llama3.2:1b",
  "messages": [{"role": "user", "content": $(python3 -c "import json; print(json.dumps('''${CLEAN_PROMPT}'''))")}],
  "max_tokens": 100
}
JSONEOF
)

RESPONSE2=$(curl -s --max-time 30 -D /tmp/kcd-headers2.txt "${PROXY_URL}" \
    -H "Content-Type: application/json" \
    -d "${JSON_PAYLOAD2}" \
    2>/dev/null)

echo -e "${GREEN}  Respuesta:${RESET}"
echo "${RESPONSE2}" | python3 -m json.tool 2>/dev/null | head -15 | sed 's/^/    /'
echo ""

echo -e "${CYAN}  Headers (nota: X-PII-Detected: 0):${RESET}"
grep -i "x-pii\|x-risk\|x-tokens" /tmp/kcd-headers2.txt 2>/dev/null | sed 's/^/    /' || echo "    (headers no disponibles)"
echo ""

# ── Resumen ──────────────────────────────────────────────────
echo -e "${BOLD}${GREEN}  🎉 Demo PII completado${RESET}"
echo ""
echo -e "${CYAN}  Resumen:${RESET}"
echo -e "${CYAN}  • Presidio detectó nombre, email, teléfono y tarjeta${RESET}"
echo -e "${CYAN}  • Los datos fueron reemplazados ANTES de llegar al LLM${RESET}"
echo -e "${CYAN}  • El modelo nunca vio los datos personales reales${RESET}"
echo -e "${CYAN}  • Todo queda registrado en LangFuse (http://localhost:3000)${RESET}"
echo ""
