# Step 06 — Anonimización de PII con Microsoft Presidio

## ¿Qué es Presidio?

**Microsoft Presidio** es un framework open source para detección y anonimización de PII (Personally Identifiable Information). Usa NLP y reglas para identificar nombres, emails, números de tarjeta, teléfonos, direcciones IP y más, reemplazándolos con tokens genéricos antes de que lleguen al LLM.

## ¿Por qué lo usamos aquí?

Los usuarios pueden inadvertidamente incluir datos personales en sus prompts. Sin anonimización, esos datos llegan al modelo y pueden quedar en logs, trazas o respuestas. Presidio actúa como primera capa de defensa, sanitizando el input antes de cualquier procesamiento.

## Arquitectura

```
┌──────────────────────────────────────────────────────────────────┐
│  Cluster Kubernetes (Kind)                                       │
│                                                                  │
│  namespace: security                                             │
│  ┌────────────────────────────────────────────────────────────┐  │
│  │                                                            │  │
│  │  ┌─────────────────────┐     ┌──────────────────────────┐ │  │
│  │  │  Presidio Analyzer   │     │  Presidio Anonymizer      │ │  │
│  │  │  :5001               │     │  :5002                    │ │  │
│  │  │  Detecta PII en      │────▶│  Reemplaza PII con       │ │  │
│  │  │  texto usando NLP    │     │  tokens genéricos         │ │  │
│  │  └─────────────────────┘     └──────────────────────────┘ │  │
│  │         ▲                              │                   │  │
│  │         │                              ▼                   │  │
│  │   Texto con PII                  Texto anonimizado         │  │
│  │   "Soy Juan, mi email            "<PERSON>, mi email      │  │
│  │    es juan@mail.com"               es <EMAIL_ADDRESS>"     │  │
│  └────────────────────────────────────────────────────────────┘  │
│                                                                  │
│  Flujo del pipeline:                                             │
│                                                                  │
│  Usuario ──▶ Presidio ──▶ LLM Guard ──▶ Proxy ──▶ Ollama       │
│              (PII)        (seguridad)    (trazas)  (inferencia)  │
│              Step 06      Step 05        Step 07   Step 02       │
└──────────────────────────────────────────────────────────────────┘
```

## Lo que vas a ver

- Dos contenedores corren en un mismo pod: **Analyzer** (detecta PII) y **Anonymizer** (la reemplaza)
- Dos Services exponen cada contenedor internamente en el cluster
- Un texto de prueba con nombre, email y tarjeta de crédito es analizado y anonimizado
- El resultado muestra los datos sensibles reemplazados por etiquetas como `<PERSON>`, `<EMAIL_ADDRESS>`, `<CREDIT_CARD>`

## Comandos

```bash
make step-06
```

## Verificación

```bash
make verify-06
```
