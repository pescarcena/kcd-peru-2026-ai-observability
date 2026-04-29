#!/bin/bash
# ============================================================
# Step 05 — Desplegar LLM Guard como firewall de prompts
# ============================================================
# LLM Guard se despliega en el namespace "security" y actua
# como gateway de seguridad. Cada prompt pasa por multiples
# scanners antes de llegar al modelo LLM.
# ============================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
RESET='\033[0m'

echo -e "${YELLOW}  → Creando ConfigMap con scanners minimos para demo...${RESET}"
kubectl create configmap llm-guard-scanners \
    --namespace security \
    --from-file=scanners.yml="${SCRIPT_DIR}/scanners.yml" \
    --dry-run=client -o yaml | kubectl apply -f -

echo -e "${YELLOW}  → Desplegando LLM Guard en namespace security...${RESET}"
kubectl apply -f "${SCRIPT_DIR}/deployment.yaml"
kubectl apply -f "${SCRIPT_DIR}/service.yaml"

echo -e "${YELLOW}  → Esperando a que LLM Guard este listo...${RESET}"
echo -e "${YELLOW}    (Los scanners descargan modelos de ML — puede tomar 2-3 minutos)${RESET}"
kubectl rollout status deployment/llm-guard -n security --timeout=300s

echo ""
echo -e "${GREEN}  ✓ Step 05 completado — LLM Guard desplegado y activo${RESET}"
echo ""
echo -e "${YELLOW}  Scanners activos:${RESET}"
echo -e "${YELLOW}    • Prompt Injection — Detecta inyeccion de instrucciones${RESET}"
echo -e "${YELLOW}    • Jailbreak        — Detecta intentos de evadir restricciones${RESET}"
echo -e "${YELLOW}    • Toxicity         — Detecta contenido toxico u ofensivo${RESET}"
echo -e "${YELLOW}    • Sensitive Data   — Detecta fuga de PII y datos sensibles${RESET}"
echo ""
echo -e "${YELLOW}  Endpoint interno: http://llm-guard.security.svc.cluster.local:8000${RESET}"
