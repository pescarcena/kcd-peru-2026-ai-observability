# ============================================================
# Dockerfile — LLM Proxy (ARM64 optimizado)
# ============================================================
# Multi-stage build para imagen ligera.
# Usa python:3.12-slim que tiene soporte nativo ARM64.
# ============================================================

FROM python:3.12-slim AS base

# Evitar prompts interactivos durante instalación
ENV DEBIAN_FRONTEND=noninteractive \
    # No crear archivos .pyc (innecesarios en container)
    PYTHONDONTWRITEBYTECODE=1 \
    # No buffear stdout/stderr (ver logs en tiempo real)
    PYTHONUNBUFFERED=1

WORKDIR /app

# Instalar curl para healthcheck + dependencias Python
COPY requirements.txt .
RUN apt-get update && apt-get install -y --no-install-recommends curl \
    && rm -rf /var/lib/apt/lists/* \
    && pip install --no-cache-dir -r requirements.txt

# Copiar el código de la aplicación
COPY main.py .

# Puerto del proxy
EXPOSE 8080

# Health check para Kubernetes (usa curl en vez de Python para confiabilidad)
HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
    CMD curl -f http://localhost:8080/health || exit 1

# Ejecutar con uvicorn
# --host 0.0.0.0: escuchar en todas las interfaces (necesario en K8s)
# --port 8080: puerto del proxy
# --workers 2: suficiente para una demo
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8080", "--workers", "2"]
