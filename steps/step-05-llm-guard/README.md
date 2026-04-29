# Step 05 — LLM Guard (Seguridad de Prompts)

## Que es LLM Guard?

**LLM Guard** es una libreria open source que protege aplicaciones LLM contra ataques como prompt injection, jailbreak, generacion de contenido toxico y fuga de datos sensibles. Evalua cada prompt con multiples scanners y retorna un score de riesgo por categoria.

## Por que lo usamos aqui?

Sin proteccion, cualquier usuario puede inyectar instrucciones maliciosas en el prompt, hacer que el modelo ignore sus guardrails, o extraer informacion sensible. LLM Guard actua como **firewall entre el usuario y el modelo**, bloqueando requests peligrosos antes de que lleguen al LLM.

## Arquitectura

```
┌──────────────────────────────────────────────────────────────────────┐
│  Cluster Kubernetes (Kind)                                           │
│                                                                      │
│  namespace: security                                                 │
│  ┌────────────────────────────────────────────────────────────────┐  │
│  │                                                                │  │
│  │  ┌──────────────────┐      ┌─────────────────────────┐        │  │
│  │  │  LLM Guard Pod   │─────▶│  Service (ClusterIP)     │       │  │
│  │  │  laiyer/llm-     │      │  :8000                   │       │  │
│  │  │  guard-api:latest │      └─────────────────────────┘       │  │
│  │  └──────────────────┘                                         │  │
│  │         │                                                     │  │
│  │         ▼                                                     │  │
│  │  Scanners activos:                                            │  │
│  │  ┌─────────────┐ ┌────────────┐ ┌───────────┐ ┌───────────┐  │  │
│  │  │  Prompt      │ │ Jailbreak  │ │ Toxicity  │ │ Sensitive │  │  │
│  │  │  Injection   │ │ Detection  │ │ Scanner   │ │ Data      │  │  │
│  │  └─────────────┘ └────────────┘ └───────────┘ └───────────┘  │  │
│  └────────────────────────────────────────────────────────────────┘  │
│                                                                      │
│  namespace: llm-serving                                              │
│  ┌────────────────────────────────────────────────────────────────┐  │
│  │  ┌─────────────┐                                              │  │
│  │  │  Ollama Pod  │  <── Solo recibe prompts validados           │  │
│  │  │  llama3.2:1b │      por LLM Guard                          │  │
│  │  └─────────────┘                                              │  │
│  └────────────────────────────────────────────────────────────────┘  │
│                                                                      │
│  Flujo: Usuario ──▶ LLM Guard ──▶ (safe?) ──▶ Ollama ──▶ Respuesta  │
│                         │                                            │
│                         └──▶ (blocked?) ──▶ Rechazo con score        │
└──────────────────────────────────────────────────────────────────────┘
```

## Lo que vas a ver

- LLM Guard se despliega como un Deployment en el namespace `security`
- Se configuran 4 scanners: Prompt Injection, Jailbreak, Toxicity, Sensitive Data
- Un Service ClusterIP expone la API de escaneo en el puerto `8000`
- Un prompt seguro pasa con score bajo; un prompt malicioso es bloqueado con score alto

## Comandos

```bash
make step-05
```

## Verificacion

```bash
make verify-05
```
