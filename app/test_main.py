"""Tests for the sample service — run in CI before the image is built."""
from fastapi.testclient import TestClient

from main import app

client = TestClient(app)


def test_root_ok():
    r = client.get("/")
    assert r.status_code == 200
    assert r.json()["status"] == "ok"


def test_liveness():
    assert client.get("/healthz").json()["status"] == "alive"


def test_readiness():
    assert client.get("/readyz").json()["status"] == "ready"


def test_metrics_exposed_and_prometheus_format():
    client.get("/")  # generate at least one request
    r = client.get("/metrics")
    assert r.status_code == 200
    assert "app_requests_total" in r.text
    assert "app_request_latency_seconds" in r.text
