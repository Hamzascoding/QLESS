'use strict';

// Serveur de notifications push QLESS.
// Surveille les tickets actifs et les files (establishments/*/queues/*),
// puis envoie un push FCM au citoyen quand son tour approche (3 personnes ou moins)
// et quand un guichet l'appelle. Fonctionne même si l'application est fermée.
//
// Variables d'environnement :
//   FIREBASE_SERVICE_ACCOUNT  JSON complet de la clé du compte de service (obligatoire)
//   PORT                      port HTTP pour le ping de maintien (défaut 8080)

const http = require('http');
const admin = require('firebase-admin');
const { ACTIFS_SUIVIS, alerte, message, tag } = require('./logic');

const brut = process.env.FIREBASE_SERVICE_ACCOUNT;
if (!brut) {
  console.error('FIREBASE_SERVICE_ACCOUNT manquant.');
  process.exit(1);
}
admin.initializeApp({ credential: admin.credential.cert(JSON.parse(brut)) });

const db = admin.firestore();
const fcm = admin.messaging();

const tickets = new Map(); // ticketId -> données du ticket actif
const files = new Map(); // "etablissementId/serviceId" -> numéros en attente
const envoyes = new Set(); // "ticketId:type" déjà traités (cache de pushEnvois)
let pushs = 0;

const cleFile = (t) => `${t.etablissementId}/${t.serviceId}`;

/** Marque l'alerte comme envoyée dans pushEnvois/{ticketId}. Renvoie false si elle l'était déjà. */
async function reserver(ticketId, type) {
  const cle = tag(ticketId, type);
  if (envoyes.has(cle)) return false;
  const ref = db.collection('pushEnvois').doc(ticketId);
  const ok = await db.runTransaction(async (tx) => {
    const d = await tx.get(ref);
    if (d.exists && d.get(type) === true) return false;
    tx.set(ref, { [type]: true, majLe: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });
    return true;
  });
  envoyes.add(cle);
  return ok;
}

async function envoyer(ticketId, t, type) {
  if (!(await reserver(ticketId, type))) return;

  const userRef = db.collection('users').doc(t.utilisateur);
  const user = (await userRef.get()).data() || {};
  if (user.notifications === false) return;
  const jetons = Array.isArray(user.fcmTokens) ? user.fcmTokens.filter((j) => typeof j === 'string') : [];
  if (jetons.length === 0) return;

  const { title, body } = message(type, t, files.get(cleFile(t)), user.langue);
  const res = await fcm.sendEachForMulticast({
    tokens: jetons,
    notification: { title, body },
    data: { ticketId, type },
    android: {
      priority: 'high',
      notification: { channelId: 'qless_tour', tag: tag(ticketId, type) },
    },
    apns: { payload: { aps: { sound: 'default' } } },
  });
  pushs += res.successCount;

  // Retire les jetons qui ne sont plus valides (application désinstallée, etc.).
  const morts = [];
  res.responses.forEach((r, i) => {
    const code = r.error && r.error.code;
    if (code === 'messaging/registration-token-not-registered' || code === 'messaging/invalid-registration-token') {
      morts.push(jetons[i]);
    }
  });
  if (morts.length) await userRef.update({ fcmTokens: admin.firestore.FieldValue.arrayRemove(...morts) });
}

function evaluer(ticketId) {
  const t = tickets.get(ticketId);
  if (!t || !t.utilisateur) return;
  const type = alerte(t, files.get(cleFile(t)));
  if (type) envoyer(ticketId, t, type).catch((e) => console.error(`Push ${ticketId}:${type}`, e.message));
}

// Tickets en attente ou appelés.
db.collection('tickets')
  .where('statut', 'in', ACTIFS_SUIVIS)
  .onSnapshot(
    (snap) => {
      for (const ch of snap.docChanges()) {
        if (ch.type === 'removed') {
          tickets.delete(ch.doc.id);
          envoyes.delete(tag(ch.doc.id, 'approche'));
          envoyes.delete(tag(ch.doc.id, 'appele'));
          db.collection('pushEnvois').doc(ch.doc.id).delete().catch(() => {});
        } else {
          tickets.set(ch.doc.id, ch.doc.data());
          evaluer(ch.doc.id);
        }
      }
    },
    (e) => {
      console.error('Écoute des tickets interrompue :', e.message);
      process.exit(1); // l'hébergeur redémarre le service
    },
  );

// Files d'attente de tous les établissements.
db.collectionGroup('queues').onSnapshot(
  (snap) => {
    for (const ch of snap.docChanges()) {
      const serviceId = ch.doc.id;
      const etablissementId = ch.doc.ref.parent.parent.id;
      const cle = `${etablissementId}/${serviceId}`;
      if (ch.type === 'removed') {
        files.delete(cle);
        continue;
      }
      const attente = (ch.doc.get('attente') || []).filter((n) => typeof n === 'number');
      files.set(cle, attente);
      for (const [id, t] of tickets) if (cleFile(t) === cle) evaluer(id);
    }
  },
  (e) => {
    console.error('Écoute des files interrompue :', e.message);
    process.exit(1);
  },
);

// Point HTTP pour l'hébergeur et le ping de maintien (cron-job.org).
http
  .createServer((req, res) => {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ ok: true, ticketsSuivis: tickets.size, files: files.size, pushs }));
  })
  .listen(Number(process.env.PORT) || 8080, () => console.log('QLESS push : prêt.'));
