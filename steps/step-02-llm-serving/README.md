# Step 02 — LLM Serving con Ollama

## ¿Qué es Ollama?

**Ollama** es un runtime para ejecutar LLMs de forma local. Empaqueta modelos como Llama 3.1, Mistral y Phi en un formato optimizado, expone una API compatible con OpenAI, y maneja automáticamente la cuantización y aceleración por hardware. En Apple Silicon, utiliza el GPU integrado vía Metal para inferencia acelerada.

## ¿Por qué lo usamos aquí?

Necesitamos servir un LLM **100% offline** dentro de nuestro cluster Kubernetes, con una API compatible con OpenAI para que el resto del stack (LangFuse, proxy) se integre sin fricción. Ollama nos da exactamente eso: un servidor de inferencia ligero que corre en ARM64 y expone `/v1/chat/completions`.

## Arquitectura

```
┌─────────────────────────────────────────────────────┐
│  Cluster Kubernetes (Kind)                          │
│                                                     │
│  namespace: llm-serving                             │
│  ┌───────────────────────────────────────────────┐  │
│  │                                               │  │
│  │  ┌─────────────┐     ┌───────────────────┐   │  │
│  │  │  Ollama Pod  │────▶│  Service (ClusterIP)│  │  │
│  │  │  llama3.2:1b │     │  :11434             │  │  │
│  │  │  ARM64       │     └───────────────────┘   │  │
│  │  └─────────────┘                              │  │
│  │        │                                      │  │
│  │        ▼                                      │  │
│  │  API OpenAI-compatible                        │  │
│  │  POST /v1/chat/completions                    │  │
│  │  POST /api/generate                           │  │
│  └───────────────────────────────────────────────┘  │
│                                                     │
│  Host: Metal GPU acceleration (Apple Silicon)       │
└─────────────────────────────────────────────────────┘
```

## Lo que vas a ver

- Ollama se despliega como un Deployment en el namespace `llm-serving`
- El modelo `llama3.2:1b` se descarga automáticamente (si no está cacheado)
- Un Service expone el endpoint de inferencia internamente
- Un curl al endpoint devuelve una respuesta del modelo con tok/s

## Comandos

```bash
make step-02
```

## Verificación

```bash
make verify-02
```
