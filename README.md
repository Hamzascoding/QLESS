# QLESS · Citoyen

QLESS remplace la file d'attente physique des administrations (mairies, postes, hôpitaux, CNSS, CNAM) par un ticket virtuel.
Le citoyen prend son ticket sur son téléphone, suit sa position en direct et reçoit une alerte quand son tour approche.

Projet SUP'COM 2026-2027. Le projet comprend deux applications Flutter qui partagent la même base Firebase (`qless-41f86`) :

| Application | Utilisateurs | Dépôt |
|---|---|---|
| **QLESS-citoyen** (ce dépôt) | Citoyens | https://github.com/Hamzascoding/QLESS |
| **QLESS-guichet** | Agents de guichet | https://github.com/Hamzascoding/QLESS-guichet |

## Fonctionnalités principales

- Inscription et connexion (rôle `citoyen`).
- Recherche d'établissements, regroupés par catégorie, avec le nombre de services ouverts.
- Fiche d'un établissement : carte, itinéraire, horaires, services, état de chaque file en direct.
- Prise de ticket (un seul ticket actif par service), annulation tant qu'il est en attente.
- Suivi en direct : position, attente estimée, appel au guichet, en service, terminé, absent.
- Notifications « votre tour approche » (3 personnes ou moins devant) et « c'est votre tour ».
- Français, arabe (droite à gauche) et anglais. Profil : nom, mot de passe, langue, notifications, aide, avis.

## Architecture

```
QLESS-citoyen (Flutter) ─┐
                         ├─ Firebase Auth + Cloud Firestore (données, règles de sécurité, temps réel)
QLESS-guichet (Flutter) ─┘                    │
                                push-server/ (Node.js) ─ FCM → téléphone du citoyen
```

- Les deux applications lisent et écrivent dans Firestore avec le SDK Firebase. Il n'y a pas d'API REST propre au projet.
- Les actions critiques (prise de ticket, annulation, appel, clôture) sont des transactions Firestore : deux demandes simultanées ne peuvent pas obtenir le même numéro.
- Les écrans écoutent Firestore en direct (`snapshots()`) : une action au guichet apparaît aussitôt chez le citoyen, et inversement.
- `firestore.rules` contrôle les droits : un citoyen n'agit que sur ses tickets, un agent que sur son établissement.

| Dossier | Contenu |
|---|---|
| `lib/screens/` | Écrans |
| `lib/services/` | Accès à Firebase (tickets, établissements, compte, notifications) |
| `lib/models/` | Modèles (`Ticket`, `Establishment`, `TicketView`) |
| `lib/core/` | Thème, traductions, composants partagés |
| `firestore.rules` | Règles de sécurité des deux applications |
| `push-server/` | Serveur de notifications push (facultatif) |
| `test/` | Tests unitaires |

## Prérequis

- Flutter 3.47 ou plus récent (Dart 3.13) : `flutter doctor` ne doit signaler aucune erreur pour Android.
- Android Studio (SDK Android) et un téléphone Android en débogage USB, ou un émulateur.
- Pour le backend : Node.js, et Firebase CLI (`npm install -g firebase-tools`).

## Installer et lancer le frontend

```
git clone https://github.com/Hamzascoding/QLESS.git
cd QLESS
flutter pub get
flutter run
```

La configuration Firebase est déjà dans le dépôt (`lib/firebase_options.dart`, `android/app/google-services.json`) : l'application se connecte directement à la base partagée.

Tests et version à installer :

```
flutter test
flutter build apk --release
```

L'APK est créé dans `build/app/outputs/flutter-apk/app-release.apk`. Pour l'installer, le copier sur le téléphone, l'ouvrir et autoriser l'installation depuis cette source.

Pour essayer le parcours complet : prendre un ticket ici, puis l'appeler depuis QLESS-guichet. Un service n'accepte des tickets que si un guichet ouvert le traite.

## Installer et lancer le backend

Le backend est hébergé par Firebase : il est déjà en ligne et rien n'est à démarrer pour utiliser les applications.

### 1. Règles de sécurité (après une modification de `firestore.rules`)

```
firebase login
firebase deploy --only firestore:rules --project qless-41f86
```

Il faut un compte membre du projet Firebase.

### 2. Utiliser son propre projet Firebase (facultatif)

1. Créer un projet sur https://console.firebase.google.com, activer Authentication (e-mail et mot de passe) et Firestore.
2. Lancer `flutterfire configure` dans les deux applications.
3. Déployer les règles avec la commande ci-dessus et l'identifiant du nouveau projet.
4. Créer les établissements et leurs services dans Firestore (voir le tableau plus bas). Les guichets sont créés à la première connexion d'un agent.

### 3. Émulateur local (facultatif, Java 21 ou plus récent)

```
firebase emulators:start --only firestore
```

Il sert à essayer les règles. Les applications utilisent toujours la base en ligne.

### 4. Serveur de notifications push (facultatif)

Sans ce serveur, les notifications fonctionnent tant que l'application est ouverte ou récemment en arrière-plan. Le serveur les envoie aussi quand elle est fermée.

```
cd push-server
npm install
npm test
npm start
```

`npm start` demande la variable d'environnement `FIREBASE_SERVICE_ACCOUNT` (clé du compte de service, jamais dans Git). Détails et déploiement : [push-server/README.md](push-server/README.md).

## Base de données (Firestore)

| Chemin | Contenu |
|---|---|
| `users/{uid}` | role (`citoyen` / `agent`), profil, email, langue, notifications, fcmTokens[], etablissementId (agents) |
| `establishments/{id}` | nom, categorie, adresse, horaires, position (facultatif) |
| `establishments/{id}/services/{sid}` | nom, tempsMoyen (min/personne), actif, prefixe (facultatif) |
| `establishments/{id}/queues/{sid}` | etat, dernierNumero, ticketEnCours, attente[], actifs[], jour |
| `establishments/{id}/guichets/{gid}` | nom, numero, serviceIds[], etat, agentUid, ticketEnCoursId |
| `tickets/{id}` | numero, prefixe, utilisateur, etablissementId, serviceId, statut, guichetNom, horodatages, demo (facultatif) |
| `feedback/{id}` | utilisateur, message, langue, creeLe |

Statuts d'un ticket : `en_attente` → `appele` → `en_service` → `termine`, ou `annule` / `absent`.
La numérotation repart de 1 chaque jour (UTC), au premier ticket quand la file n'a plus aucun ticket actif.
