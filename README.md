# AcadémiX — Notes & Bulletins

Application full-stack de gestion académique (étudiants, cours, notes et bulletins) composée d'une API REST et d'une application cliente Flutter.

## Architecture du projet

Le dépôt `academix-notes-bulletins` est organisé en deux dossiers principaux :

- **`academix-backend/`** : API REST développée avec **Node.js** et **Express**, connectée à une base de données **MySQL** (`academix_db`) via le script `database.sql` et le serveur `server.js`.
- **`academix-flutter/`** : Application multiplateforme (Web, Android, Windows, etc.) développée avec **Flutter** et **Dart** (`lib/main.dart`) consommant l'API backend.

## Fonctionnalités déjà en place

- **CRUD Étudiants** connecté à MySQL (création, consultation, modification et suppression).
- **CRUD Cours** connecté à MySQL (création, consultation, modification et suppression).
- Base de données relationnelle structurée via `academix-backend/database.sql`.

## Installation et lancement

### 1. Base de données MySQL et Backend (`academix-backend`)

1. Démarrez **MySQL** (par exemple via XAMPP) et importez le script `academix-backend/database.sql` pour créer la base et les tables.
2. Vérifiez la configuration de connexion à MySQL dans `academix-backend/server.js` (et votre fichier `.env` si utilisé).
3. Installez les dépendances et lancez le serveur :

```powershell
cd academix-backend
npm install
npm start
