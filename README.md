# devops-lab

A small Python API with the delivery setup around it: tests, a container image and a CI pipeline with security checks. The app is deliberately tiny, because the point of this repository is how it is built, tested and packaged.

I am a DevOps Engineer working in production with AWS (CI/CD, Docker, CloudWatch, CloudFormation) and Python/Django. This is a personal lab: the business rule and all data are fictional.

## Architecture

```
 git push / pull request
          |
          v
 +------------------ GitHub Actions ------------------+
 |  checks: ruff -> pytest -> bandit + pip-audit      |
 |                      |                             |
 |                      v  (only if checks pass)      |
 |  image:  docker build -> start -> wait for healthy |
 +----------------------------------------------------+

 +----------- container (non-root) ------------+
 |  uvicorn -> FastAPI                         |
 |               |-- GET  /health              |
 |               |-- GET  /metrics             |
 |               `-- POST /shipping/quote      |
 +---------------------------------------------+
```

| Endpoint | Purpose |
|---|---|
| `GET /health` | Liveness check, used by the Docker health check |
| `GET /metrics` | Request counter in Prometheus format |
| `POST /shipping/quote` | Fictional shipping price based on weight, order total and speed |

## Run locally

Requires Docker with Compose. No configuration is needed.

```bash
make run    # same as: docker compose up --build
```

```bash
curl localhost:8000/health
curl localhost:8000/shipping/quote \
  -H 'Content-Type: application/json' \
  -d '{"weight_grams": 1500, "order_total_cents": 5000, "speed": "standard"}'
# {"shipping_cents":1400}
```

Interactive API docs: <http://localhost:8000/docs>. To change the port or log level, copy `.env.example` to `.env`.

## Tests and checks

Requires Python 3.14 and Make. The first command creates `.venv` and installs the dependencies.

```bash
make test       # pytest
make lint       # ruff (lint and format)
make security   # bandit and pip-audit
make build      # Docker image
```

CI runs these same targets.

## Technical decisions

- **FastAPI**: input validation and API docs come from type hints, which keeps the app code small.
- **Business rule as a pure function**: `app/shipping.py` knows nothing about HTTP.
- **Multi-stage Dockerfile**: the final stage receives only the installed dependencies and the app code.
- **Non-root container**: limits what a compromised process can do.
- **Makefile as the single entry point**: local and CI commands cannot drift apart.

The reasoning, trade-offs and known limits are in [docs/architecture.md](docs/architecture.md).

## Roadmap (studying)

These are study topics, not production experience:

- **Kubernetes**: study lab in [labs/kubernetes](labs/kubernetes/README.md) (in Portuguese), with manifests to run this API on a local cluster and five troubleshooting exercises.
- **Terraform**: next step. Describe a small environment for this API as code.
