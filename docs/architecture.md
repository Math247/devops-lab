# Architecture and decisions

Each section covers what was done, why, and what it costs or leaves out.

## The application

The API has three endpoints and no database. The shipping rule lives in `app/shipping.py` as a pure function, and `app/main.py` only handles HTTP. The rule could be reused or tested without a web server.

**FastAPI instead of Flask or Django.** Request validation comes from type hints: an invalid weight returns a 422 without any hand-written checks. Django would bring an ORM, an admin and settings that three endpoints do not need.

**Money and weight are integers** (cents and grams), which avoids floating-point rounding errors.

**The metrics label uses the route, not the URL.** Prometheus stores one time series per label combination. If the raw URL were the label, a bot requesting random paths would create an unlimited number of series. Unknown paths are grouped as `unmatched`.

**`/health` only says that the process is answering.** There are no dependencies to check. With a database, I would separate "the process is alive" from "it can serve traffic", so that a database outage does not cause pointless restarts.

## Why a multi-stage Dockerfile

The first stage installs the dependencies into a virtual environment. The second starts from a clean base image and copies only that environment and the application code.

- **What it gives:** what is needed to *build* is separate from what is needed to *run*. The final stage receives the result of the installation, not the steps that produced it.
- **What it does not give:** tests and development dependencies are also absent from the image, but not because of multi-stage. That comes from copying only `app`, from the `.dockerignore`, and from keeping `requirements-dev.txt` separate. The `slim` base also still includes a shell and pip. Removing them would need a different base, such as distroless, which is harder to debug.
- **Being honest about size:** every dependency here ships as a pre-built wheel, so the size gain is small. Most of the image is the Python base. The gain grows when a dependency needs a compiler, because the compiler stays in the first stage.
- **Layer order:** `requirements.txt` is copied and installed before the code. A code change does not reinstall the dependencies.
- **Why `slim` and not `alpine`:** Alpine uses musl instead of glibc. Some Python packages have no wheel for it and must be compiled, which makes builds slower and harder to debug.

`.dockerignore` is an allowlist: everything is excluded except the app and its requirements. A forgotten `.env` file cannot end up in the image by accident.

## Why non-root

By default, a container process runs as root. If an attacker exploits the application, they are root inside the container, and a container escape or a badly mounted volume becomes much more serious.

The process runs as UID 10001, which has no special permissions. The application files belong to root, so the process can read its own code but not change it. Port 8000 is used because it needs no privileges.

Non-root reduces the impact of a breach; it does not prevent one. A read-only filesystem and dropped Linux capabilities would be the next steps.

## What CI guarantees

The pipeline runs on every pull request and on every push to `main`. Any failing step fails the pipeline.

| Step | What it catches |
|---|---|
| ruff | Style, unused code and common mistakes |
| pytest | Broken endpoints, business rule or input validation |
| bandit | Insecure patterns in our own code |
| pip-audit | Known vulnerabilities in the runtime dependencies |
| docker build | A broken Dockerfile or missing files |
| start and wait for healthy | An image that builds but does not start |

The image is only built if the checks pass. The workflow token is read-only, because the pipeline never writes to the repository.

### What CI does not guarantee

- **No deployment.** The image is not pushed to a registry or deployed.
- **No scan of operating system packages.** pip-audit only covers Python. An image scanner such as Trivy would cover the rest.
- **Not fully reproducible.** Direct dependencies are pinned, but their own dependencies, the base image and the actions (pinned by major version) can change between builds. A lock file and pinned digests would fix this, at the cost of more update work.
- **pip-audit can fail without a code change**, when a new vulnerability is published. That is intended: the code did not change, but the risk did.
- **It does not block a merge by itself.** That requires branch protection in the GitHub repository settings.

## Configuration and secrets

The application needs no secrets. `.env.example` documents the two optional settings, and real `.env` files are ignored by both Git and Docker. Compose publishes the port on `127.0.0.1` only, so the API is not exposed to the local network.
