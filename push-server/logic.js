'use strict';

// Logique pure (sans Firebase), testée par logic.test.js.
// Même règle que TicketView.approche dans l'app citoyen.

const ACTIFS_SUIVIS = ['en_attente', 'appele'];

/** Rang dans la file : 1 = prochain, 0 = inconnu ou plus en attente. */
function position(ticket, attente) {
  if (ticket.statut !== 'en_attente') return 0;
  const i = (attente || []).indexOf(ticket.numero);
  return i < 0 ? 0 : i + 1;
}

/** Type d'alerte à envoyer pour ce ticket, ou null. */
function alerte(ticket, attente) {
  if (ticket.demo === true) return null; // tickets de démonstration : jamais de push
  if (ticket.statut === 'appele') return 'appele';
  const p = position(ticket, attente);
  return p > 0 && p <= 3 ? 'approche' : null;
}

function label(ticket) {
  const n = String(ticket.numero || 0).padStart(3, '0');
  return `${ticket.prefixe || 'T'}-${n}`;
}

// Mêmes textes que lib/core/l10n.dart (yourTurn, turnSoon, goToCounter, activeTicket, notifPeopleBefore).
const TEXTES = {
  fr: {
    appeleTitre: "C'est votre tour !",
    appeleCorps: (t) => `Ticket ${label(t)} : présentez-vous ${t.guichetNom ? `au ${t.guichetNom}` : 'au guichet'}.`,
    approcheTitre: 'Votre tour approche',
    approcheCorps: (t, n) =>
      `Ticket ${label(t)} · ${t.serviceNom || ''}. ` +
      (n <= 0 ? 'Vous êtes le prochain. Rendez-vous au guichet.' : `Plus que ${n} personne${n > 1 ? 's' : ''} avant vous.`),
  },
  ar: {
    appeleTitre: 'حان دورك!',
    appeleCorps: (t) => `التذكرة ${label(t)}: توجّه إلى ${t.guichetNom || 'الشبّاك'}.`,
    approcheTitre: 'اقترب دورك',
    approcheCorps: (t, n) =>
      `التذكرة ${label(t)} · ${t.serviceNom || ''}. ` +
      (n <= 0 ? 'أنت التالي. توجّه إلى الشبّاك.' : n === 1 ? 'بقي أمامك شخص واحد.' : n === 2 ? 'بقي أمامك شخصان.' : `بقي أمامك ${n} أشخاص.`),
  },
  en: {
    appeleTitre: "It's your turn!",
    appeleCorps: (t) => `Ticket ${label(t)}: go to ${t.guichetNom || 'the counter'}.`,
    approcheTitre: 'Your turn is coming up',
    approcheCorps: (t, n) =>
      `Ticket ${label(t)} · ${t.serviceNom || ''}. ` +
      (n <= 0 ? 'You are next. Go to the counter.' : `Only ${n} ${n === 1 ? 'person' : 'people'} ahead of you.`),
  },
};

/** Titre et texte de la notification dans la langue du citoyen. */
function message(type, ticket, attente, langue) {
  const tx = TEXTES[langue] || TEXTES.fr;
  if (type === 'appele') return { title: tx.appeleTitre, body: tx.appeleCorps(ticket) };
  const devant = position(ticket, attente) - 1;
  return { title: tx.approcheTitre, body: tx.approcheCorps(ticket, devant) };
}

/** Même clé que le tag Android de TurnNotifier : la notification locale et le push se remplacent. */
function tag(ticketId, type) {
  return `${ticketId}:${type}`;
}

module.exports = { ACTIFS_SUIVIS, position, alerte, message, label, tag };
