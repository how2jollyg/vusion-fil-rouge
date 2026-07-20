#!/usr/bin/env bash
# =============================================================================
# Charge les CSV bruts de data/raw/ dans BigQuery, en tables natives.
#
# Pourquoi un script "bq load" et pas des seeds dbt ?
#   Les 7 fichiers pèsent ~48 Mo / ~480 000 lignes au total. Un `dbt seed`
#   est pensé pour de petites données de référence (quelques centaines de
#   lignes) : au-delà, c'est lent et ce n'est pas la bonne pratique. On
#   charge donc ces fichiers directement dans BigQuery, comme le ferait un
#   pipeline d'ingestion réel, puis on les déclare en `source()` dans dbt
#   (voir models/sources.yml) — dbt ne les construit pas, il les lit.
#
# Toutes les colonnes sont chargées en STRING (schémas dans schemas/*.json) :
# le typage (dates, nombres...) se fait volontairement dans les modèles
# staging, jamais à l'ingestion. C'est la couche Bronze : brute, non typée.
# =============================================================================
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if [ -f .env ]; then
  set -a; source .env; set +a
fi

: "${GCP_PROJECT_ID:?Variable GCP_PROJECT_ID manquante — complète ton fichier .env}"
BQ_RAW_DATASET="${BQ_RAW_DATASET:-sales_database}"
BQ_LOCATION="${BQ_LOCATION:-EU}"

echo "→ Projet         : ${GCP_PROJECT_ID}"
echo "→ Dataset brut    : ${BQ_RAW_DATASET}"
echo "→ Location        : ${BQ_LOCATION}"
echo

echo "→ Création du dataset (si besoin)..."
bq --location="${BQ_LOCATION}" mk --dataset --description "Couche brute (Bronze) - dataset fil rouge" \
  "${GCP_PROJECT_ID}:${BQ_RAW_DATASET}" 2>/dev/null \
  && echo "  dataset créé." \
  || echo "  dataset déjà existant, on continue."
echo

load_table () {
  local table_name="$1"
  local csv_file="data/raw/${table_name}.csv"
  local schema_file="schemas/${table_name}.json"

  echo "→ Chargement de ${table_name} (${csv_file})..."
  bq load \
    --source_format=CSV \
    --skip_leading_rows=1 \
    --schema="${schema_file}" \
    --replace \
    "${GCP_PROJECT_ID}:${BQ_RAW_DATASET}.${table_name}" \
    "${csv_file}"
}

load_table "user"
load_table "seller"
load_table "product"
load_table "order"
load_table "order_item"
load_table "payment"
load_table "feedback"

echo
echo "✅ Chargement terminé. Tables disponibles dans ${GCP_PROJECT_ID}:${BQ_RAW_DATASET}"
echo "   Prochaine étape : uv run dbt debug   puis   uv run dbt seed && uv run dbt run"
