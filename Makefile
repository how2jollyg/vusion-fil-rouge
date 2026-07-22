-include .env
export

DBT := uv run --env-file .env dbt
DBT_PROFILES_DIR := .
export DBT_PROFILES_DIR

.PHONY: setup load-raw check run build docs clean gcp help

help:
	@echo "Commandes disponibles :"
	@echo "  make setup      -- installe les dépendances (uv sync)"
	@echo "  make load-raw   -- charge les CSV bruts dans BigQuery (Bronze)"
	@echo "  make check      -- vérifie que tout est bien configuré (dbt debug)"
	@echo "  make run        -- construit tous les modèles dbt"
	@echo "  make build       -- alias de make run (pas de seeds/tests dans ce projet)"
	@echo "  make docs       -- génère et ouvre la documentation dbt"
	@echo "  make clean      -- nettoie les artefacts dbt (target/, dbt_packages/)"
	@echo "  make gcp        -- raccourci pour uv run gcloud (ex: make gcp ARGS='auth login')"

setup:
	uv sync

load-raw:
	./scripts/load_raw_data.sh

check:
	./scripts/check_setup.sh

run:
	$(DBT) run

build: run

docs:
	$(DBT) docs generate
	$(DBT) docs serve

clean:
	$(DBT) clean

gcp:
	uv run gcloud ${ARGS}