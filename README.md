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
make test       # pytest with a coverage report
make lint       # ruff (lint and format)
make security   # bandit and pip-audit
make build      # Docker image
```

CI runs these same targets.

## Technical decisions

- **FastAPI**: input validation and API docs come from type hints, which keeps the app code small.
- **Business rule as a pure function**: `app/shipping.py` knows nothing about HTTP.
- **Multi-stage Dockerfile**: the final stage receives only the installed dependencies and the app code.
- **Restricted container**: non-root, and Compose also makes the filesystem read-only and drops all Linux capabilities.
- **Pinned versions**: direct dependencies, the base image tag and the CI actions are fixed, so updates are deliberate.
- **Makefile as the single entry point**: local and CI commands cannot drift apart.

The reasoning, trade-offs and known limits are in [docs/architecture.md](docs/architecture.md).

## Study material

| Path | Content |
|---|---|
| [labs/kubernetes](labs/kubernetes/README.md) | Local cluster manifests and five troubleshooting exercises (in Portuguese) |
| [study/flashcards.tsv](study/flashcards.tsv) | 30 Anki flashcards on the topics of this project (in Portuguese) |
| [docs/release-checklist.md](docs/release-checklist.md) | Steps to follow before publishing changes |

## What I learned

I built this lab to study, so these are a learner's notes:

1. **A pod can fail before the application starts.** With `ImagePullBackOff` there are no application logs to read. The answer is in the pod events.
2. **A Service finds pods by label.** I first assumed its selector was related to the image name. It is not, and Kubernetes gives no warning when a selector matches nothing.
3. **"Running" does not mean "configured".** I had a ConfigMap that no container used. Nothing failed, and the setting was silently ignored. Now I check what actually reached the container.
4. **Measure before setting a memory limit.** The API peaked at about 46 MiB, so a 24Mi limit killed it every time. A limit equal to the peak would leave no margin.
5. **Git history is public too.** Before publishing, I had to check the author email in the commits, not only the files.

## Next steps

This is a study plan. I have no production experience with either tool.

- **Kubernetes, from January 2027**: redo the exercises in [labs/kubernetes](labs/kubernetes/README.md) (in Portuguese) without notes, then go deeper into each concept.
- **Terraform, after that**: learn the basics and describe a small environment for this API as code. There is no Terraform in this repository yet.
