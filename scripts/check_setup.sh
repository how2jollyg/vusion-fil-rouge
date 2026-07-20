#!/usr/bin/env bash
# Vérifie, étape par étape, que l'environnement est prêt pour la formation.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if [ -f .env ]; then
  set -a; source .env; set +a
fi

PASS="✅"; FAIL="❌"; WARN="⚠️ "
ok=true

check() {
  local label="$1"; shift
  if "$@" >/dev/null 2>&1; then
    echo "${PASS} ${label}"
  else
    echo "${FAIL} ${label}"
    ok=false
  fi
}

echo "=== 1. Outils installés ==="
check "uv est installé"      command -v uv
check "gcloud CLI installé"  uv run gcloud --version
check "bq (BigQuery CLI) installé" command -v bq
echo

echo "=== 2. Fichier .env ==="
if [ -f .env ]; then
  echo "${PASS} .env trouvé"
  [ -n "${GCP_PROJECT_ID:-}" ] && echo "${PASS} GCP_PROJECT_ID défini (${GCP_PROJECT_ID})" \
    || { echo "${FAIL} GCP_PROJECT_ID manquant dans .env"; ok=false; }
else
  echo "${FAIL} .env introuvable -- lance : cp .env.example .env"
  ok=false
fi
echo

echo "=== 3. Authentification Google Cloud ==="
if uv run gcloud auth application-default print-access-token >/dev/null 2>&1; then
  echo "${PASS} Identifiants applicatifs (ADC) valides"
else
  echo "${FAIL} Pas d'identifiants -- lance : uv run gcloud auth application-default login"
  ok=false
fi
echo

echo "=== 4. Dépendances Python (dbt) ==="
if uv run dbt --version >/dev/null 2>&1; then
  echo "${PASS} dbt est installé dans l'environnement uv"
else
  echo "${FAIL} dbt introuvable -- lance : make setup"
  ok=false
fi
echo

echo "=== 5. Connexion dbt <-> BigQuery ==="
if uv run --env-file .env dbt debug --profiles-dir . 2>&1 | tee /tmp/dbt_debug_output.log | grep -q "All checks passed"; then
  echo "${PASS} dbt debug : connexion BigQuery OK"
else
  echo "${FAIL} dbt debug a échoué -- détail ci-dessous :"
  echo "----------------------------------------------"
  cat /tmp/dbt_debug_output.log
  echo "----------------------------------------------"
  ok=false
fi
echo

echo "=== 6. Données brutes chargées ==="
if [ -n "${GCP_PROJECT_ID:-}" ] && bq ls "${GCP_PROJECT_ID}:${BQ_RAW_DATASET:-sales_database}" >/dev/null 2>&1; then
  n_tables=$(bq ls "${GCP_PROJECT_ID}:${BQ_RAW_DATASET:-sales_database}" | tail -n +3 | wc -l | tr -d ' ')
  if [ "${n_tables}" -ge 7 ]; then
    echo "${PASS} ${n_tables} tables trouvées dans ${BQ_RAW_DATASET:-sales_database} (7 attendues)"
  else
    echo "${WARN} Dataset ${BQ_RAW_DATASET:-sales_database} trouvé mais ${n_tables}/7 tables -- lance : make load-raw"
  fi
else
  echo "${WARN} Dataset brut introuvable -- lance : make load-raw"
fi
echo

if $ok; then
  echo "🎉 Tout est prêt. Tu peux lancer : make build"
  exit 0
else
  echo "Des étapes ci-dessus sont en échec -- corrige-les puis relance ce script."
  exit 1
fi
