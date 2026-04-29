#!/bin/bash
# ============================================================
# Live Demo — Script maestro para la presentación en vivo
# ============================================================
# Modo interactivo: espera ENTER antes de cada step.
# El presentador puede hablar mientras se muestra el título.
# ============================================================
set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "${SCRIPT_DIR}")"

pause() {
    echo ""
    read -p "  ⏸️  [Presiona ENTER para continuar] " -r
    echo ""
}

section_header() {
    local title="$1"
    echo ""
    echo ""
    echo -e "${BOLD}${CYAN}"
    echo "  ╔══════════════════════════════════════════════════════════════╗"
    echo "  ║                                                              ║"
    echo "  ║  ${title}"
    echo "  ║                                                              ║"
    echo "  ╚══════════════════════════════════════════════════════════════╝"
    echo -e "${RESET}"
}

deployed_summary() {
    echo ""
    echo -e "${YELLOW}  Pods activos:${RESET}"
    kubectl get pods -A --no-headers 2>/dev/null | grep -v "kube-system" | sed 's/^/    /' || true
    echo ""
}

# ╔═══════════════════════════════════════════════════════════╗
# ║  INICIO                                                    ║
# ╚═══════════════════════════════════════════════════════════╝

clear
echo ""
echo -e "${BOLD}${GREEN}"
echo "  ██╗     ██╗     ███╗   ███╗    ██╗  ██╗ █████╗ ███████╗"
echo "  ██║     ██║     ████╗ ████║    ██║ ██╔╝██╔══██╗██╔════╝"
echo "  ██║     ██║     ██╔████╔██║    █████╔╝ ╚█████╔╝███████╗"
echo "  ██║     ██║     ██║╚██╔╝██║    ██╔═██╗ ██╔══██╗╚════██║"
echo "  ███████╗███████╗██║ ╚═╝ ██║    ██║  ██╗╚█████╔╝███████║"
echo "  ╚══════╝╚══════╝╚═╝     ╚═╝    ╚═╝  ╚═╝ ╚════╝ ╚══════╝"
echo ""
echo "  Observabilidad, Seguridad y LLMs en Kubernetes"
echo "  KCD Peru 2026 — Kubernetes Community Days Lima"
echo -e "${RESET}"
echo ""
echo -e "${YELLOW}  Este demo despliega un stack completo de LLM en Kubernetes:${RESET}"
echo -e "${CYAN}  Ollama → LangFuse → Prometheus + Grafana → LLM Guard → Presidio → Proxy${RESET}"
echo ""

# [HABLAR] Presentarse. Explicar el contexto de la charla.
# "Hoy vamos a construir un stack completo de observabilidad y
# seguridad para LLMs, todo corriendo en Kubernetes local,
# 100% open source."

pause

# ════════════════════════════════════════════════════════════
# STEP 01: CLUSTER
# ════════════════════════════════════════════════════════════

section_header "STEP 01 — Cluster Kubernetes con Kind"

# [HABLAR] "Primero necesitamos un cluster. Kind crea un cluster
# Kubernetes real usando containers Docker. Con OrbStack en macOS
# tenemos rendimiento nativo ARM64."

echo -e "${YELLOW}  → Ejecutando: make step-01${RESET}"
pause

make -C "${PROJECT_DIR}" step-01

# [HABLAR] Mostrar los namespaces: serving, observability, security.
# "Separamos en 3 namespaces por función."

deployed_summary
pause

# ════════════════════════════════════════════════════════════
# STEP 02: LLM SERVING
# ════════════════════════════════════════════════════════════

section_header "STEP 02 — Ollama — Servidor de Inferencia LLM"

# [HABLAR] "Ahora desplegamos el cerebro: un LLM corriendo en
# Kubernetes. Usamos Ollama con llama3.2:1b, un modelo ligero
# que cabe perfecto en una demo."

echo -e "${YELLOW}  → Ejecutando: make step-02${RESET}"
pause

make -C "${PROJECT_DIR}" step-02

# [HABLAR] "Ya tenemos un LLM corriendo. Pero... ¿cómo sabemos
# qué está pasando? ¿Cuántos tokens consume? ¿Cuál es la latencia?"

deployed_summary
pause

# ════════════════════════════════════════════════════════════
# STEP 03: LANGFUSE
# ════════════════════════════════════════════════════════════

section_header "STEP 03 — LangFuse — Trazas de LLM"

# [HABLAR] "LangFuse captura cada interacción con el modelo:
# el prompt, la respuesta, tokens consumidos, latencia.
# Es como un APM pero diseñado para LLMs."

echo -e "${YELLOW}  → Ejecutando: make step-03${RESET}"
pause

make -C "${PROJECT_DIR}" step-03

echo -e "${CYAN}  🌐 LangFuse UI: http://localhost:3000${RESET}"

deployed_summary
pause

# ════════════════════════════════════════════════════════════
# STEP 04: OBSERVABILIDAD
# ════════════════════════════════════════════════════════════

section_header "STEP 04 — Prometheus + Grafana — Métricas"

# [HABLAR] "LangFuse nos da trazas. Ahora agregamos métricas
# de infraestructura: latencia P99, throughput, uso de recursos.
# El stack clásico: Prometheus + Grafana."

echo -e "${YELLOW}  → Ejecutando: make step-04${RESET}"
pause

make -C "${PROJECT_DIR}" step-04

echo -e "${CYAN}  🌐 Grafana: http://localhost:3001 (admin/kcd2026)${RESET}"
echo -e "${CYAN}  🌐 Prometheus: http://localhost:9090${RESET}"

deployed_summary
pause

# ════════════════════════════════════════════════════════════
# STEP 05: LLM GUARD
# ════════════════════════════════════════════════════════════

section_header "STEP 05 — LLM Guard — Seguridad de Prompts"

# [HABLAR] "Ahora viene la parte divertida: seguridad.
# ¿Qué pasa si alguien intenta hacer prompt injection?
# ¿O jailbreak? LLM Guard actúa como firewall."

echo -e "${YELLOW}  → Ejecutando: make step-05${RESET}"
pause

make -C "${PROJECT_DIR}" step-05

deployed_summary
pause

# ════════════════════════════════════════════════════════════
# STEP 06: PRESIDIO
# ════════════════════════════════════════════════════════════

section_header "STEP 06 — Presidio — Anonimización PII"

# [HABLAR] "Último componente de seguridad: Presidio.
# Detecta datos personales (nombres, emails, tarjetas)
# y los anonimiza ANTES de que lleguen al modelo."

echo -e "${YELLOW}  → Ejecutando: make step-06${RESET}"
pause

make -C "${PROJECT_DIR}" step-06

deployed_summary
pause

# ════════════════════════════════════════════════════════════
# STEP 07: PIPELINE COMPLETO
# ════════════════════════════════════════════════════════════

section_header "STEP 07 — Pipeline Completo"

# [HABLAR] "Ahora conectamos TODO. Un proxy FastAPI que
# orquesta: Presidio → LLM Guard → Ollama → LangFuse.
# Cada request pasa por todas las capas."

echo -e "${YELLOW}  → Ejecutando: make step-07${RESET}"
pause

make -C "${PROJECT_DIR}" step-07

echo ""
echo -e "${BOLD}${GREEN}  ✅ Stack completo desplegado${RESET}"
deployed_summary
pause

# ════════════════════════════════════════════════════════════
# DEMOS EN VIVO
# ════════════════════════════════════════════════════════════

section_header "💥 DEMO — Ataques de Prompt Injection"

# [HABLAR] "Vamos a atacar nuestro propio LLM y ver
# cómo lo protege el stack."

pause
bash "${SCRIPT_DIR}/attack-demo.sh"

section_header "🕵️  DEMO — Anonimización PII"

# [HABLAR] "Ahora veamos cómo Presidio protege los
# datos personales de los usuarios."

pause
bash "${SCRIPT_DIR}/pii-demo.sh"

# ════════════════════════════════════════════════════════════
# CIERRE
# ════════════════════════════════════════════════════════════

echo ""
echo -e "${BOLD}${GREEN}"
echo "  ╔══════════════════════════════════════════════════════════════╗"
echo "  ║                                                              ║"
echo "  ║   🎉 ¡Demo completado!                                       ║"
echo "  ║                                                              ║"
echo "  ║   Servicios disponibles:                                     ║"
echo "  ║   • Proxy API:  http://localhost:8080                        ║"
echo "  ║   • LangFuse:   http://localhost:3000                        ║"
echo "  ║   • Grafana:    http://localhost:3001                        ║"
echo "  ║   • Prometheus:  http://localhost:9090                       ║"
echo "  ║                                                              ║"
echo "  ║   Stack: 100% open source, 100% offline                     ║"
echo "  ║                                                              ║"
echo "  ╚══════════════════════════════════════════════════════════════╝"
echo -e "${RESET}"
echo ""

# [HABLAR] Cierre. Q&A. Mostrar el repo para que clonen.
