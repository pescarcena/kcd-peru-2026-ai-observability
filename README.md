# KCD Peru 2026 — LLM Observability, Security & Kubernetes

> Demo técnica en vivo: Observabilidad, seguridad y despliegue de LLMs en Kubernetes usando herramientas 100% open source.

## Arquitectura

```
┌─────────────────────────────────────────────────────────────────────┐
│                    MacBook Pro M4 Max + OrbStack                   │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │                  Kind Cluster (kcd-peru-2026)                 │  │
│  │                                                               │  │
│  │  ┌─────────────── llm-serving ──────────────────────────┐    │  │
│  │  │                                                       │    │  │
│  │  │  ┌──────────┐    ┌──────────────────────────────┐    │    │  │
│  │  │  │  Ollama   │◄───│  LLM Proxy (FastAPI)         │    │    │  │
│  │  │  │ llama3.2  │    │  Pipeline:                    │    │    │  │
│  │  │  └──────────┘    │  Presidio→Guard→LLM→LangFuse │    │    │  │
│  │  │                   └──────────────────────────────┘    │    │  │
│  │  └───────────────────────────────────────────────────────┘    │  │
│  │                                                               │  │
│  │  ┌─────────── observability ────────────┐                    │  │
│  │  │  LangFuse │ Prometheus │ Grafana     │                    │  │
│  │  │  OpenLIT  │ Dashboards │ Alertas     │                    │  │
│  │  └──────────────────────────────────────┘                    │  │
│  │                                                               │  │
│  │  ┌─────────── security ─────────────────┐                    │  │
│  │  │  Presidio (PII)  │  LLM Guard        │                    │  │
│  │  │  Analyzer+Anon   │  Prompt Security   │                    │  │
│  │  └──────────────────────────────────────┘                    │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  Puertos: :8080 API  :3000 LangFuse  :3001 Grafana  :9090 Prom    │
└─────────────────────────────────────────────────────────────────────┘
```

## Prerequisitos

| Herramienta | Versión mínima | Propósito |
|-------------|---------------|-----------|
| **OrbStack** | 1.0+ | Runtime de containers para macOS (reemplaza Docker Desktop) |
| **Kind** | 0.20+ | Crea clusters Kubernetes en containers |
| **kubectl** | 1.28+ | CLI de Kubernetes |
| **Helm** | 3.12+ | Package manager de Kubernetes |
| **curl** | cualquiera | Para tests de endpoints |

### Instalación rápida (macOS)

```bash
# OrbStack (runtime de containers)
brew install orbstack

# Herramientas de Kubernetes
brew install kind kubectl helm
```

## Quickstart

```bash
# Validar prerequisitos
make pre-check

# Desplegar TODO el stack (~5 minutos)
make setup

# O paso a paso:
make step-01    # Cluster Kind
make step-02    # Ollama (LLM)
make step-03    # LangFuse (trazas)
make step-04    # Prometheus + Grafana
make step-05    # LLM Guard (seguridad)
make step-06    # Presidio (PII)
make step-07    # Proxy + pipeline
```

## Steps de la presentación

| Step | Tecnología | Descripción |
|------|-----------|-------------|
| 01 | Kind + OrbStack | Cluster Kubernetes local ARM64 |
| 02 | Ollama | Servidor de inferencia LLM |
| 03 | LangFuse | Trazas y análisis de tokens |
| 04 | OpenLIT + Prometheus + Grafana | Métricas e infraestructura |
| 05 | LLM Guard | Seguridad de prompts (injection, jailbreak) |
| 06 | Presidio | Anonimización de PII |
| 07 | Proxy FastAPI | Pipeline completo integrado |

## Demos en vivo

```bash
make demo-attack    # 💥 Prompt injection en vivo
make demo-pii       # 🕵️  Anonimización de PII
make demo-tokens    # 📈 Dashboards de observabilidad
make demo-full      # 🎬 Demo completo interactivo
```

## URLs de los servicios

| Servicio | URL | Credenciales |
|----------|-----|-------------|
| Proxy API | http://localhost:8080 | — |
| LangFuse | http://localhost:3000 | `admin@kcd-peru.local` / `Kcd2026!demo` |
| Grafana | http://localhost:3001 | `admin` / `kcd2026` |
| Prometheus | http://localhost:9090 | — |

> **API Keys de LangFuse** (usadas por el proxy para enviar traces):
> - Public Key: `pk-lf-kcd-demo`
> - Secret Key: `sk-lf-kcd-demo-2026`

## Limpieza

```bash
make clean    # Destruye el cluster completo
```

## Estructura del repositorio

```
├── Makefile                    # Orquestador maestro
├── steps/
│   ├── step-01-cluster/        # Kind + namespaces
│   ├── step-02-llm-serving/    # Ollama
│   ├── step-03-langfuse/       # LangFuse
│   ├── step-04-observability/  # OpenLIT + Prometheus + Grafana
│   ├── step-05-llm-guard/      # Seguridad de prompts
│   ├── step-06-presidio/       # Anonimización PII
│   └── step-07-full-demo/      # Proxy + pipeline completo
├── demo-scripts/               # Scripts para la presentación en vivo
└── slides/                     # Outline de la presentación
```

---

**KCD Peru 2026** — Kubernetes Community Days Lima
