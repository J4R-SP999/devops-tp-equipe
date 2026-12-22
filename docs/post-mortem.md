# Post-mortem — Panne simulée et retour arrière (P8)

**Release de référence** : `v1.0.0` (SHA : `af7a2b4c0bfb4d91a6dbf0fd6b6be5c89b840c43`)  
**Image GHCR vérifiée** : `ghcr.io/j4r-sp999/devops-tp-equipe:af7a2b4c0bfb4d91a6dbf0fd6b6be5c89b840c43`  
**Date** : 2026-12-22 (UTC)

## Chronologie des événements

| Heure (UTC) | Rôle | Action | Observation / Résultat |
| --- | --- | --- | --- |
| `17:16:36` | B | `docker compose up --build -d` | Application et Prometheus démarrés |
| `17:17:03` | C | Vérification initiale | `app` `healthy`, `/health` = `{"status":"ok"}`, `/about` = `{"team":"devops-tp-equipe"}`, Prometheus `up` = **`1`** |
| `17:17:03` | B | Panne simulée : `docker compose stop app` | Conteneur `app` arrêté |
| `17:17:16` | C | Vérification Prometheus (`up`) | Cible `app:5000` passée à **`0`** (panne détectée en ~13 s) |
| `17:17:16` | A | Réparation : `docker compose start app` | Conteneur `app` redémarré |
| `17:17:28` | A / C | Vérification Prometheus (`up`) | Cible `app:5000` revenue à **`1`** (service rétabli en ~12 s) |
| `17:37:28` | D | Retour arrière Terraform (`v1.0.0`) | `terraform apply` (3 added) → `/health` `{"status":"ok"}`, `/about` `{"team":"devops-tp-equipe"}`, `terraform destroy` (3 destroyed) |

## Paragraphes par rôle

### A — Le Capitaine
L’application Flask expose `/health`, `/tasks`, `/metrics` et `/about` avec 6 tests automatisés (96,97 % de couverture) et a été publiée sous le tag `v1.0.0` après la validation complète de `main`. Pendant la panne simulée, la relance via `docker compose start app` a restauré le service en 12 secondes avec retour de la métrique Prometheus `up` à `1`. Les branches `develop` et `main` sont protégées par les vérifications `quality` et `security`.

### B — Le Maître des Conteneurs
L’image multi-stage s’exécute sous l’utilisateur non-root `appuser` (vérifié en local et sur l’image tirée de GHCR `ghcr.io/j4r-sp999/devops-tp-equipe:latest`), avec `HEALTHCHECK` actif (`healthy`) et 0 CVE `HIGH`/`CRITICAL` dans Trivy. Lors de l’exercice P8, l’arrêt du service (`docker compose stop app`) a provoqué une coupure nette et immédiatement visible dans Prometheus ; son redémarrage a confirmé la résilience du conteneur.

### C — Le Gardien du Pipeline
Le pipeline CI/CD (`quality`, `security`, `docker`, `terraform`, `deploy`) est vert sur `main` et a bloqué avec succès la PR volontairement invalide `#18` (`test/rouge`, `import json` inutilisé bloqué par `pre-commit` en local et par `ruff` en CI). Dependabot est actif et a déjà ouvert automatiquement les PR de mise à jour `pip` et `github-actions` vers `develop`. Pendant P8, la chronologie a été mesurée avec précision : `up = 1` à `17:17:03`, `up = 0` à `17:17:16`, retour à `up = 1` à `17:17:28`.

### D — L’Architecte du Cloud
L’infrastructure Terraform (`infra/`) a été validée (`fmt`, `init`, `validate`, `trivy config`) et testée simultanément sur deux workspaces isolés : `default`/`staging` (`http://localhost:8080/health` → `{"status":"ok"}`) et `production` (`http://localhost:8081/health` → `{"status":"ok"}`). Le job `deploy` sur `main` est passé au vert en 28 secondes. Le retour arrière vers l’image GHCR immuable du SHA `af7a2b4c0bfb4d91a6dbf0fd6b6be5c89b840c43` de `v1.0.0` a fonctionné du premier coup (`apply` → `/health` OK → `destroy`).

## Badges débloqués
- **A — Le Capitaine** : *Release à bon port* — **débloqué**
- **B — Le Maître des Conteneurs** : *Conteneur incassable* — **débloqué**
- **C — Le Gardien du Pipeline** : *Rien ne passe* — **débloqué**
- **D — L’Architecte du Cloud** : *Bâtisseur d’environnements* — **débloqué**
