# Step 01 — Cluster Kubernetes con Kind + OrbStack

## ¿Qué es Kind + OrbStack?

**Kind** (Kubernetes IN Docker) crea clusters Kubernetes completos usando containers Docker como nodos. Es la forma más rápida de tener un cluster local sin necesitar VMs pesadas. **OrbStack** reemplaza Docker Desktop en macOS con rendimiento nativo ARM64, usando menos RAM y CPU que Docker Desktop.

## ¿Por qué lo usamos aquí?

Necesitamos un cluster Kubernetes que funcione **100% offline** durante la conferencia, que sea recreable en segundos, y que aproveche el hardware ARM64 del M4 Max. Kind + OrbStack nos dan exactamente eso: un cluster real de Kubernetes sin dependencias de nube.

## Arquitectura

```
┌──────────────────────────────────────────────┐
│  MacBook Pro M4 Max                          │
│                                              │
│  ┌──────────────────────────────────────┐    │
│  │  OrbStack (runtime de containers)    │    │
│  │                                      │    │
│  │  ┌──────────────────────────────┐    │    │
│  │  │  Kind Container              │    │    │
│  │  │  (control-plane + worker)    │    │    │
│  │  │                              │    │    │
│  │  │  ┌─────────┐ ┌──────────┐   │    │    │
│  │  │  │llm-     │ │observa-  │   │    │    │
│  │  │  │serving  │ │bility    │   │    │    │
│  │  │  └─────────┘ └──────────┘   │    │    │
│  │  │  ┌─────────┐                │    │    │
│  │  │  │security │                │    │    │
│  │  │  └─────────┘                │    │    │
│  │  └──────────────────────────────┘    │    │
│  └──────────────────────────────────────┘    │
│                                              │
│  Puertos mapeados al host:                   │
│  :8080 → Proxy API   :3000 → LangFuse       │
│  :3001 → Grafana     :9090 → Prometheus      │
└──────────────────────────────────────────────┘
```

## Lo que vas a ver

- Kind crea un cluster en ~30 segundos
- Se crean 3 namespaces: `llm-serving`, `observability`, `security`
- El nodo aparece como `Ready` con soporte ARM64
- Los puertos del host quedan mapeados para acceder a las UIs

## Comandos

```bash
make step-01
```

## Verificación

```bash
make verify-01
```
