import pytest
from fastapi.testclient import TestClient
from prometheus_client import REGISTRY

from app.main import app

client = TestClient(app)


def request_count(method: str, route: str, status: str) -> float:
    labels = {"method": method, "route": route, "status": status}
    return REGISTRY.get_sample_value("http_requests_total", labels) or 0


def test_health():
    response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_metrics_exposes_prometheus_format():
    client.get("/health")
    response = client.get("/metrics")

    assert response.status_code == 200
    assert response.headers["content-type"].startswith("text/plain")
    assert 'http_requests_total{method="GET",route="/health"' in response.text


def test_requests_are_counted_by_route():
    before = request_count("GET", "/health", "200")
    client.get("/health")

    assert request_count("GET", "/health", "200") == before + 1


def test_unknown_urls_share_one_metric_label():
    before = request_count("GET", "unmatched", "404")
    client.get("/nope/1")
    client.get("/nope/2")

    assert request_count("GET", "unmatched", "404") == before + 2


@pytest.mark.parametrize(
    ("weight_grams", "order_total_cents", "speed", "expected"),
    [
        (1_000, 5_000, "standard", 1_200),
        (1_001, 5_000, "standard", 1_400),  # a started kilogram is charged
        (1_000, 19_999, "standard", 1_200),
        (1_000, 20_000, "standard", 0),  # free shipping threshold
        (1_000, 5_000, "express", 2_400),
        (1_000, 20_000, "express", 2_400),  # express is never free
    ],
)
def test_shipping_quote(weight_grams, order_total_cents, speed, expected):
    response = client.post(
        "/shipping/quote",
        json={
            "weight_grams": weight_grams,
            "order_total_cents": order_total_cents,
            "speed": speed,
        },
    )

    assert response.status_code == 200
    assert response.json() == {"shipping_cents": expected}


@pytest.mark.parametrize(
    "override",
    [
        {"weight_grams": 0},
        {"weight_grams": 30_001},
        {"order_total_cents": -1},
        {"speed": "teleport"},
    ],
)
def test_shipping_quote_rejects_invalid_input(override):
    body = {"weight_grams": 1_000, "order_total_cents": 5_000} | override

    assert client.post("/shipping/quote", json=body).status_code == 422
