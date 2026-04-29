# ============================================================
# KCD PERU 2026 — LLM Observability, Security & Kubernetes
# Makefile Maestro — Orquesta todos los steps de la demo
# ============================================================

.PHONY: help pre-check setup clean status logs open \
        step-01 step-02 step-03 step-04 step-05 step-06 step-07 \
        verify-01 verify-02 verify-03 verify-04 verify-05 verify-06 verify-07 verify-all \
        demo-attack demo-pii demo-tokens demo-full

# ── Colores ANSI ──────────────────────────────────────────────
GREEN  := \033[0;32m
RED    := \033[0;31m
YELLOW := \033[0;33m
CYAN   := \033[0;36m
BOLD   := \033[1m
RESET  := \033[0m

# ── Configuración ────────────────────────────────────────────
CLUSTER_NAME   := kcd-peru-2026
KUBECONFIG     := $(HOME)/.kube/config
SHELL          := /bin/bash

# ============================================================
# AYUDA
# ============================================================

help: ## 📖 Muestra todos los comandos disponibles
	@echo ""
	@echo "$(BOLD)$(CYAN)╔══════════════════════════════════════════════════════════════╗$(RESET)"
	@echo "$(BOLD)$(CYAN)║   KCD PERU 2026 — LLM Observability, Security & K8s        ║$(RESET)"
	@echo "$(BOLD)$(CYAN)╚══════════════════════════════════════════════════════════════╝$(RESET)"
	@echo ""
	@echo "$(BOLD)$(GREEN)  Setup progresivo (ejecutar en orden):$(RESET)"
	@echo "    make step-01        🏗️  Crea cluster Kind + namespaces"
	@echo "    make step-02        🤖 Despliega LLMKube + Metal Agent"
	@echo "    make step-03        🔍 Despliega LangFuse (trazas)"
	@echo "    make step-04        📊 Despliega Observabilidad (OpenLIT + Grafana)"
	@echo "    make step-05        🛡️  Despliega LLM Guard (seguridad)"
	@echo "    make step-06        🔒 Despliega Presidio (anonimización PII)"
	@echo "    make step-07        🚀 Despliega proxy + pipeline completo"
	@echo ""
	@echo "$(BOLD)$(YELLOW)  Verificación:$(RESET)"
	@echo "    make verify-01..07  ✅ Verifica cada step individualmente"
	@echo "    make verify-all     ✅ Verifica todos los steps en secuencia"
	@echo ""
	@echo "$(BOLD)$(RED)  Demos en vivo:$(RESET)"
	@echo "    make demo-attack    💥 Ejecuta ataque de prompt injection"
	@echo "    make demo-pii       🕵️  Demo de anonimización PII"
	@echo "    make demo-tokens    📈 Abre LangFuse + Grafana"
	@echo "    make demo-full      🎬 Ejecuta live-demo.sh completo"
	@echo ""
	@echo "$(BOLD)$(CYAN)  Utilidades:$(RESET)"
	@echo "    make pre-check      🔎 Valida prerequisitos"
	@echo "    make setup          ⚡ Ejecuta step-01 a step-07 completo"
	@echo "    make status         📋 Estado de todos los pods"
	@echo "    make logs           📝 Tail de logs del proxy"
	@echo "    make open           🌐 Abre LangFuse + Grafana en browser"
	@echo "    make clean          🧹 Destruye el cluster completo"
	@echo ""

# ============================================================
# PREREQUISITOS
# ============================================================

pre-check: ## 🔎 Valida prerequisitos antes de la charla
	@echo "$(BOLD)$(CYAN)🔎 [PRE-CHECK] Validando prerequisitos...$(RESET)"
	@bash demo-scripts/00-pre-check.sh

# ============================================================
# STEPS PROGRESIVOS
# ============================================================

step-01: ## 🏗️  Crea cluster Kind + namespaces
	@echo ""
	@echo "$(BOLD)$(GREEN)╔══════════════════════════════════════════════════════════════╗$(RESET)"
	@echo "$(BOLD)$(GREEN)║  🏗️  [STEP 01] Creando cluster Kubernetes con Kind           ║$(RESET)"
	@echo "$(BOLD)$(GREEN)╚══════════════════════════════════════════════════════════════╝$(RESET)"
	@echo ""
	@bash steps/step-01-cluster/step-run.sh

step-02: ## 🤖 Despliega LLMKube + Metal Agent
	@echo ""
	@echo "$(BOLD)$(GREEN)╔══════════════════════════════════════════════════════════════╗$(RESET)"
	@echo "$(BOLD)$(GREEN)║  🤖 [STEP 02] Desplegando LLMKube + Metal Agent              ║$(RESET)"
	@echo "$(BOLD)$(GREEN)╚══════════════════════════════════════════════════════════════╝$(RESET)"
	@echo ""
	@bash steps/step-02-llm-serving/step-run.sh

step-03: ## 🔍 Despliega LangFuse (trazas)
	@echo ""
	@echo "$(BOLD)$(GREEN)╔══════════════════════════════════════════════════════════════╗$(RESET)"
	@echo "$(BOLD)$(GREEN)║  🔍 [STEP 03] Desplegando LangFuse — Trazas de LLM           ║$(RESET)"
	@echo "$(BOLD)$(GREEN)╚══════════════════════════════════════════════════════════════╝$(RESET)"
	@echo ""
	@bash steps/step-03-langfuse/step-run.sh

step-04: ## 📊 Despliega Observabilidad (OpenLIT + Grafana)
	@echo ""
	@echo "$(BOLD)$(GREEN)╔══════════════════════════════════════════════════════════════╗$(RESET)"
	@echo "$(BOLD)$(GREEN)║  📊 [STEP 04] Desplegando Observabilidad — OpenLIT + Grafana  ║$(RESET)"
	@echo "$(BOLD)$(GREEN)╚══════════════════════════════════════════════════════════════╝$(RESET)"
	@echo ""
	@bash steps/step-04-observability/step-run.sh

step-05: ## 🛡️  Despliega LLM Guard (seguridad)
	@echo ""
	@echo "$(BOLD)$(GREEN)╔══════════════════════════════════════════════════════════════╗$(RESET)"
	@echo "$(BOLD)$(GREEN)║  🛡️  [STEP 05] Desplegando LLM Guard — Seguridad de Prompts   ║$(RESET)"
	@echo "$(BOLD)$(GREEN)╚══════════════════════════════════════════════════════════════╝$(RESET)"
	@echo ""
	@bash steps/step-05-llm-guard/step-run.sh

step-06: ## 🔒 Despliega Presidio (anonimización PII)
	@echo ""
	@echo "$(BOLD)$(GREEN)╔══════════════════════════════════════════════════════════════╗$(RESET)"
	@echo "$(BOLD)$(GREEN)║  🔒 [STEP 06] Desplegando Presidio — Anonimización PII        ║$(RESET)"
	@echo "$(BOLD)$(GREEN)╚══════════════════════════════════════════════════════════════╝$(RESET)"
	@echo ""
	@bash steps/step-06-presidio/step-run.sh

step-07: ## 🚀 Despliega proxy + pipeline completo
	@echo ""
	@echo "$(BOLD)$(GREEN)╔══════════════════════════════════════════════════════════════╗$(RESET)"
	@echo "$(BOLD)$(GREEN)║  🚀 [STEP 07] Desplegando Pipeline Completo                   ║$(RESET)"
	@echo "$(BOLD)$(GREEN)╚══════════════════════════════════════════════════════════════╝$(RESET)"
	@echo ""
	@bash steps/step-07-full-demo/step-run.sh

# ============================================================
# VERIFICACIÓN
# ============================================================

verify-01: ## ✅ Verifica step 01
	@echo "$(BOLD)$(YELLOW)✅ [VERIFY 01] Verificando cluster...$(RESET)"
	@bash steps/step-01-cluster/step-verify.sh

verify-02: ## ✅ Verifica step 02
	@echo "$(BOLD)$(YELLOW)✅ [VERIFY 02] Verificando LLMKube...$(RESET)"
	@bash steps/step-02-llm-serving/step-verify.sh

verify-03: ## ✅ Verifica step 03
	@echo "$(BOLD)$(YELLOW)✅ [VERIFY 03] Verificando LangFuse...$(RESET)"
	@bash steps/step-03-langfuse/step-verify.sh

verify-04: ## ✅ Verifica step 04
	@echo "$(BOLD)$(YELLOW)✅ [VERIFY 04] Verificando Observabilidad...$(RESET)"
	@bash steps/step-04-observability/step-verify.sh

verify-05: ## ✅ Verifica step 05
	@echo "$(BOLD)$(YELLOW)✅ [VERIFY 05] Verificando LLM Guard...$(RESET)"
	@bash steps/step-05-llm-guard/step-verify.sh

verify-06: ## ✅ Verifica step 06
	@echo "$(BOLD)$(YELLOW)✅ [VERIFY 06] Verificando Presidio...$(RESET)"
	@bash steps/step-06-presidio/step-verify.sh

verify-07: ## ✅ Verifica step 07
	@echo "$(BOLD)$(YELLOW)✅ [VERIFY 07] Verificando pipeline completo...$(RESET)"
	@bash steps/step-07-full-demo/step-verify.sh

verify-all: verify-01 verify-02 verify-03 verify-04 verify-05 verify-06 verify-07 ## ✅ Verifica todos los steps
	@echo ""
	@echo "$(BOLD)$(GREEN)🎉 ¡Todos los steps verificados correctamente!$(RESET)"

# ============================================================
# DEMOS EN VIVO
# ============================================================

demo-attack: ## 💥 Ejecuta ataque de prompt injection en vivo
	@echo "$(BOLD)$(RED)💥 [DEMO] Ejecutando ataque de prompt injection...$(RESET)"
	@bash demo-scripts/attack-demo.sh

demo-pii: ## 🕵️  Demo de anonimización PII
	@echo "$(BOLD)$(CYAN)🕵️  [DEMO] Ejecutando demo de anonimización PII...$(RESET)"
	@bash demo-scripts/pii-demo.sh

demo-tokens: ## 📈 Abre LangFuse + Grafana
	@echo "$(BOLD)$(CYAN)📈 [DEMO] Abriendo dashboards...$(RESET)"
	@echo "$(YELLOW)  → LangFuse:  http://localhost:3000  (admin@kcd-peru.local / Kcd2026!demo)$(RESET)"
	@echo "$(YELLOW)  → Grafana:   http://localhost:3001  (admin / kcd2026)$(RESET)"
	@open http://localhost:3000 2>/dev/null || true
	@open http://localhost:3001 2>/dev/null || true

demo-full: ## 🎬 Ejecuta live-demo.sh completo
	@echo "$(BOLD)$(GREEN)🎬 [DEMO] Iniciando demo completo...$(RESET)"
	@bash demo-scripts/live-demo.sh

# ============================================================
# UTILIDADES
# ============================================================

setup: step-01 step-02 step-03 step-04 step-05 step-06 step-07 ## ⚡ Ejecuta todos los steps en secuencia
	@echo ""
	@echo "$(BOLD)$(GREEN)╔══════════════════════════════════════════════════════════════╗$(RESET)"
	@echo "$(BOLD)$(GREEN)║  🎉 ¡Stack completo desplegado exitosamente!                  ║$(RESET)"
	@echo "$(BOLD)$(GREEN)╚══════════════════════════════════════════════════════════════╝$(RESET)"
	@echo ""
	@echo "$(CYAN)  LangFuse:  http://localhost:3000$(RESET)"
	@echo "$(CYAN)  Grafana:   http://localhost:3001$(RESET)"
	@echo "$(CYAN)  Proxy API: http://localhost:8080$(RESET)"
	@echo ""

status: ## 📋 Estado de todos los pods
	@echo "$(BOLD)$(CYAN)📋 [STATUS] Pods en todos los namespaces...$(RESET)"
	@echo ""
	@kubectl get pods -A --sort-by=.metadata.namespace 2>/dev/null || echo "$(RED)  ✗ No se pudo conectar al cluster$(RESET)"

logs: ## 📝 Tail de logs del proxy
	@echo "$(BOLD)$(CYAN)📝 [LOGS] Logs del proxy en tiempo real (Ctrl+C para salir)...$(RESET)"
	@kubectl logs -f -l app=llm-proxy -n llm-serving --tail=50 2>/dev/null || echo "$(RED)  ✗ Proxy no encontrado$(RESET)"

open: ## 🌐 Abre LangFuse + Grafana en browser
	@echo "$(BOLD)$(CYAN)🌐 Abriendo interfaces web...$(RESET)"
	@echo ""
	@echo "$(YELLOW)  → LangFuse:  http://localhost:3000$(RESET)"
	@echo "$(YELLOW)    Email: admin@kcd-peru.local  |  Password: Kcd2026!demo$(RESET)"
	@echo ""
	@echo "$(YELLOW)  → Grafana:   http://localhost:3001$(RESET)"
	@echo "$(YELLOW)    Usuario: admin  |  Password: kcd2026$(RESET)"
	@echo ""
	@open http://localhost:3000 2>/dev/null || true
	@open http://localhost:3001 2>/dev/null || true

clean: ## 🧹 Destruye el cluster completo
	@echo ""
	@echo "$(BOLD)$(RED)╔══════════════════════════════════════════════════════════════╗$(RESET)"
	@echo "$(BOLD)$(RED)║  🧹 Destruyendo cluster $(CLUSTER_NAME)...                     ║$(RESET)"
	@echo "$(BOLD)$(RED)╚══════════════════════════════════════════════════════════════╝$(RESET)"
	@echo ""
	@kind delete cluster --name $(CLUSTER_NAME) 2>/dev/null && \
		echo "$(GREEN)  ✓ Cluster eliminado$(RESET)" || \
		echo "$(YELLOW)  ⚠ Cluster no existía$(RESET)"
	@echo "$(GREEN)  ✓ Limpieza completa$(RESET)"
