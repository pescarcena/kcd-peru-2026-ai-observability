"""
============================================================
LLM Proxy — Pipeline completo de observabilidad y seguridad
============================================================
Este proxy FastAPI implementa el pipeline completo:

  Request → Presidio (PII) → LLM Guard (seguridad) → Ollama (inferencia) → LangFuse (trazas)

Cada request pasa por todas las capas, y las métricas se
exponen en /metrics para Prometheus.

Diseñado para la demo en vivo de KCD Peru 2026.
============================================================
"""

import base64
import os
import time
import logging
import httpx
from contextlib import asynccontextmanager
from typing import Optional

from fastapi import FastAPI, HTTPException, Request
from fastapi.responses import JSONResponse
from pydantic import BaseModel
from prometheus_client import (
    Counter,
    Histogram,
    Gauge,
    generate_latest,
    CONTENT_TYPE_LATEST,
)
from starlette.responses import Response

# ── Configuración vía variables de entorno ────────────────────
# Todos los servicios se descubren por DNS interno de Kubernetes
OLLAMA_URL = os.getenv("OLLAMA_URL", "http://ollama.llm-serving.svc.cluster.local:11434")
PRESIDIO_ANALYZER_URL = os.getenv("PRESIDIO_ANALYZER_URL", "http://presidio-analyzer.security.svc.cluster.local:5001")
PRESIDIO_ANONYMIZER_URL = os.getenv("PRESIDIO_ANONYMIZER_URL", "http://presidio-anonymizer.security.svc.cluster.local:5002")
LLM_GUARD_URL = os.getenv("LLM_GUARD_URL", "http://llm-guard.security.svc.cluster.local:8000")
LANGFUSE_HOST = os.getenv("LANGFUSE_HOST", "http://langfuse-web.observability.svc.cluster.local:3000")
LANGFUSE_PUBLIC_KEY = os.getenv("LANGFUSE_PUBLIC_KEY", "pk-lf-kcd-demo")
LANGFUSE_SECRET_KEY = os.getenv("LANGFUSE_SECRET_KEY", "sk-lf-kcd-demo-2026")

# Modelo por defecto
DEFAULT_MODEL = os.getenv("DEFAULT_MODEL", "llama3.2:1b")

# Umbral de riesgo para bloquear requests
RISK_THRESHOLD = float(os.getenv("RISK_THRESHOLD", "0.7"))

# ── Logging ───────────────────────────────────────────────────
logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
logger = logging.getLogger("llm-proxy")

# ── Métricas Prometheus ───────────────────────────────────────
# Estas métricas se exponen en /metrics y las consume Prometheus
REQUESTS_TOTAL = Counter(
    "llm_requests_total",
    "Total de requests al proxy",
    ["status"],  # labels: blocked, allowed, error
)
TOKENS_TOTAL = Counter(
    "llm_tokens_total",
    "Total de tokens procesados",
    ["direction"],  # labels: input, output
)
LATENCY_SECONDS = Histogram(
    "llm_latency_seconds",
    "Latencia de inferencia en segundos",
    buckets=[0.1, 0.25, 0.5, 1.0, 2.5, 5.0, 10.0, 30.0],
)
RISK_SCORE = Gauge(
    "llm_risk_score",
    "Score de riesgo del último request",
)
PII_DETECTED_TOTAL = Counter(
    "llm_pii_detected_total",
    "Total de PII detectada por tipo",
    ["type"],  # labels: PERSON, EMAIL, PHONE_NUMBER, CREDIT_CARD, etc.
)

# ── LangFuse auth header (base64 Basic Auth) ─────────────────
_langfuse_auth = base64.b64encode(
    f"{LANGFUSE_PUBLIC_KEY}:{LANGFUSE_SECRET_KEY}".encode()
).decode()


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Manejo del ciclo de vida de la app — crear/cerrar el HTTP client."""
    app.state.http_client = httpx.AsyncClient(timeout=httpx.Timeout(60.0, connect=10.0))
    logger.info("LLM Proxy iniciado — Pipeline: Presidio → LLM Guard → Ollama → LangFuse")
    yield
    await app.state.http_client.aclose()


def get_http_client() -> httpx.AsyncClient:
    """Obtener el HTTP client desde app.state."""
    return app.state.http_client


app = FastAPI(
    title="LLM Proxy — KCD Peru 2026",
    description="Pipeline de observabilidad y seguridad para LLMs",
    version="1.0.0",
    lifespan=lifespan,
)


# ── Modelos Pydantic ──────────────────────────────────────────

class ChatMessage(BaseModel):
    role: str
    content: str


class ChatRequest(BaseModel):
    """Request compatible con OpenAI Chat Completions API."""
    model: Optional[str] = None
    messages: list[ChatMessage]
    max_tokens: Optional[int] = 256
    temperature: Optional[float] = 0.7


class PipelineResult(BaseModel):
    """Resultado interno del pipeline con metadatos."""
    original_prompt: str
    anonymized_prompt: str
    pii_entities: list[dict]
    risk_score: float
    risk_categories: dict
    blocked: bool
    block_reason: Optional[str] = None
    response: Optional[str] = None
    tokens_input: int = 0
    tokens_output: int = 0
    latency_ms: float = 0


# ── Pipeline: Paso 1 — Presidio (Anonimización PII) ──────────

async def analyze_pii(text: str) -> tuple[str, list[dict]]:
    """
    Envía el texto a Presidio Analyzer para detectar PII,
    luego al Anonymizer para reemplazar con tokens genéricos.

    Retorna: (texto_anonimizado, lista_de_entidades_detectadas)
    """
    try:
        client = get_http_client()
        # Paso 1a: Analizar — detectar entidades PII
        analyze_response = await client.post(
            f"{PRESIDIO_ANALYZER_URL}/analyze",
            json={
                "text": text,
                "language": "en",
                # Entidades que queremos detectar
                "entities": [
                    "PERSON", "EMAIL_ADDRESS", "PHONE_NUMBER",
                    "CREDIT_CARD", "US_SSN", "IP_ADDRESS",
                    "LOCATION", "DATE_TIME",
                ],
            },
        )
        analyze_response.raise_for_status()
        entities = analyze_response.json()

        if not entities:
            # No se detectó PII — retornar texto original
            return text, []

        # Registrar métricas de PII detectada
        for entity in entities:
            PII_DETECTED_TOTAL.labels(type=entity["entity_type"]).inc()

        # Paso 1b: Anonimizar — reemplazar PII con tokens
        anonymize_response = await client.post(
            f"{PRESIDIO_ANONYMIZER_URL}/anonymize",
            json={
                "text": text,
                "analyzer_results": entities,
            },
        )
        anonymize_response.raise_for_status()
        anonymized = anonymize_response.json()

        logger.info(f"PII detectada: {len(entities)} entidades → anonimizado")
        return anonymized["text"], entities

    except httpx.HTTPError as e:
        # Si Presidio no está disponible, continuar sin anonimización
        logger.warning(f"Presidio no disponible: {e} — continuando sin anonimización")
        return text, []


# ── Pipeline: Paso 2 — LLM Guard (Seguridad) ─────────────────

async def evaluate_security(text: str) -> tuple[float, dict]:
    """
    Envía el prompt a LLM Guard para evaluar riesgos de seguridad.
    Detecta: prompt injection, jailbreak, toxicidad, etc.

    Retorna: (score_riesgo_máximo, diccionario_de_categorías)
    """
    try:
        client = get_http_client()
        # LLM Guard API: POST /analyze/prompt
        # Request:  {"prompt": "text"}
        # Response: {"is_valid": bool, "scanners": {"ScannerName": 0.0-1.0}, "sanitized_prompt": "text"}
        response = await client.post(
            f"{LLM_GUARD_URL}/analyze/prompt",
            json={
                "prompt": text,
            },
            timeout=httpx.Timeout(30.0, connect=5.0),
        )
        response.raise_for_status()
        result = response.json()

        # LLM Guard v0.3.x retorna "scanners" con scores por scanner
        # donde 0.0 = seguro y 1.0 = peligroso (ya son risk scores)
        is_valid = result.get("is_valid", True)
        scanners = result.get("scanners", {})

        # Los scores ya representan riesgo directamente (1.0 = peligroso)
        categories = {name: round(score, 2) for name, score in scanners.items()}
        max_score = max(categories.values()) if categories else (0.8 if not is_valid else 0.0)

        # Actualizar métrica de riesgo
        RISK_SCORE.set(max_score)

        logger.info(f"Risk score: {max_score:.2f} — is_valid: {is_valid} — Scanners: {categories}")
        return max_score, categories

    except httpx.HTTPError as e:
        logger.warning(f"LLM Guard no disponible: {e} — continuando sin evaluación de seguridad")
        return 0.0, {}


# ── Pipeline: Paso 3 — Ollama (Inferencia) ────────────────────

async def call_llm(messages: list[dict], model: str, max_tokens: int, temperature: float) -> tuple[str, int, int]:
    """
    Envía el request al modelo LLM vía Ollama (API OpenAI-compatible).

    Retorna: (respuesta_texto, tokens_input, tokens_output)
    """
    start_time = time.time()
    client = get_http_client()

    response = await client.post(
        f"{OLLAMA_URL}/v1/chat/completions",
        json={
            "model": model,
            "messages": messages,
            "max_tokens": max_tokens,
            "temperature": temperature,
        },
    )
    response.raise_for_status()
    result = response.json()

    latency = time.time() - start_time
    LATENCY_SECONDS.observe(latency)

    # Extraer tokens del response (formato OpenAI)
    usage = result.get("usage", {})
    tokens_in = usage.get("prompt_tokens", 0)
    tokens_out = usage.get("completion_tokens", 0)

    # Registrar métricas de tokens
    TOKENS_TOTAL.labels(direction="input").inc(tokens_in)
    TOKENS_TOTAL.labels(direction="output").inc(tokens_out)

    # Extraer texto de la respuesta
    content = result["choices"][0]["message"]["content"]

    logger.info(f"Inferencia: {tokens_in}→{tokens_out} tokens, {latency:.2f}s")
    return content, tokens_in, tokens_out


# ── Pipeline: Paso 4 — LangFuse (Trazas) ─────────────────────

async def record_trace(pipeline_result: PipelineResult):
    """
    Registra la traza completa en LangFuse:
    prompt anonimizado, tokens, latencia, score de seguridad.

    LangFuse permite después analizar patrones, costos y anomalías.
    """
    try:
        client = get_http_client()
        import uuid
        trace_data = {
            "id": str(uuid.uuid4()),
            "name": "llm-proxy-request",
            "metadata": {
                "risk_score": pipeline_result.risk_score,
                "risk_categories": pipeline_result.risk_categories,
                "pii_detected": len(pipeline_result.pii_entities),
                "blocked": pipeline_result.blocked,
                "tokens_input": pipeline_result.tokens_input,
                "tokens_output": pipeline_result.tokens_output,
                "latency_ms": pipeline_result.latency_ms,
            },
            "input": pipeline_result.anonymized_prompt,
            "output": pipeline_result.response or "(blocked)",
        }

        # LangFuse v3 usa Basic Auth con base64(public_key:secret_key)
        import uuid
        from datetime import datetime, timezone
        event_id = str(uuid.uuid4())
        timestamp = datetime.now(timezone.utc).isoformat()
        response = await client.post(
            f"{LANGFUSE_HOST}/api/public/ingestion",
            json={"batch": [{
                "id": event_id,
                "type": "trace-create",
                "timestamp": timestamp,
                "body": trace_data,
            }]},
            headers={
                "Authorization": f"Basic {_langfuse_auth}",
                "Content-Type": "application/json",
            },
        )
        logger.info(f"Traza registrada en LangFuse: {response.status_code} {response.text[:200]}")

    except httpx.HTTPError as e:
        # LangFuse es observabilidad — si falla, no bloqueamos el request
        logger.warning(f"LangFuse no disponible: {e}")


# ── Endpoint principal ────────────────────────────────────────

@app.post("/v1/chat/completions")
async def chat_completions(request: ChatRequest):
    """
    Endpoint principal — compatible con OpenAI Chat Completions API.

    Pipeline completo:
    1. Presidio → detecta y anonimiza PII
    2. LLM Guard → evalúa riesgo de seguridad
    3. Ollama → inferencia del modelo (si no fue bloqueado)
    4. LangFuse → registra la traza completa
    """
    start_time = time.time()
    model = request.model or DEFAULT_MODEL

    # Extraer el último mensaje del usuario como prompt principal
    user_message = next(
        (m.content for m in reversed(request.messages) if m.role == "user"),
        "",
    )

    # ── Paso 1: Anonimización PII ─────────────────────────────
    anonymized_prompt, pii_entities = await analyze_pii(user_message)

    # ── Paso 2: Evaluación de seguridad ───────────────────────
    risk_score, risk_categories = await evaluate_security(anonymized_prompt)

    # Si el riesgo es alto, bloquear el request
    if risk_score > RISK_THRESHOLD:
        pipeline_result = PipelineResult(
            original_prompt=user_message,
            anonymized_prompt=anonymized_prompt,
            pii_entities=pii_entities,
            risk_score=risk_score,
            risk_categories=risk_categories,
            blocked=True,
            block_reason=f"Risk score {risk_score:.2f} exceeds threshold {RISK_THRESHOLD}",
            latency_ms=(time.time() - start_time) * 1000,
        )

        REQUESTS_TOTAL.labels(status="blocked").inc()

        # Registrar traza del bloqueo en LangFuse
        await record_trace(pipeline_result)

        # Retornar 403 con la razón del bloqueo
        return JSONResponse(
            status_code=403,
            content={
                "error": "Request blocked by security policy",
                "reason": pipeline_result.block_reason,
                "risk_score": risk_score,
                "risk_categories": risk_categories,
            },
            headers={
                "X-Risk-Score": f"{risk_score:.2f}",
                "X-PII-Detected": str(len(pii_entities)),
                "X-Blocked": "true",
            },
        )

    # ── Paso 3: Inferencia LLM ────────────────────────────────
    # Reemplazar el prompt del usuario con la versión anonimizada
    messages_for_llm = []
    for msg in request.messages:
        if msg.role == "user" and msg.content == user_message:
            messages_for_llm.append({"role": msg.role, "content": anonymized_prompt})
        else:
            messages_for_llm.append({"role": msg.role, "content": msg.content})

    try:
        response_text, tokens_in, tokens_out = await call_llm(
            messages=messages_for_llm,
            model=model,
            max_tokens=request.max_tokens,
            temperature=request.temperature,
        )
    except httpx.HTTPError as e:
        REQUESTS_TOTAL.labels(status="error").inc()
        raise HTTPException(status_code=502, detail=f"LLM service error: {e}")

    # ── Paso 4: Registrar traza ───────────────────────────────
    latency_ms = (time.time() - start_time) * 1000
    pipeline_result = PipelineResult(
        original_prompt=user_message,
        anonymized_prompt=anonymized_prompt,
        pii_entities=pii_entities,
        risk_score=risk_score,
        risk_categories=risk_categories,
        blocked=False,
        response=response_text,
        tokens_input=tokens_in,
        tokens_output=tokens_out,
        latency_ms=latency_ms,
    )

    REQUESTS_TOTAL.labels(status="allowed").inc()
    await record_trace(pipeline_result)

    # ── Response (formato OpenAI-compatible) ──────────────────
    return JSONResponse(
        content={
            "id": f"kcd-{int(time.time())}",
            "object": "chat.completion",
            "created": int(time.time()),
            "model": model,
            "choices": [
                {
                    "index": 0,
                    "message": {
                        "role": "assistant",
                        "content": response_text,
                    },
                    "finish_reason": "stop",
                }
            ],
            "usage": {
                "prompt_tokens": tokens_in,
                "completion_tokens": tokens_out,
                "total_tokens": tokens_in + tokens_out,
            },
            # Metadatos extra del pipeline (no estándar de OpenAI)
            "kcd_metadata": {
                "risk_score": risk_score,
                "pii_detected": len(pii_entities),
                "latency_ms": round(latency_ms, 2),
            },
        },
        headers={
            "X-Risk-Score": f"{risk_score:.2f}",
            "X-PII-Detected": str(len(pii_entities)),
            "X-Tokens-Used": str(tokens_in + tokens_out),
        },
    )


# ── Endpoints auxiliares ──────────────────────────────────────

@app.get("/metrics")
async def metrics():
    """Endpoint de métricas Prometheus — scrapeado por Prometheus cada 15s."""
    return Response(
        content=generate_latest(),
        media_type=CONTENT_TYPE_LATEST,
    )


@app.get("/health")
async def health():
    """Health check para Kubernetes readiness/liveness probes."""
    return {"status": "healthy", "service": "llm-proxy", "version": "1.0.0"}


@app.get("/")
async def root():
    """Página raíz con info del servicio."""
    return {
        "service": "LLM Proxy — KCD Peru 2026",
        "pipeline": ["Presidio (PII)", "LLM Guard (Security)", "Ollama (Inference)", "LangFuse (Traces)"],
        "endpoints": {
            "chat": "POST /v1/chat/completions",
            "metrics": "GET /metrics",
            "health": "GET /health",
        },
    }
