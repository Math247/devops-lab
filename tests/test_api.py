import pytest
from fastapi.testclient import TestClient
from prometheus_client import REGISTRY

from app import main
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


def test_wrong_method_is_rejected():
    assert client.get("/shipping/quote").status_code == 405


def test_unexpected_error_returns_500_and_is_counted(monkeypatch):
    def broken_rule(*args):
        raise RuntimeError("secret detail")

    monkeypatch.setattr(main, "quote_cents", broken_rule)
    # By default the test client re-raises server errors instead of returning a 500.
    failing_client = TestClient(app, raise_server_exceptions=False)
    before = request_count("POST", "/shipping/quote", "500")

    response = failing_client.post(
        "/shipping/quote", json={"weight_grams": 1_000, "order_total_cents": 5_000}
    )

    assert response.status_code == 500
    assert "secret detail" not in response.text
    assert request_count("POST", "/shipping/quote", "500") == before + 1


@pytest.mark.parametrize(
    ("weight_grams", "order_total_cents", "speed", "expected"),
    [
        (1, 0, "standard", 1_200),  # smallest valid input
        (30_000, 5_000, "standard", 7_000),  # weight limit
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


def test_speed_defaults_to_standard():
    response = client.post(
        "/shipping/quote", json={"weight_grams": 1_000, "order_total_cents": 5_000}
    )

    assert response.json() == {"shipping_cents": 1_200}


@pytest.mark.parametrize("missing", ["weight_grams", "order_total_cents"])
def test_shipping_quote_requires_field(missing):
    body = {"weight_grams": 1_000, "order_total_cents": 5_000}
    del body[missing]

    response = client.post("/shipping/quote", json=body)

    assert response.status_code == 422
    assert response.json()["detail"][0]["loc"] == ["body", missing]


@pytest.mark.parametrize("content", ["", "{not json", "[]"])
def test_shipping_quote_rejects_malformed_body(content):
    response = client.post(
        "/shipping/quote",
        content=content,
        headers={"Content-Type": "application/json"},
    )

    assert response.status_code == 422


@pytest.mark.parametrize(
    "override",
    [
        {"weight_grams": 1.5},
        {"weight_grams": "heavy"},
        {"weight_grams": None},
        {"weight_grams": 0},
        {"weight_grams": 30_001},
        {"order_total_cents": -1},
        {"speed": "teleport"},
    ],
)
def test_shipping_quote_rejects_invalid_input(override):
    body = {"weight_grams": 1_000, "order_total_cents": 5_000} | override

    assert client.post("/shipping/quote", json=body).status_code == 422
