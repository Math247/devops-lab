FROM python:3.14.11-slim-trixie AS builder
# Install from outside the venv, so it does not carry a second copy of pip.
RUN python -m venv --without-pip /venv
COPY requirements.txt .
RUN pip --python /venv/bin/python install --no-cache-dir -r requirements.txt

FROM python:3.14.11-slim-trixie
ENV PATH=/venv/bin:$PATH \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1
WORKDIR /srv
# Same path as in the builder: venv scripts contain absolute paths.
COPY --from=builder /venv /venv
COPY app ./app
# Numeric UID, so no user has to be created in the image.
USER 10001:10001
EXPOSE 8000
# The slim image has no curl.
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s \
    CMD ["python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=2)"]
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
