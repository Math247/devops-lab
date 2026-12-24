PYTHON ?= python3
VENV := .venv
BIN := $(VENV)/bin
IMAGE := devops-lab:local

.PHONY: run test lint security build

run:
	docker compose up --build

test: $(VENV)/.installed
	$(BIN)/pytest --cov

lint: $(VENV)/.installed
	$(BIN)/ruff check .
	$(BIN)/ruff format --check .

security: $(VENV)/.installed
	$(BIN)/bandit -r app
	$(BIN)/pip-audit -r requirements.txt

build:
	docker build -t $(IMAGE) .

# Marker file: reinstall only when the requirements change.
$(VENV)/.installed: requirements.txt requirements-dev.txt
	$(PYTHON) -m venv $(VENV)
	$(BIN)/pip install --quiet -r requirements-dev.txt
	touch $@
