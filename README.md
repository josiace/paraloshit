# CodeNaka — Apprends à coder, partout, même hors ligne

Application **multiplateforme** (Flutter) d'apprentissage de la programmation avec back-end **Django**.

- 📚 **Cours** en markdown (théorie, exemples, tableaux)
- 🧠 **Quiz** corrigés automatiquement côté serveur
- 💻 **Exercices de code** : l'étudiant écrit du code, le serveur l'exécute et vérifie les tests (Python et JavaScript)
- 🛡️ **Rôles** : les comptes **administrateurs** créent les cours, leçons, exercices et quiz **depuis l'application**
- 📴 **Mode hors ligne** : tout le contenu publié est téléchargé et mis en cache ; lecture, progression et rédaction de code fonctionnent sans internet, la synchronisation se fait au retour de la connexion

---

## 1. Back-end Django

```bash
cd backend
python -m venv venv
source venv/bin/activate        # Windows : venv\Scripts\activate
pip install -r requirements.txt

python manage.py migrate
python manage.py seed_demo      # données de démo + comptes
python manage.py runserver
```

API sur `http://localhost:8000/api/` · interface admin Django sur `http://localhost:8000/admin/`

**Comptes de démo** (créés par `seed_demo`) :

| Compte | Mot de passe | Rôle |
|---|---|---|
| `admin` | `admin1234` | Administrateur |
| `etudiant` | `etudiant1234` | Étudiant |

### Endpoints principaux

| Méthode | URL | Description |
|---|---|---|
| POST | `/api/auth/register/` | Inscription |
| POST | `/api/auth/login/` | Connexion (JWT access + refresh) |
| POST | `/api/auth/refresh/` | Rafraîchir le token |
| GET | `/api/auth/me/` | Profil courant + rôle |
| GET/POST/PATCH/DELETE | `/api/courses/` | Cours (écriture : admin) |
| GET | `/api/courses/bundle/` | **Tout le contenu publié en 1 requête** (cache hors ligne) |
| GET/POST/… | `/api/lessons/` | Leçons (écriture : admin) |
| GET/POST/… | `/api/exercises/` | Exercices (écriture : admin) |
| POST | `/api/exercises/<id>/submit/` | Soumettre du code → exécution + tests |
| GET/POST/… | `/api/quiz-questions/` | Questions de quiz (écriture : admin) |
| POST | `/api/lessons/<id>/quiz/submit/` | Corriger un quiz |
| GET/POST | `/api/progress/` | Progression de l'étudiant |

> ⚠️ Les bonnes réponses du quiz ne sont **jamais** envoyées aux étudiants (correction côté serveur uniquement).

### Exécution du code soumis

Le code tourne dans un sous-processus isolé (timeout 6 s, sortie limitée, répertoire temporaire jetable). Deux formats de tests (JSON) :

```json
[
  {"name": "Cas simple", "input": "", "expected_output": "Bonjour"},
  {"name": "Avec entrée", "input": "12\n", "expected_output": "majeur"},
  {"name": "Assert", "assert_code": "assert somme(2, 3) == 5"}
]
```

Production : `gunicorn config.wsgi` avec `DJANGO_SECRET_KEY`, `DJANGO_DEBUG=0`, `DJANGO_ALLOWED_HOSTS`, `DJANGO_CORS_ORIGINS`.

## 2. Application Flutter

```bash
cd mobile
flutter pub get
flutter run            # ou flutter run -d chrome, -d windows, etc.
```

Configure l'adresse du serveur sur l'écran de connexion (« Choisir un serveur ») :

- émulateur Android : `http://10.0.2.2:8000`
- navigateur / desktop : `http://localhost:8000`
- appareil réel : l'adresse IP locale de ta machine

### Fonctionnement hors ligne

1. À chaque connexion (et via « tirer pour rafraîchir »), l'app télécharge le **bundle** complet du contenu publié et le stocke localement.
2. **Sans internet** : les cours, leçons et exercices restent accessibles, la progression est enregistrée localement et mise en file.
3. Au retour de la connexion, la file est **rejouée automatiquement** (marquage des leçons terminées).
4. La correction des quiz et l'exécution du code exigent le serveur (les bonnes réponses ne sont jamais stockées sur l'appareil) — l'app l'indique clairement.

### Espace administrateur (dans l'app)

Connecté avec un compte admin, une icône ⚙️ apparaît dans la barre d'accueil :

- créer / modifier / publier des **cours**
- créer des **leçons** (éditeur markdown intégré)
- ajouter des **exercices** (énoncé, code de départ, points, **tests JSON**)
- ajouter des **questions de quiz** (choix multiples + explication)

## 3. Structure du projet

```
backend/                  API Django + DRF
  accounts/               Utilisateurs, rôles, JWT
  learning/               Cours, leçons, exercices, quiz, progression
  learning/runner.py      Exécution sécurisée du code soumis
mobile/                   Application Flutter
  lib/api/                Client HTTP (JWT + refresh auto)
  lib/services/           Cache local + file de synchronisation
  lib/providers/          État global (online/offline)
  lib/screens/            Écrans étudiant + écrans admin
```

## 4. APK sans rien installer

Chaque push sur `main` (ou via **Actions → Build CodeNaka → Run workflow**) déclenche la compilation automatique :

- ouvre l'onglet **Actions** du dépôt → clique sur le dernier run **Build CodeNaka**
- télécharge l'artefact **`codenaka-apk`** (APK universel + APK par architecture) ou **`codenaka-web`**

> Les artefacts restent disponibles 90 jours.

## 5. Tests

```bash
# Back-end : test de bout en bout de l'API
cd backend && python smoke_test.py

# Front-end
cd mobile && flutter test
```
