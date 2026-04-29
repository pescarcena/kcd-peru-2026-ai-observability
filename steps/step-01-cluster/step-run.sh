#!/bin/bash
# ============================================================
# Step 01 — Crear cluster Kind + namespaces
# ============================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLUSTER_NAME="kcd-peru-2026"

# Colores
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
RESET='\033[0m'

echo -e "${YELLOW}  → Verificando si el cluster ya existe...${RESET}"

# Si el cluster ya existe, no recrearlo
if kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"; then
    echo -e "${GREEN}  ✓ Cluster '${CLUSTER_NAME}' ya existe, reutilizando${RESET}"
    kubectl cluster-info --context "kind-${CLUSTER_NAME}" > /dev/null 2>&1
else
    echo -e "${YELLOW}  → Creando cluster Kind '${CLUSTER_NAME}'...${RESET}"
    kind create cluster \
        --name "${CLUSTER_NAME}" \
        --config "${SCRIPT_DIR}/kind-config.yaml" \
        --wait 60s

    echo -e "${GREEN}  ✓ Cluster creado exitosamente${RESET}"
fi

# Asegurar que el contexto apunta al cluster correcto
kubectl config use-context "kind-${CLUSTER_NAME}" > /dev/null 2>&1

echo -e "${YELLOW}  → Aplicando namespaces...${RESET}"
kubectl apply -f "${SCRIPT_DIR}/namespaces.yaml"

echo -e "${GREEN}  ✓ Namespaces creados: llm-serving, observability, security${RESET}"
echo ""
echo -e "${GREEN}  ✓ Step 01 completado — Cluster Kubernetes listo${RESET}"
