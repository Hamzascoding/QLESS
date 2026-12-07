# QLESS · Citoyen

Application Flutter des citoyens : ticket virtuel, suivi de la file en direct, notification quand le tour approche.
Projet SUP'COM 2026-2027. Base partagée avec QLESS-guichet (Firebase, projet `qless-41f86`).

## Fonctions

- Inscription et connexion (rôle `citoyen`).
- Recherche d'établissements, services avec attente estimée.
- Prise de ticket (un seul ticket actif par service), annulation tant qu'il est en attente.
- Suivi en direct : position, attente estimée, appel au guichet, en service, terminé, absent.
- Notifications locales (tour proche, appel). Elles marchent quand l'application tourne ou est en arrière-plan.
- Français et arabe (droite à gauche). Profil : nom, mot de passe, langue, notifications, aide, avis.

## Lancer

```
flutter pub get
flutter run
flutter test
```

## Base de données (Firestore)

| Chemin | Contenu |
|---|---|
| `users/{uid}` | role (`citoyen` / `agent`), profil, langue, notifications, etablissementId (agents) |
| `establishments/{id}` | nom, categorie, adresse, horaires, ouvert |
| `establishments/{id}/services/{sid}` | nom, tempsMoyen (min/personne), actif, prefixe (facultatif) |
| `establishments/{id}/queues/{sid}` | etat, dernierNumero, ticketEnCours, attente[], actifs[], jour |
| `establishments/{id}/guichets/{gid}` | nom, numero, serviceIds[], etat, agentUid, ticketEnCoursId |
| `tickets/{id}` | numero, prefixe, utilisateur, service, statut, guichetNom, horodatages |
| `feedback/{id}` | utilisateur, message, langue, creeLe |

Statuts d'un ticket : `en_attente` → `appele` → `en_service` → `termine`, ou `annule` / `absent`.
La numérotation repart de 1 chaque jour (UTC), au premier ticket quand la file est vide.

## Règles de sécurité

Les règles sont dans `firestore.rules`. Après chaque modification :

```
firebase deploy --only firestore:rules --project qless-41f86
```

Le dossier `functions/` n'est pas utilisé (pas de forfait payant) : toute la logique est dans les applications.
