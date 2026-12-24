from fastapi import FastAPI, Request, Response
from prometheus_client import CONTENT_TYPE_LATEST, Counter, generate_latest
from pydantic import BaseModel, Field

from app.shipping import Speed, quote_cents

app = FastAPI(title="devops-lab")

REQUESTS = Counter(
    "http_requests_total",
    "HTTP requests handled, by method, route and status.",
    ["method", "route", "status"],
)


class QuoteRequest(BaseModel):
    weight_grams: int = Field(gt=0, le=30_000)
    order_total_cents: int = Field(ge=0)
    speed: Speed = "standard"


class QuoteResponse(BaseModel):
    shipping_cents: int


@app.middleware("http")
async def count_requests(request: Request, call_next):
    status = 500  # kept if the handler raises
    try:
        response = await call_next(request)
        status = response.status_code
        return response
    finally:
        # Use the route template, not the raw URL: arbitrary URLs would create
        # an unbounded number of time series.
        route = getattr(request.scope.get("route"), "path", "unmatched")
        REQUESTS.labels(request.method, route, status).inc()


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/metrics")
def metrics() -> Response:
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)


@app.post("/shipping/quote")
def shipping_quote(body: QuoteRequest) -> QuoteResponse:
    price = quote_cents(body.weight_grams, body.order_total_cents, body.speed)
    return QuoteResponse(shipping_cents=price)
