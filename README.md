# Projet dbt fil rouge — Formation Vusion

Projet dbt clé en main pour la formation : dataset marketplace e-commerce
(utilisateurs, vendeurs, produits, commandes, paiements, avis), sur
BigQuery, avec [uv](https://docs.astral.sh/uv/) comme gestionnaire de
paquets Python.

Architecture des modèles alignée sur le corrigé de référence du Module 3
(`sales_database` : staging → intermediate → mart). Ce repo ne reprend que
la partie `sales_database` du corrigé : les sources Google Analytics /
Google Sheets n'y figurent pas, faute de données sources disponibles.

## Sommaire

- [Ce que contient ce repo](#ce-que-contient-ce-repo)
- [Prérequis](#prérequis)
- [1. Installation du projet](#1-installation-du-projet)
- [2. Configuration Google Cloud](#2-configuration-google-cloud)
- [3. Configuration (.env)](#3-configuration-env)
- [4. Charger les données brutes](#4-charger-les-données-brutes)
- [5. Vérifier son installation](#5-vérifier-son-installation)
- [6. Lancer le pipeline](#6-lancer-le-pipeline)
- [Arborescence du projet](#arborescence-du-projet)
- [Le dataset](#le-dataset)
- [Choix de modélisation à connaître](#choix-de-modélisation-à-connaître)
- [Dépannage](#dépannage)
- [Aller plus loin](#aller-plus-loin)

## Ce que contient ce repo

- Un projet dbt complet : `staging` → `intermediate` → `mart`, sur le
  domaine `sales_database`
- Le dataset brut (`data/raw/*.csv`, ~480 000 lignes) et un script pour le
  charger dans BigQuery
- Pas de seeds ni de tests dans ce projet (voir plus bas)
- Un `Makefile` qui enchaîne toutes les commandes utiles

## Prérequis

| Outil | Pourquoi | Lien |
|---|---|---|
| Un compte Google Cloud (le free tier / essai gratuit suffit) | Héberger BigQuery | https://cloud.google.com/free |
| [uv](https://docs.astral.sh/uv/getting-started/installation/) | Gérer Python et les dépendances (dbt, adaptateur BigQuery) | `curl -LsSf https://astral.sh/uv/install.sh \| sh` |
| Python 3.11+ | Runtime du projet (dbt) | Installé automatiquement par `uv sync` si absent |
| [Google Cloud CLI](https://cloud.google.com/sdk/docs/install) (`gcloud` + `bq`) | Authentification et chargement des données brutes | https://cloud.google.com/sdk/docs/install |

Aucune autre dépendance à installer à la main : `uv` se charge de Python 3.11
et de dbt. Toutes les commandes du projet passent par `uv run` — dbt, gcloud,
etc. (les cibles `make` le font déjà pour toi).

## 1. Installation du projet

Commence par cloner le repo et synchroniser l'environnement — c'est la
première commande à lancer :

```bash
git clone <url-du-repo> && cd vusion_fil_rouge   # ou dézippe l'archive
uv sync
```

`uv sync` installe Python 3.11 si besoin, crée l'environnement virtuel et
installe dbt. Équivalent : `make setup`.

Pour lancer une commande directement (sans `make`) :

```bash
uv run dbt --version
uv run --env-file .env dbt debug --profiles-dir .
```

## 2. Configuration Google Cloud

**a. S'authentifier en local (Application Default Credentials)**

C'est la méthode recommandée pour cette formation : pas de clé JSON à
gérer, chaque participant s'authentifie avec son propre compte Google.
Fais-le en premier, avant de créer ou configurer un projet GCP.

```bash
uv run gcloud auth login                        # connecte le CLI à ton compte Google
uv run gcloud auth application-default login    # crée les identifiants que dbt utilisera
```

> Sur un poste partagé ou pour un usage CI/CD, remplace cette étape par un
> compte de service (voir les instructions commentées dans `profiles.yml`).

**b. Créer un projet GCP** (si tu n'en as pas déjà un dédié à la formation)

```bash
uv run gcloud projects create vusion-formation-dbt --name="Vusion - Formation dbt"
uv run gcloud config set project vusion-formation-dbt
```

Note l'ID exact du projet affiché — c'est lui qu'il faudra mettre dans
`.env`.

**c. Activer la facturation**

BigQuery a un usage gratuit mensuel généreux (1 To de requêtes, 10 Go de
stockage), largement suffisant pour ce dataset (~50 Mo). Il faut malgré
tout un compte de facturation lié au projet (voir *Billing* dans la
console GCP) pour pouvoir activer l'API.

**d. Activer l'API BigQuery**

```bash
uv run gcloud services enable bigquery.googleapis.com --project=vusion-formation-dbt
```

## 3. Configuration (.env)

```bash
cp .env.example .env
```

Ouvre `.env` et complète au minimum `GCP_PROJECT_ID`. Les autres valeurs
ont des valeurs par défaut raisonnables (dataset `sales_database` pour les
données brutes, `dbt_dev` pour les modèles dbt, location `EU`).

## 4. Charger les données brutes

Les CSV de `data/raw/` (~480 000 lignes au total) sont trop volumineux
pour un `dbt seed` — on les charge directement dans BigQuery, comme le
ferait un pipeline d'ingestion réel :

```bash
make load-raw
```

Ce script crée le dataset `sales_database` (si besoin) et charge les 7
tables avec un schéma explicite (toutes les colonnes en `STRING` — le
typage se fait volontairement dans les modèles `staging`, jamais à
l'ingestion).

## 5. Vérifier son installation

```bash
make check
```

Ce script vérifie, dans l'ordre : `uv`/`gcloud`/`bq` installés, `.env`
complété, authentification Google Cloud valide, dbt installé (`uv run dbt`),
connexion dbt ↔ BigQuery (`uv run dbt debug`), et que les 7 tables brutes
sont bien chargées. Chaque étape affiche ✅ ou ❌ avec l'action à faire en
cas d'échec.

## 6. Lancer le pipeline

```bash
make run     # construit tous les modèles staging -> intermediate -> mart
make docs    # génère et ouvre la documentation dbt (lineage graph inclus)
```

## Arborescence du projet

Architecture alignée sur le corrigé de référence du Module 3 :

```
.
├── README.md
├── Makefile
├── pyproject.toml          # dépendances (uv)
├── .env.example            # à copier en .env
├── dbt_project.yml
├── profiles.yml            # connexion BigQuery (aucun secret en dur)
├── data/raw/*.csv           # dataset brut (7 fichiers, ~480k lignes)
├── schemas/*.json           # schémas BigQuery (STRING) pour le chargement
├── scripts/
│   ├── load_raw_data.sh    # charge data/raw/ dans BigQuery
│   └── check_setup.sh      # vérifie l'installation étape par étape
├── analyses/                # vide (placeholder, comme le corrigé)
├── macros/                  # vide (placeholder, comme le corrigé)
├── seeds/                   # vide -- pas de seed dans ce projet
├── snapshots/                # vide (placeholder, comme le corrigé)
├── tests/                    # vide -- pas de test dans ce projet
└── models/
    ├── sources.yml           # déclaration de la source sales_database
    ├── staging/
    │   └── sales_database/
    │       ├── stg_sales_database__user.sql
    │       ├── stg_sales_database__seller.sql
    │       ├── stg_sales_database__product.sql
    │       ├── stg_sales_database__order.sql
    │       ├── stg_sales_database__order_item.sql
    │       ├── stg_sales_database__payment.sql
    │       └── stg_sales_database__feedback.sql
    ├── intermediate/
    │   └── sales_database/
    │       ├── int_sales_database__order.sql
    │       └── int_sales_database__user.sql
    └── mart/
        └── mrt_order_daily_report.sql
```

## Le dataset

Un marketplace e-commerce localisé en Indonésie : un **utilisateur**
passe une **commande**, composée d'une ou plusieurs **lignes d'article**
(chacune vendue par un **vendeur**), réglée par un ou plusieurs
**paiements**, et donnant lieu (ou non) à un **avis**.

| Table brute (source) | Grain | ~ lignes |
|---|---|---|
| `user` | 1 ligne / utilisateur | 96 096 |
| `seller` | 1 ligne / vendeur | 3 095 |
| `product` | 1 ligne / produit | 32 951 |
| `order` | 1 ligne / commande | 99 441 |
| `order_item` | 1 ligne / article dans une commande | 57 952 |
| `payment` | 1 ligne / versement | 103 886 |
| `feedback` | 1 ligne / avis | 100 000 |

`int_sales_database__order` recompose l'essentiel à la maille commande
(statut, dates, ville/état du client, montants, score de satisfaction
agrégé) ; `int_sales_database__user` calcule un profil par utilisateur
(montant dépensé, nombre de commandes, produit favori) ;
`mrt_order_daily_report` agrège tout ça par jour et par état.

## Choix de modélisation à connaître

- **`sales_database` en `source()`, jamais construite par dbt.** Chargée
  par `scripts/load_raw_data.sh` (`bq load`), déclarée dans
  `models/sources.yml`.
- **La couche brute est 100% `STRING`.** Aucun typage à l'ingestion : les
  dates (`stg_sales_database__order`, format hétérogène `M/D/YYYY H:MM`),
  les nombres et les catégories manquantes sont gérés explicitement dans
  les modèles `staging`, avec `safe_cast` / `safe.parse_timestamp` pour ne
  jamais faire planter un run sur une valeur mal formée. Les dates sont
  ensuite converties en `DATETIME` Europe/Paris.
- **`feedback_id` n'est pas unique sur ce dataset brut** (~800 doublons).
  Sans test dans ce projet, la parade est structurelle plutôt que
  déclarative : `stg_sales_database__feedback` recompose une clé
  `concat(feedback_id, '_', order_id)`, garantie unique par construction.
  Même logique pour `order_item` (pas de clé naturelle) et `payment`
  (plusieurs versements par commande).
- **Pas de seeds.** Le seul référentiel utilisé dans le corrigé (mapping
  compte/région) vient de Google Sheets, absent de ce dataset -- rien à
  charger en seed ici.

## Dépannage

**`dbt debug` échoue avec une erreur d'authentification**
→ Relance `uv run gcloud auth application-default login`, puis vérifie que
`uv run gcloud config get-value project` correspond bien à `GCP_PROJECT_ID`.
Tu peux aussi relancer `uv run --env-file .env dbt debug --profiles-dir .`.

**`make load-raw` échoue avec `Permission denied` ou `403`**
→ Ton compte Google n'a probablement pas le rôle `BigQuery Admin` (ou au
minimum `BigQuery Data Editor` + `BigQuery Job User`) sur le projet.

**Les modèles compilent mais ramènent 0 ligne**
→ Vérifie que `BQ_RAW_DATASET` dans `.env` correspond bien au dataset
utilisé par `make load-raw` (même variable des deux côtés).

**`command not found: uv` / `bq` / `gcloud`**
→ Revoir la section [Prérequis](#prérequis) : ces outils s'installent
hors du projet, une seule fois par poste.

**`dbt: command not found` (hors `make`)**
→ Lance d'abord `uv sync`, puis préfixe tes commandes avec `uv run`
(ex. `uv run dbt run --profiles-dir .`).

## Aller plus loin

- Documentation dbt : https://docs.getdbt.com
- Adaptateur BigQuery : https://docs.getdbt.com/reference/warehouse-setups/bigquery-setup
- Une fois à l'aise sur ce projet, la suite logique est la transition
  dbt Cloud/local → dbt Core en environnement Databricks/Azure (voir la
  formation Vusion, Jour 2 - Synthèse).
