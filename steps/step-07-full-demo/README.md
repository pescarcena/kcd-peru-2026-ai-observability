# Step 07 — Pipeline Completo de Observabilidad y Seguridad

## ¿Qué es el Pipeline Completo?

El pipeline completo conecta **todos los componentes** que desplegamos en los steps anteriores en un flujo end-to-end. Un **proxy FastAPI** orquesta cada request a través de múltiples capas de protección y observabilidad antes de llegar al modelo LLM.

Cada componente agrega una capa de defensa:

1. **Presidio** — Detecta y anonimiza información personal (PII) antes de que llegue al modelo
2. **LLM Guard** — Evalúa el prompt buscando ataques (prompt injection, jailbreak, toxicidad)
3. **Ollama** — Ejecuta la inferencia del modelo LLM (llama3.2:1b)
4. **LangFuse** — Registra trazas completas para análisis posterior (tokens, latencia, riesgo)

El proxy expone métricas Prometheus en `/metrics` que alimentan los dashboards de Grafana.

## Arquitectura

```
┌─────────────────────────────────────────────────────────────────────┐
│                        KUBERNETES CLUSTER                          │
│                        (Kind + OrbStack)                           │
│                                                                    │
│  ┌───────────────────────────────────────────────────────────┐     │
│  │  namespace: llm-serving                                   │     │
│  │                                                           │     │
│  │  ┌─────────────────────────────────────────────────┐      │     │
│  │  │  LLM Proxy (FastAPI) :8080                      │      │     │
│  │  │  Orquesta todo el pipeline                      │      │     │
│  │  └──────┬──────────┬──────────┬──────────┬─────────┘      │     │
│  │         │          │          │          │                 │     │
│  │         ▼          │          │          │                 │     │
│  │  ┌──────────┐      │          │          │                 │     │
│  │  │ Ollama   │      │          │          │                 │     │
│  │  │ :11434   │      │          │          │                 │     │
│  │  │ llama3.2 │      │          │          │                 │     │
│  │  └──────────┘      │          │          │                 │     │
│  └────────────────────┼──────────┼──────────┼─────────────────┘     │
│                       │          │          │                       │
│  ┌────────────────────┼──────────┼──────────┼─────────────────┐     │
│  │  namespace: security          │          │                 │     │
│  │                    │          │          │                 │     │
│  │         ┌──────────▼───┐  ┌───▼────────┐│                 │     │
│  │         │ Presidio     │  │ LLM Guard  ││                 │     │
│  │         │ Analyzer     │  │ :8000      ││                 │     │
│  │         │ :5001        │  │ Prompt     ││                 │     │
│  │         │ Anonymizer   │  │ Injection  ││                 │     │
│  │         │ :5002        │  │ Jailbreak  ││                 │     │
│  │         └──────────────┘  └────────────┘│                 │     │
│  └──────────────────────────────────────────┘                 │     │
│                                             │                       │
│  ┌──────────────────────────────────────────┼─────────────────┐     │
│  │  namespace: observability                │                 │     │
│  │                                          │                 │     │
│  │  ┌──────────────┐  ┌───────────┐  ┌─────▼────────┐        │     │
│  │  │ Prometheus   │  │ Grafana   │  │ LangFuse     │        │     │
│  │  │ :9090        │  │ :3001     │  │ :3000        │        │     │
│  │  │ Scrape       │  │ Dashboards│  │ Trazas LLM   │        │     │
│  │  │ /metrics     │  │           │  │              │        │     │
│  │  └──────────────┘  └───────────┘  └──────────────┘        │     │
│  └────────────────────────────────────────────────────────────┘     │
│                                                                    │
└─────────────────────────────────────────────────────────────────────┘

  Flujo de un request:

  Usuario                                                    LLM
    │                                                         │
    │  POST /v1/chat/completions                              │
    ▼                                                         │
  ┌──────┐    ┌──────────┐    ┌───────────┐    ┌──────────┐   │
  │Proxy │───▶│ Presidio │───▶│ LLM Guard │───▶│ Ollama   │───┘
  │      │    │ (PII)    │    │ (Security)│    │ (LLM)    │
  │      │◀───│          │◀───│           │◀───│          │
  └──┬───┘    └──────────┘    └───────────┘    └──────────┘
     │
     │  Registra traza
     ▼
  ┌──────────┐
  │ LangFuse │
  │ (Trazas) │
  └──────────┘
```

## Lo que vas a ver

- El proxy se construye como imagen Docker y se carga en el cluster Kind
- Un Deployment y Service exponen el proxy en el puerto 8080 (NodePort 30080)
- Cada request pasa por las 4 capas del pipeline
- Los headers de respuesta incluyen `X-Risk-Score`, `X-PII-Detected`, `X-Tokens-Used`
- Si un request es peligroso (risk score > 0.7), se bloquea con HTTP 403
- Las métricas Prometheus se actualizan en tiempo real en `/metrics`
- LangFuse registra cada traza para análisis posterior

## Comandos

```bash
make step-07
```

## Verificación

```bash
make verify-07
```
