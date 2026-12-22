# Réponses aux questions de l’atelier DevOps (A, B, C, D)

## A — Le Capitaine
> **Pourquoi protège-t-on `main` ? Quelle différence entre intégration, livraison et déploiement continus ?**

- **Protection de `main`** : `main` représente l’état stable, déployable et publié en production. La protéger empêche les pushes directs accidentels, impose de passer par une Pull Request avec relecture et exige que les vérifications automatiques (`quality`, `security`, etc.) soient vertes avant toute fusion.
- **Intégration continue (CI)** : chaque modification est fusionnée fréquemment et vérifiée automatiquement (lint, tests, sécurité, build).
- **Livraison continue (CD — Continuous Delivery)** : après la CI, le livrable (ici l’image Docker taguée et publiée sur GHCR) est **prêt** à être déployé à tout moment ; la mise en production reste déclenchée/validée par un humain.
- **Déploiement continu (CD — Continuous Deployment)** : toute modification validée par le pipeline est déployée **automatiquement** en production sans intervention manuelle.

## B — Le Maître des Conteneurs
> **Pourquoi un build multi-stage ? Pourquoi ne pas tourner en root ? Pourquoi étiqueter avec le SHA du commit ?**

- **Build multi-stage** : sépare l’étape de construction/installation (`builder`) de l’image finale d’exécution. L’image finale est plus légère, plus rapide à télécharger et contient moins de paquets/outils inutiles (surface d’attaque réduite).
- **Utilisateur non-root (`appuser`)** : applique le principe du moindre privilège. Si l’application est compromise, l’attaquant n’obtient pas les droits `root` dans le conteneur (ce qui limite fortement les risques d’escalade et d’impact sur l’hôte).
- **Tag par SHA du commit (`${{ github.sha }}`)** : contrairement à `latest` qui est mutable et change à chaque push, un tag SHA identifie **de façon unique et immuable** la version exacte du code. Cela garantit la traçabilité et permet un retour arrière fiable (comme en P8 avec le SHA de `v1.0.0`).

## C — Le Gardien du Pipeline
> **Que détectent le lint, les tests, Bandit, pip-audit, Gitleaks et Trivy ? Comment se complètent-ils ?**

- **Lint (`ruff`)** : qualité statique et style Python (imports inutilisés, erreurs de syntaxe potentielles, mauvaises pratiques).
- **Tests (`pytest` + `--cov=app --cov-fail-under=70`)** : comportement fonctionnel des routes et couverture minimale de 70 %.
- **Bandit** : analyse statique de sécurité (SAST) dans le code Python (secrets en dur, `debug=True`, écoute `0.0.0.0`, motifs dangereux).
- **pip-audit** : analyse de composition logicielle (SCA) des dépendances Python dans `requirements.txt` (CVE connues).
- **Gitleaks** : recherche de secrets (tokens, clés, mots de passe) dans les fichiers **et dans tout l’historique Git** (`fetch-depth: 0`).
- **Trivy** : scanner polyvalent (mode `fs`, `image` et `config`) qui détecte les vulnérabilités `HIGH`/`CRITICAL` et mauvaises configurations (code, conteneurs, Terraform).
- **Complémentarité** : défense en profondeur — `ruff` et `pytest` assurent la fiabilité du code, `bandit` analyse notre code Python, `pip-audit` les dépendances Python, `gitleaks` protège l’historique Git contre les fuites, et `trivy` couvre le dépôt, les images Docker et l’infrastructure Terraform.

## D — L’Architecte du Cloud
> **Pourquoi décrire l’infrastructure dans des fichiers ? Que se passerait-il si `terraform.tfstate` était commité ?**

- **Infrastructure as Code (IaC)** : décrire réseaux, images, conteneurs et ports dans des fichiers versionnés rend les environnements **reproductibles, auditables, réutilisables** (`staging`, `production`) et faciles à recréer ou supprimer à l’identique (`plan`, `apply`, `destroy`), sans erreurs manuelles.
- **Risque de commiter `terraform.tfstate`** :
  1. **Fuite de secrets** : le fichier d’état peut contenir des valeurs sensibles en clair (variables, identifiants, paramètres de ressources).
  2. **Conflits et corruption** : plusieurs développeurs écraseraient l’état réel de l’infrastructure via Git, désynchronisant Terraform de la réalité.
  C’est pourquoi `*.tfstate` et `*.tfstate.*` sont exclus via `.gitignore` (en équipe, on utilise un backend distant sécurisé et verrouillé).
