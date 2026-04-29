#!/bin/bash
# ============================================================
# Step 02 — Desplegar Ollama como servidor de inferencia
# ============================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODEL_NAME="llama3.2:1b"

GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
RESET='\033[0m'

echo -e "${YELLOW}  → Desplegando Ollama en namespace llm-serving...${RESET}"
kubectl apply -f "${SCRIPT_DIR}/deployment.yaml"
kubectl apply -f "${SCRIPT_DIR}/service.yaml"

echo -e "${YELLOW}  → Esperando a que Ollama esté listo...${RESET}"
kubectl rollout status deployment/ollama -n llm-serving --timeout=180s

# Esperar a que el pod esté Ready (startupProbe pase)
echo -e "${YELLOW}  → Esperando readiness del pod...${RESET}"
kubectl wait --for=condition=Ready pod -l app=ollama -n llm-serving --timeout=180s

echo -e "${YELLOW}  → Descargando modelo ${MODEL_NAME}...${RESET}"
echo -e "${YELLOW}    (Esto puede tomar 1-2 minutos la primera vez)${RESET}"

# Obtener nombre del pod y validar que existe
OLLAMA_POD=$(kubectl get pods -n llm-serving -l app=ollama -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
if [ -z "${OLLAMA_POD}" ]; then
    echo -e "${RED}  ✗ Error: no se encontró pod de Ollama${RESET}"
    exit 1
fi

kubectl exec -n llm-serving "${OLLAMA_POD}" -- ollama pull "${MODEL_NAME}"

echo -e "${GREEN}  ✓ Modelo ${MODEL_NAME} descargado${RESET}"
echo ""
echo -e "${GREEN}  ✓ Step 02 completado — Ollama sirviendo ${MODEL_NAME}${RESET}"
echo -e "${YELLOW}    Endpoint interno: http://ollama.llm-serving.svc.cluster.local:11434${RESET}"
