# Step 03 — Observabilidad LLM con LangFuse

## ¿Que es LangFuse?

**LangFuse** es una plataforma open source de observabilidad para LLMs. Captura trazas completas de cada interaccion: prompts, respuestas, tokens consumidos, latencia y costos. Permite analizar patrones de uso, detectar anomalias y optimizar la experiencia. Se despliega dentro de Kubernetes como cualquier otro servicio, almacenando sus datos en PostgreSQL.

## ¿Por que lo usamos aqui?

Sin observabilidad especifica para LLMs, no sabemos cuantos tokens consume cada request, cual es la latencia real, ni si los prompts estan generando respuestas utiles. LangFuse nos da visibilidad completa sobre el comportamiento del modelo en produccion. Ademas, al ser open source, podemos correrlo 100% offline dentro de nuestro cluster sin depender de servicios en la nube.

## Arquitectura

```
┌─────────────────────────────────────────────────────────┐
│  Cluster Kubernetes (Kind)                              │
│                                                         │
│  namespace: observability                               │
│  ┌───────────────────────────────────────────────────┐  │
│  │                                                   │  │
│  │  ┌──────────────┐     ┌──────────────────────┐   │  │
│  │  │ LangFuse Pod │────▶│ Service (NodePort)    │   │  │
│  │  │ Web UI +     │     │ :3000 → host :30030   │   │  │
│  │  │ API Server   │     └──────────────────────┘   │  │
│  │  └──────┬───────┘                                │  │
│  │         │                                        │  │
│  │         ▼                                        │  │
│  │  ┌──────────────┐                                │  │
│  │  │ PostgreSQL   │  Almacena trazas, proyectos,   │  │
│  │  │ (subchart)   │  metricas y configuracion      │  │
│  │  │ :5432        │                                │  │
│  │  └──────────────┘                                │  │
│  └───────────────────────────────────────────────────┘  │
│                                                         │
│  namespace: llm-serving                                 │
│  ┌───────────────────────────────────────────────────┐  │
│  │  ┌─────────────┐                                  │  │
│  │  │ Ollama Pod  │  Envia trazas via SDK/proxy      │  │
│  │  │ llama3.2:1b │─ ─ ─ ─ ─ ─ ─ ▶ LangFuse API    │  │
│  │  └─────────────┘                                  │  │
│  └───────────────────────────────────────────────────┘  │
│                                                         │
│  Host: http://localhost:30030 → LangFuse UI             │
└─────────────────────────────────────────────────────────┘
```

## Lo que vas a ver

- LangFuse UI accesible en **http://localhost:30030**
- Dashboard con trazas de cada request al LLM
- Detalle de tokens, latencia y metadata por trace
- PostgreSQL corriendo como subchart dentro del mismo namespace
- Health endpoint respondiendo en `/api/public/health`

## Credenciales

El setup crea automaticamente un usuario admin, organizacion, proyecto y API keys:

| Recurso | Valor |
|---------|-------|
| URL | http://localhost:3000 |
| Email | `admin@kcd-peru.local` |
| Password | `Kcd2026!demo` |
| Organizacion | KCD Peru 2026 |
| Proyecto | llm-observability |
| Public Key | `pk-lf-kcd-demo` |
| Secret Key | `sk-lf-kcd-demo-2026` |

## Comandos

```bash
make step-03
```

## Verificacion

```bash
make verify-03
```
