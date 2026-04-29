#!/bin/bash
# ============================================================
# Step 06 — Desplegar Microsoft Presidio (PII Analyzer + Anonymizer)
# ============================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
RESET='\033[0m'

echo -e "${YELLOW}  → Desplegando Presidio en namespace security...${RESET}"
kubectl apply -f "${SCRIPT_DIR}/deployment.yaml"
kubectl apply -f "${SCRIPT_DIR}/service.yaml"

echo -e "${YELLOW}  → Esperando a que Presidio esté listo...${RESET}"
echo -e "${YELLOW}    (El Analyzer puede tardar ~30s cargando modelos NLP)${RESET}"
kubectl rollout status deployment/presidio -n security --timeout=180s

echo ""
echo -e "${GREEN}  ✓ Step 06 completado — Presidio Analyzer y Anonymizer desplegados${RESET}"
echo -e "${YELLOW}    Analyzer:   http://presidio-analyzer.security.svc.cluster.local:5001${RESET}"
echo -e "${YELLOW}    Anonymizer: http://presidio-anonymizer.security.svc.cluster.local:5002${RESET}"
