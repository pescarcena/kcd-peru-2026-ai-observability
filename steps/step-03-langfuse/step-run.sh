#!/bin/bash
# ============================================================
# Step 03 — Desplegar LangFuse para observabilidad de LLMs
# ============================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NAMESPACE="observability"
RELEASE_NAME="langfuse"

# Colores
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
RESET='\033[0m'

echo -e "${YELLOW}  → Agregando repositorio Helm de LangFuse...${RESET}"
helm repo add langfuse https://langfuse.github.io/langfuse-k8s 2>/dev/null || true
helm repo update

echo -e "${YELLOW}  → Instalando LangFuse en namespace ${NAMESPACE}...${RESET}"
helm upgrade --install "${RELEASE_NAME}" langfuse/langfuse \
    --namespace "${NAMESPACE}" \
    --values "${SCRIPT_DIR}/values.yaml" \
    --wait \
    --timeout 300s

echo -e "${YELLOW}  → Esperando a que LangFuse este listo...${RESET}"
kubectl rollout status deployment/"${RELEASE_NAME}-web" -n "${NAMESPACE}" --timeout=180s

# Seed: crear usuario, organizacion, proyecto y API keys
echo -e "${YELLOW}  → Configurando datos iniciales...${RESET}"
bash "${SCRIPT_DIR}/seed-langfuse.sh"

echo ""
echo -e "${GREEN}  ✓ Step 03 completado — LangFuse desplegado${RESET}"
echo -e "${YELLOW}    UI:     http://localhost:3000  (admin@kcd-peru.local / Kcd2026!demo)${RESET}"
echo -e "${YELLOW}    Health: http://localhost:3000/api/public/health${RESET}"
