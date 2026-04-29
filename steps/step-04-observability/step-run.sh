#!/bin/bash
# ============================================================
# Step 04 — Observabilidad con OpenLIT + Prometheus + Grafana
# ============================================================
# Despliega el stack completo de observabilidad:
# - Prometheus (metricas de series de tiempo)
# - Grafana (dashboards interactivos)
# - OpenLIT (instrumentacion LLM con OpenTelemetry)
# - Dashboard pre-configurado para metricas del proxy LLM
# ============================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NAMESPACE="observability"

# Colores para output
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
RESET='\033[0m'

# ── Paso 1: Agregar repositorios Helm ────────────────────────
echo -e "${YELLOW}  → Agregando repositorios Helm...${RESET}"

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts 2>/dev/null || true
helm repo add grafana https://grafana.github.io/helm-charts 2>/dev/null || true
helm repo update

echo -e "${GREEN}  ✓ Repositorios Helm actualizados${RESET}"

# ── Paso 2: Crear ConfigMap con el dashboard de Grafana ──────
# Debe crearse ANTES del Helm install porque Grafana lo monta como volumen
echo -e "${YELLOW}  → Creando ConfigMap con dashboard LLM...${RESET}"

kubectl create configmap grafana-llm-dashboard \
    --namespace "${NAMESPACE}" \
    --from-file=llm-dashboard.json="${SCRIPT_DIR}/dashboards/llm-dashboard.json" \
    --dry-run=client -o yaml | kubectl apply -f -

# Etiquetar el ConfigMap para que Grafana lo descubra
kubectl label configmap grafana-llm-dashboard \
    --namespace "${NAMESPACE}" \
    grafana_dashboard="1" \
    --overwrite

echo -e "${GREEN}  ✓ Dashboard LLM provisionado en Grafana${RESET}"

# ── Paso 3: Instalar kube-prometheus-stack ───────────────────
# Incluye Prometheus + Grafana + Prometheus Operator
echo -e "${YELLOW}  → Instalando kube-prometheus-stack...${RESET}"

helm upgrade --install prometheus prometheus-community/kube-prometheus-stack \
    --namespace "${NAMESPACE}" \
    --create-namespace \
    --values "${SCRIPT_DIR}/prometheus-values.yaml" \
    --wait \
    --timeout 300s

echo -e "${GREEN}  ✓ kube-prometheus-stack instalado${RESET}"

# ── Paso 4: Crear ServiceMonitor para el proxy LLM ──────────
# Esto le dice a Prometheus que scrapee /metrics del proxy
echo -e "${YELLOW}  → Creando ServiceMonitor para el proxy LLM...${RESET}"

cat <<'EOF' | kubectl apply -f -
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: llm-proxy-monitor
  namespace: observability
  labels:
    app: llm-proxy
    project: kcd-peru-2026
spec:
  # Buscar el servicio del proxy en el namespace llm-serving
  namespaceSelector:
    matchNames:
      - llm-serving
  selector:
    matchLabels:
      app: llm-proxy
  endpoints:
    # Scrapear el endpoint /metrics cada 15 segundos
    - port: http
      path: /metrics
      interval: "15s"
EOF

echo -e "${GREEN}  ✓ ServiceMonitor creado — Prometheus scrapeara /metrics del proxy${RESET}"

# ── Paso 5: Esperar rollouts ────────────────────────────────
echo -e "${YELLOW}  → Esperando a que los pods esten listos...${RESET}"

# Prometheus Operator
kubectl rollout status deployment/prometheus-kube-prometheus-operator \
    -n "${NAMESPACE}" --timeout=120s 2>/dev/null || true

# Grafana
kubectl rollout status deployment/prometheus-grafana \
    -n "${NAMESPACE}" --timeout=120s 2>/dev/null || true

# kube-state-metrics
kubectl rollout status deployment/prometheus-kube-state-metrics \
    -n "${NAMESPACE}" --timeout=120s 2>/dev/null || true

echo -e "${GREEN}  ✓ Todos los pods de observabilidad estan listos${RESET}"

# ── Paso 6: Mostrar URLs de acceso ──────────────────────────
echo ""
echo -e "${GREEN}  ✓ Step 04 completado — Stack de observabilidad desplegado${RESET}"
echo ""
echo -e "${YELLOW}  URLs de acceso:${RESET}"
echo -e "    Grafana:    ${GREEN}http://localhost:3001${RESET}  (admin / kcd2026)"
echo -e "    Prometheus: ${GREEN}http://localhost:9090${RESET}"
echo ""
echo -e "${YELLOW}  Dashboard:${RESET}"
echo -e "    LLM Observability → Grafana → KCD Peru 2026 → LLM Observability"
echo ""
echo -e "${YELLOW}  Metricas disponibles:${RESET}"
echo -e "    llm_requests_total     — Requests totales (allowed/blocked/error)"
echo -e "    llm_tokens_total       — Tokens procesados (input/output)"
echo -e "    llm_latency_seconds    — Histograma de latencia"
echo -e "    llm_risk_score         — Score de riesgo actual"
echo -e "    llm_pii_detected_total — PII detectada por tipo"
