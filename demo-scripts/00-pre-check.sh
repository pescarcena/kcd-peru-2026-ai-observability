#!/bin/bash
# ============================================================
# Pre-Check — Valida prerequisitos antes de la charla
# ============================================================
# Ejecutar ANTES de la conferencia para asegurar que todo
# está instalado y funcionando correctamente.
# ============================================================
set -euo pipefail

# Colores
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

PASS=0
FAIL=0

echo ""
echo -e "${BOLD}${CYAN}╔══════════════════════════════════════════════════════════════╗${RESET}"
echo -e "${BOLD}${CYAN}║  🔎 PRE-CHECK — Validando prerequisitos                      ║${RESET}"
echo -e "${BOLD}${CYAN}║     KCD Peru 2026 — LLM Observability & Security             ║${RESET}"
echo -e "${BOLD}${CYAN}╚══════════════════════════════════════════════════════════════╝${RESET}"
echo ""

# ── Función de verificación ──────────────────────────────────
check_tool() {
    local name="$1"
    local cmd="$2"
    local version_flag="${3:---version}"

    if command -v "${cmd}" &> /dev/null; then
        local version
        version=$("${cmd}" ${version_flag} 2>&1 | head -1)
        echo -e "  ${GREEN}✓${RESET} ${name} instalado"
        echo -e "    ${CYAN}${version}${RESET}"
        ((PASS++))
    else
        echo -e "  ${RED}✗${RESET} ${name} NO encontrado"
        echo -e "    ${YELLOW}Instalar: https://github.com/${name}${RESET}"
        ((FAIL++))
    fi
}

# ── Verificar Docker / OrbStack ──────────────────────────────
echo -e "${BOLD}${YELLOW}  Container Runtime:${RESET}"
echo ""

if command -v docker &> /dev/null; then
    # Verificar que Docker está corriendo (no solo instalado)
    if docker info &> /dev/null; then
        DOCKER_VERSION=$(docker --version 2>&1 | head -1)
        echo -e "  ${GREEN}✓${RESET} Docker está corriendo"
        echo -e "    ${CYAN}${DOCKER_VERSION}${RESET}"
        ((PASS++))

        # Detectar si es OrbStack
        if docker info 2>/dev/null | grep -qi "orbstack"; then
            echo -e "  ${GREEN}✓${RESET} OrbStack detectado (rendimiento nativo ARM64)"
            ((PASS++))
        else
            echo -e "  ${YELLOW}⚠${RESET} Docker Desktop detectado (OrbStack recomendado para ARM64)"
        fi
    else
        echo -e "  ${RED}✗${RESET} Docker instalado pero NO corriendo"
        echo -e "    ${YELLOW}Iniciar Docker Desktop o OrbStack${RESET}"
        ((FAIL++))
    fi
else
    echo -e "  ${RED}✗${RESET} Docker NO encontrado"
    echo -e "    ${YELLOW}Instalar: https://orbstack.dev/ (recomendado) o Docker Desktop${RESET}"
    ((FAIL++))
fi

# ── Verificar herramientas CLI ───────────────────────────────
echo ""
echo -e "${BOLD}${YELLOW}  Herramientas CLI:${RESET}"
echo ""

check_tool "kind" "kind" "--version"
check_tool "kubectl" "kubectl" "version --client --short"
check_tool "helm" "helm" "version --short"
check_tool "curl" "curl" "--version"

# ── Verificar recursos del sistema ───────────────────────────
echo ""
echo -e "${BOLD}${YELLOW}  Recursos del sistema:${RESET}"
echo ""

# Memoria disponible (macOS)
if command -v sysctl &> /dev/null; then
    TOTAL_MEM_BYTES=$(sysctl -n hw.memsize 2>/dev/null || echo "0")
    TOTAL_MEM_GB=$((TOTAL_MEM_BYTES / 1073741824))
    if [ "${TOTAL_MEM_GB}" -ge 16 ]; then
        echo -e "  ${GREEN}✓${RESET} RAM: ${TOTAL_MEM_GB}GB (mínimo recomendado: 16GB)"
        ((PASS++))
    else
        echo -e "  ${YELLOW}⚠${RESET} RAM: ${TOTAL_MEM_GB}GB (recomendado: 16GB+)"
    fi
fi

# Arquitectura
ARCH=$(uname -m)
if [ "${ARCH}" = "arm64" ]; then
    echo -e "  ${GREEN}✓${RESET} Arquitectura: ${ARCH} (Apple Silicon — óptimo)"
    ((PASS++))
else
    echo -e "  ${YELLOW}⚠${RESET} Arquitectura: ${ARCH} (Apple Silicon recomendado)"
fi

# Espacio en disco
DISK_AVAIL=$(df -g / 2>/dev/null | awk 'NR==2 {print $4}' || echo "0")
if [ "${DISK_AVAIL}" -ge 10 ]; then
    echo -e "  ${GREEN}✓${RESET} Espacio disco: ${DISK_AVAIL}GB disponibles (mínimo: 10GB)"
    ((PASS++))
else
    echo -e "  ${YELLOW}⚠${RESET} Espacio disco: ${DISK_AVAIL}GB (recomendado: 10GB+)"
fi

# ── Resultado final ──────────────────────────────────────────
echo ""
echo -e "${BOLD}══════════════════════════════════════════════════════════════${RESET}"

if [ "${FAIL}" -eq 0 ]; then
    echo ""
    echo -e "  ${BOLD}${GREEN}🎉 ¡Todo listo! ${PASS} checks pasaron${RESET}"
    echo -e "  ${GREEN}   Puedes ejecutar: make setup${RESET}"
    echo ""
else
    echo ""
    echo -e "  ${BOLD}${RED}❌ ${FAIL} checks fallaron, ${PASS} pasaron${RESET}"
    echo -e "  ${YELLOW}   Corregir los errores antes de la demo${RESET}"
    echo ""
fi

exit ${FAIL}
