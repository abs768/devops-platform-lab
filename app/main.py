"""
A small FastAPI service used to exercise the platform end to end.

It exposes the endpoints a Kubernetes deployment and Prometheus care about:
  GET /            demo payload
  GET /healthz     liveness  (is the process up?)
  GET /readyz      readiness (is it ready to serve?)
  GET /metrics     Prometheus metrics (request count + latency histogram)

The point of this repo is the platform around the service, not the service
itself, so the app is deliberately tiny and fully instrumented.
"""
import time

from fastapi import FastAPI, Request, Response
from prometheus_client import Counter, Histogram, generate_latest, CONTENT_TYPE_LATEST

app = FastAPI(title="platform-lab-service", version="1.0.0")

REQUESTS = Counter(
    "app_requests_total", "Total HTTP requests", ["method", "path", "status"]
)
LATENCY = Histogram(
    "app_request_latency_seconds", "Request latency in seconds", ["path"]
)


@app.middleware("http")
async def record_metrics(request: Request, call_next):
    start = time.perf_counter()
    response = await call_next(request)
    path = request.url.path
    LATENCY.labels(path=path).observe(time.perf_counter() - start)
    REQUESTS.labels(method=request.method, path=path, status=response.status_code).inc()
    return response


@app.get("/")
def root():
    return {"service": "platform-lab-service", "status": "ok"}


@app.get("/healthz")
def healthz():
    """Liveness probe: the process is running."""
    return {"status": "alive"}


@app.get("/readyz")
def readyz():
    """Readiness probe: ready to accept traffic."""
    return {"status": "ready"}


@app.get("/metrics")
def metrics():
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)
