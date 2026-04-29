# Step 04 — Observabilidad con OpenLIT + Prometheus + Grafana

## ¿Que es OpenLIT + Prometheus + Grafana?

**OpenLIT** instrumenta aplicaciones LLM con OpenTelemetry, generando metricas y trazas automaticas. **Prometheus** almacena metricas de series de tiempo, recolectandolas via scraping de endpoints `/metrics`. **Grafana** visualiza todo en dashboards interactivos con alertas configurables. Juntos forman el stack de observabilidad estandar de la industria.

## ¿Por que lo usamos aqui?

LangFuse cubre trazas de LLM, pero necesitamos metricas de infraestructura: latencia P99, throughput, uso de recursos. Prometheus + Grafana nos dan eso, y OpenLIT conecta las metricas especificas de LLM con el ecosistema OpenTelemetry. Esta combinacion nos permite ver en tiempo real cuantos tokens consumimos, que requests se bloquean y cual es la latencia real del pipeline completo.

## Arquitectura

```
┌──────────────────────────────────────────────────────────────────┐
│  Cluster Kubernetes (Kind)                                       │
│                                                                  │
│  namespace: observability                                        │
│  ┌────────────────────────────────────────────────────────────┐  │
│  │                                                            │  │
│  │  ┌────────────────┐    scrape /metrics    ┌────────────┐  │  │
│  │  │ Prometheus      │◀─────────────────────│ LLM Proxy  │  │  │
│  │  │ :9090           │    cada 15s          │ :8080      │  │  │
│  │  │ (NodePort 30090)│                      └────────────┘  │  │
│  │  └───────┬─────────┘                                      │  │
│  │          │ datasource                                     │  │
│  │          ▼                                                │  │
│  │  ┌────────────────┐                                       │  │
│  │  │ Grafana         │    ┌──────────────────────────────┐  │  │
│  │  │ :3001           │───▶│ Dashboard LLM Observability  │  │  │
│  │  │ (NodePort 30031)│    │ - Tokens por request         │  │  │
│  │  └────────────────┘    │ - Latencia P50/P95/P99       │  │  │
│  │                         │ - Requests bloqueados        │  │  │
│  │  ┌────────────────┐    │ - PII detectada              │  │  │
│  │  │ OpenLIT         │    │ - Throughput tok/s           │  │  │
│  │  │ :3002           │    │ - Risk score promedio        │  │  │
│  │  │ (NodePort 30032)│    └──────────────────────────────┘  │  │
│  │  └────────────────┘                                       │  │
│  └────────────────────────────────────────────────────────────┘  │
│                                                                  │
│  Host URLs:                                                      │
│  http://localhost:9090  → Prometheus UI                           │
│  http://localhost:3001  → Grafana (admin / kcd2026)              │
│  http://localhost:3002  → OpenLIT UI                              │
└──────────────────────────────────────────────────────────────────┘
```

## Lo que vas a ver

- **Prometheus** scrapeando metricas del proxy cada 15 segundos
- **Grafana** con un dashboard pre-configurado mostrando 6 paneles:
  - Tokens por request (input vs output)
  - Latencia P50, P95 y P99
  - Requests bloqueados por categoria
  - PII detectada por tipo
  - Throughput en tokens/segundo
  - Risk score promedio con semaforo de colores
- **OpenLIT** conectando metricas de LLM con OpenTelemetry
- Todas las UIs accesibles desde el host via NodePort

## Comandos

```bash
make step-04
```

## Verificacion

```bash
make verify-04
```
