# devops-tp-equipe — Atelier DevOps complet (A, B, C, D)

![CI](https://github.com/J4R-SP999/devops-tp-equipe/actions/workflows/ci.yml/badge.svg)

Application Flask de gestion de tâches avec supervision Prometheus, chaîne CI/CD GitHub Actions (qualité, sécurité, build/scan/publication GHCR, Terraform, déploiement) et déploiement reproductible via Docker Compose et Terraform.

> **Note** : Ce projet réunit les 4 missions de l’atelier (**A — Le Capitaine**, **B — Le Maître des Conteneurs**, **C — Le Gardien du Pipeline**, **D — L’Architecte du Cloud**), réalisées en solo sur le compte `J4R-SP999`.

## Équipe et rôles

| Lettre | Surnom | Responsabilité | Fichiers principaux | Badge |
| --- | --- | --- | --- | --- |
| A | Le Capitaine | Application Flask, tests, dépôt Git, release | `app.py`, `requirements*.txt`, `pytest.ini`, `tests/`, `README.md` | Release à bon port |
| B | Le Maître des Conteneurs | Docker, Compose, Prometheus, image GHCR | `Dockerfile`, `.dockerignore`, `docker-compose.yml`, `prometheus.yml`, job `docker` | Conteneur incassable |
| C | Le Gardien du Pipeline | CI qualité/sécurité, `pre-commit`, Dependabot | `.github/workflows/ci.yml`, `.pre-commit-config.yaml`, `.github/dependabot.yml` | Rien ne passe |
| D | L’Architecte du Cloud | Infrastructure as Code & déploiement | `infra/`, `.gitignore`, jobs `terraform` et `deploy` | Bâtisseur d’environnements |

## Architecture du pipeline CI/CD

```mermaid
flowchart LR
    P["Push / PR (develop, main)"] --> Q["quality: ruff, pytest, bandit, pip-audit"]
    P --> S["security: gitleaks, trivy fs"]
    Q --> DK["docker: build, trivy image, push GHCR (main)"]
    S --> DK
    P --> TF["terraform: fmt, init, validate, trivy config"]
    DK --> DP["deploy: terraform apply, /health, destroy (main)"]
    TF --> DP
```

| Job | Outils | Rôle |
| --- | --- | --- |
| `quality` | `ruff`, `pytest --cov=app --cov-fail-under=70`, `bandit`, `pip-audit` | Qualité du code, tests fonctionnels (couverture ≥ 70 %), SAST Python et audit des dépendances. |
| `security` | `gitleaks` (`fetch-depth: 0`), `trivy` (`fs`, `HIGH,CRITICAL`) | Détection de secrets dans tout l’historique Git et vulnérabilités critiques du dépôt. |
| `docker` | Buildx, Trivy image, GHCR (`sha` + `latest`) | Construit, scanne et publie l’image conteneur sur `ghcr.io/j4r-sp999/devops-tp-equipe` (sur `main`). |
| `terraform` | `terraform fmt/init/validate`, `trivy config` | Vérifie la syntaxe, la validité et la sécurité des fichiers `infra/`. |
| `deploy` | Terraform `apply`, `curl /health`, `destroy` | Déploie l’image du SHA, vérifie `/health` sur le port `8080`, puis nettoie (sur `main`). |

## Commandes Python (Rôle A & C)

```powershell
py -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt -r requirements-dev.txt
ruff check .
pytest --cov=app --cov-fail-under=70 --cov-report=term-missing
bandit -r app.py
pip-audit -r requirements.txt
python app.py
# Routes disponibles : /health, /tasks, /tasks/<id>/done, /metrics, /about
```

### Hooks `pre-commit` et Dependabot (Rôle C)

```powershell
pip install pre-commit
pre-commit install
pre-commit run --all-files
```

## Commandes Docker & Prometheus (Rôle B)

```powershell
# Build & vérifications locales
docker build -t tp-devops:local .
docker run --rm tp-devops:local whoami   # attendu : appuser
docker compose up --build -d
curl http://localhost:5000/health
docker compose ps                        # attendu : healthy
# Prometheus : http://localhost:9090 -> requête "up" = 1
docker compose down

# Image publiée sur GHCR
docker pull ghcr.io/j4r-sp999/devops-tp-equipe:latest
docker run --rm -p 5000:5000 ghcr.io/j4r-sp999/devops-tp-equipe:latest
```

## Commandes Terraform (Rôle D)

```powershell
cd infra
terraform fmt -recursive
terraform init
terraform validate

# Test local (staging)
terraform plan -var image=ghcr.io/j4r-sp999/devops-tp-equipe:latest
terraform apply -var image=ghcr.io/j4r-sp999/devops-tp-equipe:latest
curl http://localhost:8080/health

# Deux environnements simultanés (staging: 8080, production: 8081)
terraform workspace new production
terraform apply -var image=ghcr.io/j4r-sp999/devops-tp-equipe:latest -var environment=production -var external_port=8081
curl http://localhost:8080/health
curl http://localhost:8081/health

# Nettoyage
terraform destroy -var image=ghcr.io/j4r-sp999/devops-tp-equipe:latest -var environment=production -var external_port=8081
terraform workspace select default
terraform destroy -var image=ghcr.io/j4r-sp999/devops-tp-equipe:latest
```

## Difficultés rencontrées et solutions

- **Compatibilité `Werkzeug==2.2.2` sur Python 3.14** : erreur `AttributeError: module 'ast' has no attribute 'Str'` lors de `pytest`. Résolu en mettant à niveau `Flask==3.1.3`, `Werkzeug==3.1.9` et `gunicorn==22.0.0` (ce qui corrige aussi les **27 vulnérabilités** signalées par `pip-audit`).
- **Scope OAuth GitHub pour `.github/workflows/`** : le push d’un fichier workflow requiert le scope `workflow` (`gh auth refresh -h github.com -s workflow`).
- **Mode solo et protection de branche** : GitHub interdit l’auto-approbation d’une PR ; la relecture croisée A↔B et C↔D n’est donc pas bloquante en solo.

## Réponses aux questions de l’atelier

Voir [docs/reponses-questions.md](docs/reponses-questions.md) pour les réponses complètes aux questions des rôles A, B, C et D.
