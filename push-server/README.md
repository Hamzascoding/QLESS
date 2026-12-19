# QLESS push-server

Petit serveur Node qui envoie les notifications push (FCM) aux citoyens, même application fermée.
Il remplace les Cloud Functions (plan Blaze payant) par un hébergement gratuit (Render).

## Fonctionnement

- Écoute `tickets` (statut `en_attente` ou `appele`) et toutes les files `establishments/*/queues/*`.
- « Votre tour approche » quand 3 personnes ou moins sont devant ; « C'est votre tour » quand un guichet appelle.
- Texte dans la langue du citoyen (`users/{uid}.langue`), rien si `users/{uid}.notifications == false`.
- Jetons lus dans `users/{uid}.fcmTokens` (écrits par l'app, `PushService`). Jetons invalides retirés.
- Alertes déjà envoyées notées dans `pushEnvois/{ticketId}` (pas de doublon après un redémarrage).
- Tickets `demo: true` ignorés.
- `GET /` renvoie l'état (`ok`, tickets suivis, pushs envoyés) pour le ping de maintien.

## Clé du compte de service (secrète)

Console Firebase > Paramètres du projet > Comptes de service > Générer une nouvelle clé privée.
Ne jamais la mettre dans Git. Elle va uniquement dans la variable d'environnement de Render.

## Déploiement sur Render (gratuit, sans carte)

1. Pousser ce dossier sur GitHub (dépôt QLESS-citoyen).
2. render.com > New > Web Service > choisir le dépôt.
   - Root Directory : `push-server`
   - Runtime : Node · Build : `npm install` · Start : `npm start`
   - Instance type : Free
3. Environment > `FIREBASE_SERVICE_ACCOUNT` = tout le contenu du fichier JSON de la clé.
4. Copier l'URL du service (`https://….onrender.com`).
5. cron-job.org (gratuit) > nouveau job : cette URL, toutes les 10 minutes.
   Sans ce ping, Render endort le service après 15 minutes sans requête entrante.

750 heures gratuites par mois chez Render : assez pour un service allumé en continu.

## Test local

```
npm install
npm test
FIREBASE_SERVICE_ACCOUNT="$(cat cle.json)" npm start
```
