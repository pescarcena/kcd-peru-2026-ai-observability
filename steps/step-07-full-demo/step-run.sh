#!/bin/bash
# ============================================================
# Step 07 — Desplegar pipeline completo (Proxy LLM)
# ============================================================
# Construye la imagen Docker del proxy, la carga en Kind,
# y despliega el Deployment + Service en el cluster.
#
# El proxy orquesta:
#   Request → Presidio → LLM Guard → Ollama → LangFuse
# ============================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLUSTER_NAME="kcd-peru-2026"
IMAGE_NAME="llm-proxy:latest"

# Colores
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
RESET='\033[0m'

# ── Paso 1: Construir imagen Docker del proxy ────────────────
echo -e "${YELLOW}  → Construyendo imagen Docker del proxy...${RESET}"
docker build -t "${IMAGE_NAME}" "${SCRIPT_DIR}/proxy"
echo -e "${GREEN}  ✓ Imagen ${IMAGE_NAME} construida${RESET}"

# ── Paso 2: Cargar imagen en el cluster Kind ─────────────────
# Kind necesita que las imágenes locales se carguen explícitamente
# porque los nodos Kind no tienen acceso al Docker del host
echo -e "${YELLOW}  → Cargando imagen en cluster Kind...${RESET}"
kind load docker-image "${IMAGE_NAME}" --name "${CLUSTER_NAME}"
echo -e "${GREEN}  ✓ Imagen cargada en cluster Kind${RESET}"

# ── Paso 3: Aplicar Deployment + Service ──────────────────────
echo -e "${YELLOW}  → Desplegando proxy en namespace llm-serving...${RESET}"
kubectl apply -f "${SCRIPT_DIR}/proxy-deployment.yaml"

# ── Paso 4: Esperar a que el rollout termine ──────────────────
echo -e "${YELLOW}  → Esperando a que el proxy esté listo...${RESET}"
kubectl rollout status deployment/llm-proxy -n llm-serving --timeout=120s

# ── Resultado ─────────────────────────────────────────────────
echo ""
echo -e "${GREEN}  ✓ Step 07 completado — Pipeline completo desplegado${RESET}"
echo ""
echo -e "${CYAN}  Pipeline: Presidio → LLM Guard → Ollama → LangFuse${RESET}"
echo -e "${CYAN}  Proxy API:  http://localhost:8080${RESET}"
echo -e "${CYAN}  NodePort:   http://localhost:30080${RESET}"
echo ""
echo -e "${YELLOW}  Test rápido:${RESET}"
echo -e "${YELLOW}  curl -s http://localhost:8080/v1/chat/completions \\${RESET}"
echo -e "${YELLOW}    -H 'Content-Type: application/json' \\${RESET}"
echo -e "${YELLOW}    -d '{\"model\":\"llama3.2:1b\",\"messages\":[{\"role\":\"user\",\"content\":\"Hola\"}]}'${RESET}"
