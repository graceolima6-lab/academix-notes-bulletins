# AcadémiX — Notes & Bulletins

Application mobile de gestion académique : étudiants, cours, enseignants, notes et bulletins.

- **`academix-flutter/`** : application Flutter.
- **`academix-backend/`** : API REST Node.js / Express, reliée à une base MySQL.
- **`index.html`** : maquette web de départ, avec des données fictives. Elle n'utilise pas l'API.

## Droits par rôle

| | Administrateur | Enseignant | Étudiant |
|---|---|---|---|
| Tableau de bord | Tout | Ses cours | — |
| Étudiants | Gestion complète | Lecture (ses promotions) | — |
| Cours | Gestion complète | Lecture (les siens) | Lecture (sa promotion) |
| Enseignants | Gestion complète | — | — |
| Notes | Tous les cours | Ses cours | — |
| Bulletin et PDF | Tous | — | Le sien |
| Simulateur de moyenne | — | — | Ses cours |
| Utilisateurs (comptes) | Gestion complète | — | — |

Ces droits sont vérifiés par l'API. L'application se contente d'adapter son menu.

## 1. Lancer l'API

Prérequis : Node.js 20 ou plus récent, et MySQL démarré (par exemple avec XAMPP).

1. Importez `academix-backend/database.sql` dans phpMyAdmin. Le script crée la base `academix_db`.
2. Installez et démarrez l'API :

```powershell
cd academix-backend
npm install
npm run setup
npm start
```

`npm run setup` crée le fichier `.env` avec une clé secrète aléatoire. Vérifiez-y les accès MySQL. Ce fichier ne doit jamais être publié.

**Votre base existait déjà ?** Ne réimportez pas le script. Lancez une seule fois `npm run hash-passwords`, qui remplace les mots de passe en clair par leur empreinte.

### Comptes de démonstration

| Rôle | Email | Mot de passe |
|---|---|---|
| Administrateur | `admin@academix.edu` | `admin123` |
| Enseignant | `marc@academix.edu` | `prof123` |
| Étudiant | `claire@academix.edu` | `etu123` |

Ces mots de passe sont publics : changez-les avant tout usage réel, dans l'écran **Utilisateurs**.

Un étudiant peut aussi se connecter avec son matricule.

### Créer un compte

Connecté en administrateur, créez d'abord la fiche de l'étudiant ou de l'enseignant, puis son compte dans **Utilisateurs** en choisissant cette fiche. Sans fiche liée, la personne se connecte mais ne voit aucune donnée.

## 2. Lancer l'application

```powershell
cd academix-flutter
flutter pub get
flutter run
```

Sous Windows, `flutter pub get` demande d'activer le mode développeur (`start ms-settings:developers`).

## 3. Utiliser un vrai téléphone

1. Connectez le téléphone et l'ordinateur au même réseau Wi-Fi.
2. Sur l'ordinateur, trouvez l'adresse IPv4 avec `ipconfig`, par exemple `192.168.1.20`.
3. Autorisez Node.js dans le pare-feu Windows, sur les réseaux privés.
4. Dans le navigateur du téléphone, ouvrez `http://192.168.1.20:3000/api/health`. La réponse doit être `{"status":"OK"}`.
5. Dans l'application, touchez **Adresse du serveur** et saisissez `http://192.168.1.20:3000`.

## 4. Générer l'APK

```powershell
flutter build apk --release
```

Le fichier est créé dans `academix-flutter/build/app/outputs/flutter-apk/app-release.apk`.
Pour fixer l'adresse par défaut, ajoutez `--dart-define=API_URL=http://192.168.1.20:3000`.

## 5. Tests

```powershell
cd academix-backend
npm test
```

```powershell
cd academix-flutter
flutter analyze
flutter test
```

Les tests de l'API recréent une base séparée, `academix_test`. Ils ne touchent pas à `academix_db`.

## 6. Organisation du code

```
academix-backend/
  server.js            démarrage
  src/app.js           assemblage des routes
  src/routes/          une route par ressource
  src/middleware/      vérification du jeton et du rôle
  src/utils/           validation, calcul des moyennes, erreurs
academix-flutter/lib/
  main.dart            session et thème
  services/            appels à l'API, stockage du jeton
  models/              objets échangés avec l'API
  views/               un fichier par écran
  widgets/             éléments partagés
  bulletin_pdf_service.dart
```

### Règles de calcul

- Moyenne d'un cours : `CC × pondération CC + examen × pondération examen`.
- Moyenne générale : moyenne des cours pondérée par les crédits.
- Un cours sans note ne vaut pas 0 : le bulletin est « Incomplet » et sa moyenne provisoire.
