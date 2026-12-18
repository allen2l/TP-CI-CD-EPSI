# TP CI/CD – Application ToDo Flask

**EPSI Paris – Master M1 Infra/Cyber – 2026/2027**

## Équipe du projet CI/CD

- SEVILLE Zacharie — Infra
- BESSON Jeremy — Cyber
- TABUGUIA FOUDIE Francis — Cyber

## 1. Objectif du projet

L'objectif de ce TP est de mettre en place une chaîne d'intégration et de déploiement continus (CI/CD) pour une application web de gestion de tâches développée en Python avec Flask.

Le projet couvre l'automatisation des tests, la conteneurisation, la publication des images Docker, le déploiement en préproduction, la sécurisation des connexions et le retour arrière en cas d'échec.

Application de départ : [faizan35/todo-app-python](https://github.com/faizan35/todo-app-python).

## 2. Technologies utilisées

| Technologie | Utilisation |
|---|---|
| Python / Flask | Application web |
| Git / GitHub | Gestion du code source |
| Pytest | Tests automatisés |
| GitHub Actions | Pipeline CI/CD |
| Docker | Conteneurisation |
| GitHub Container Registry (GHCR) | Stockage des images Docker |
| VirtualBox | Virtualisation |
| Ubuntu Server | Serveur de préproduction |
| SSH | Administration et déploiement distant |
| Tailscale | Connexion réseau privée |
| VS Code | Environnement de développement |

## 3. Architecture CI/CD

```mermaid
flowchart TD
    A["Développement et Git"] --> B["Pull Request"]
    B --> C["GitHub Actions : tests Pytest"]
    C --> D["Construction Docker"]
    D --> E["Vérification HTTP"]
    E --> F["Publication GHCR sur main"]
    F --> G["Connexion Tailscale et SSH"]
    G --> H["VM Ubuntu : préproduction"]
    H --> I["Vérification health et version"]
    I -->|Succès| J["Déploiement validé"]
    I -->|Échec| K["Rollback automatique"]
```

## 4. Installation et démarrage local

### Prérequis

- Git
- Python 3
- Docker Desktop pour une exécution conteneurisée

### Installation sous Windows PowerShell

```powershell
git clone https://github.com/allen2l/TP-CI-CD-EPSI.git
cd TP-CI-CD-EPSI
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m pip install -r requirements-dev.txt
.\.venv\Scripts\python.exe app.py
```

L'application est accessible à l'adresse :

http://localhost:5000

## 5. Fonctionnalités de l'application

L'application permet :

- L'ajout de tâches.
- La validation des tâches terminées.
- La suppression de tâches.
- La vérification de l'état de santé du service.
- La consultation de la version déployée.

### Routes HTTP

| Route | Résultat attendu |
|---|---|
| GET / | Interface de gestion des tâches |
| GET /health | HTTP 200 : {"status":"ok"} |
| GET /version | HTTP 200 : {"version":"2.0.0"} |
| Route inexistante | HTTP 404 |

## 6. Tests automatisés

Les tests sont disponibles dans le fichier `tests/test_app.py`.

Exécution sous PowerShell :

```powershell
.\.venv\Scripts\python.exe -m pytest -v
```

Cinq tests automatisés sont implémentés :

- `test_home` : disponibilité de la page d'accueil.
- `test_health` : état de santé de l'application.
- `test_version` : validation de la version.
- `test_not_found` : gestion des erreurs HTTP 404.
- `test_add_task` : validation de l'ajout d'une tâche.

Une erreur volontaire a également été introduite afin de démontrer que le pipeline détecte un test en échec. La correction a ensuite permis de rétablir une CI fonctionnelle.

## 7. Conteneurisation Docker

Construction de l'image :

```powershell
docker build -t todo-app:local .
```

Démarrage du conteneur :

```powershell
docker run -d --name todo-app-local -p 5000:5000 todo-app:local
```

Vérification du fonctionnement :

```powershell
curl.exe -f http://localhost:5000/health
curl.exe -f http://localhost:5000/version
docker logs todo-app-local
```

Arrêt et suppression du conteneur local :

```powershell
docker rm -f todo-app-local
```

## 8. Registre d'images Docker

Les images sont publiées sur GitHub Container Registry (GHCR).

Image du projet :

`ghcr.io/allen2l/todo-app`

Récupération de la version 2.0.0 :

```powershell
docker pull ghcr.io/allen2l/todo-app:2.0.0
docker run --rm -p 5000:5000 ghcr.io/allen2l/todo-app:2.0.0
```

Les images sont identifiées à l'aide :

- D'un numéro de version.
- Du commit Git correspondant.
- D'un digest SHA-256.

L'utilisation du digest garantit le déploiement de l'image exacte précédemment validée.

## 9. Pipeline GitHub Actions

Le workflow est disponible dans :

[.github/workflows/ci.yml](.github/workflows/ci.yml)

Il contient trois jobs principaux :

| Job | Fonction |
|---|---|
| tests | Installation des dépendances et exécution des tests Pytest |
| docker-build | Construction Docker, vérification HTTP et publication GHCR |
| deploy-preprod | Déploiement automatique sur la VM Ubuntu |

Les branches `feature/**` et les Pull Requests déclenchent les contrôles d'intégration continue.

La publication des images et le déploiement en préproduction sont déclenchés uniquement lors d'un push sur la branche `main`, après validation des étapes précédentes.

## 10. Infrastructure de préproduction

L'environnement de préproduction repose sur :

- Une machine virtuelle Ubuntu Server.
- L'hyperviseur VirtualBox.
- Docker Engine.
- Un serveur SSH.
- Un réseau privé Tailscale.

Le runner GitHub Actions rejoint temporairement le réseau Tailscale, établit une connexion SSH avec la VM et exécute le déploiement.

Le conteneur de préproduction est nommé `todo-app-preprod` et utilise le port 5000.

## 11. Sécurisation du pipeline

Les mesures de sécurité mises en place comprennent :

- L'utilisation d'une clé SSH dédiée.
- La vérification stricte de l'identité du serveur SSH.
- Le stockage de la clé privée dans les secrets GitHub Actions.
- L'utilisation d'un réseau privé Tailscale.
- L'authentification fédérée du runner.
- La limitation des permissions des jobs GitHub Actions.
- L'identification des images Docker par digest.

### Variables GitHub Actions

- `TS_CLIENT_ID`
- `PREPROD_HOST`
- `PREPROD_KNOWN_HOSTS`

### Secret GitHub Actions

- `PREPROD_SSH_KEY`

Les clés privées et les identifiants confidentiels ne doivent jamais être publiés dans le dépôt Git.

## 12. Déploiement et rollback

Le script de déploiement est disponible dans :

[scripts/deploy.sh](scripts/deploy.sh)

Son fonctionnement est le suivant :

1. Récupération de l'image Docker par digest.
2. Identification de l'image précédemment déployée.
3. Démarrage du nouveau conteneur.
4. Vérification des endpoints `/health` et `/version`.
5. Validation du déploiement ou restauration de l'image précédente.

### Rollback automatique

Une version attendue volontairement incorrecte (99.0.0) a été configurée afin de provoquer un échec du déploiement.

Le script a détecté l'incohérence et restauré l'image précédente.

Le pipeline signale l'échec du déploiement, même lorsque le rollback réussit.

### Rollback manuel

Un retour manuel de la version 2.0.0 vers la version 1.0.0 a également été démontré.

La version 2.0.0 a ensuite été remise en service et vérifiée.

## 13. Preuves et résultats

- [Pull Request : ajout des routes et des tests](https://github.com/allen2l/TP-CI-CD-EPSI/pull/1)
- [Échec volontaire de la CI](https://github.com/allen2l/TP-CI-CD-EPSI/actions/runs/49957339465)
- [Correction et validation de la CI](https://github.com/allen2l/TP-CI-CD-EPSI/actions/runs/49957787934)
- [Pull Request : version 2.0.0 et déploiement par digest](https://github.com/allen2l/TP-CI-CD-EPSI/pull/6)
- [Démonstration du rollback automatique](https://github.com/allen2l/TP-CI-CD-EPSI/actions/runs/50391845601)
- [Rétablissement du pipeline CI/CD](https://github.com/allen2l/TP-CI-CD-EPSI/actions/runs/50394374146)

## 14. Limites et améliorations possibles

La machine virtuelle de préproduction est hébergée sur un ordinateur personnel. Elle doit être démarrée et connectée à Tailscale pour permettre le déploiement distant.

Lorsque l'ordinateur est éteint, le service de préproduction n'est pas accessible, mais le dépôt GitHub, les images publiées et les historiques des pipelines restent consultables.

Pour un environnement de production réel, plusieurs améliorations pourraient être envisagées :

- Utilisation d'un serveur WSGI et désactivation du mode debug Flask.
- Surveillance continue et alertes.
- Analyse automatisée des vulnérabilités.
- Stockage persistant des données.
- Renforcement des contrôles d'accès.

## 15. Conclusion

Ce TP a permis de mettre en œuvre une chaîne CI/CD couvrant le développement, les tests automatisés, la conteneurisation, la gestion des versions, le déploiement sécurisé et les mécanismes de restauration en cas d'échec.

Il mobilise des compétences complémentaires en infrastructure, cybersécurité et DevOps.

## Licence

Ce projet s'appuie sur une application open source existante. Les conditions de licence d'origine sont conservées dans le fichier [LICENSE](LICENSE).
