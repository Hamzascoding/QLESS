import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/firestore_read.dart';
import '../models/establishment.dart';
import '../models/ticket.dart';
import '../models/ticket_view.dart';

/// Erreur métier. [code] est traduit à l'affichage par AppText.ticketError.
class TicketException implements Exception {
  TicketException(this.code);
  final String code;
}

class TicketRepository {
  /// La numérotation repart de 1 seulement un nouveau jour ET quand plus personne n'a de
  /// ticket actif dans la file (ni en attente, ni au guichet, tickets de démonstration
  /// compris) : un nouveau numéro ne peut donc jamais reprendre celui d'un ticket encore actif.
  static bool numerotationRepart({
    required List<int> attente,
    required List<String> actifs,
    required int jour,
    required int today,
  }) =>
      attente.isEmpty && actifs.isEmpty && jour != today;

  final _db = FirebaseFirestore.instance;

  /// Crée un ticket dans une seule transaction :
  /// - refuse si la file est fermée ou si le citoyen a déjà un ticket actif dans ce service ;
  /// - réserve le prochain numéro (`dernierNumero`) ;
  /// - ajoute le numéro à la liste d'attente (`attente`) et le citoyen aux actifs (`actifs`).
  /// Deux demandes simultanées ne peuvent donc ni obtenir le même numéro, ni créer deux tickets.
  Future<Ticket> createTicket({
    required Establishment establishment,
    required ServiceStatus service,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw TicketException('not-signed-in');

    final queueRef = _queue(establishment.id, service.id);
    final ticketRef = _db.collection('tickets').doc();
    final prefixe = service.prefixe;
    final today = jourUtc(DateTime.now());

    final result = await _db.runTransaction<(int, int)>((tx) async {
      final snap = await tx.get(queueRef);
      final data = snap.data() ?? {};
      if (data['etat'] == 'fermee') {
        throw TicketException('queue-closed');
      }
      final actifs = _strings(data['actifs']);
      if (actifs.contains(user.uid)) {
        throw TicketException('already-active');
      }
      final attente = _ints(data['attente']);
      final nouveauJour = TicketRepository.numerotationRepart(
          attente: attente, actifs: actifs, jour: lireEntier(data['jour']), today: today);
      final suivant = nouveauJour ? 1 : lireEntier(data['dernierNumero']) + 1;
      final positionInitiale = attente.length + 1;

      // Seuls ces champs changent : les règles de sécurité le vérifient.
      final changes = <String, Object>{
        'dernierNumero': suivant,
        'attente': [...attente, suivant],
        'actifs': [...actifs, user.uid],
        if (nouveauJour) 'jour': today,
        if (nouveauJour) 'ticketEnCours': 0,
      };
      if (snap.exists) {
        tx.update(queueRef, changes);
      } else {
        tx.set(queueRef, {'etat': 'ouverte', 'ticketEnCours': 0, ...changes});
      }
      tx.set(ticketRef, {
        'numero': suivant,
        'prefixe': prefixe,
        'utilisateur': user.uid,
        'etablissementId': establishment.id,
        'etablissementNom': establishment.nom,
        'serviceId': service.id,
        'serviceNom': service.nom,
        'statut': TicketStatus.enAttente,
        'positionInitiale': positionInitiale,
        'heureCreation': FieldValue.serverTimestamp(),
      });
      return (suivant, positionInitiale);
    });

    return Ticket(
      id: ticketRef.id,
      numero: result.$1,
      prefixe: prefixe,
      utilisateur: user.uid,
      etablissementId: establishment.id,
      etablissementNom: establishment.nom,
      serviceId: service.id,
      serviceNom: service.nom,
      statut: TicketStatus.enAttente,
      positionInitiale: result.$2,
    );
  }

  /// Suit un ticket en direct : écoute le ticket ET la file de son service.
  /// Chaque changement (statut, ticketEnCours) produit un nouveau TicketView.
  Stream<TicketView> watchTicket(String ticketId) {
    final controller = StreamController<TicketView>();
    StreamSubscription<dynamic>? subTicket;
    StreamSubscription<dynamic>? subQueue;

    controller.onListen = () async {
      try {
        final ref = _db.collection('tickets').doc(ticketId);
        final first = await ref.get();
        if (!first.exists) {
          controller.addError(TicketException('not-found'));
          return;
        }
        var ticket = Ticket.fromDoc(first);
        final base = _db.collection('establishments').doc(ticket.etablissementId);
        final service = await base.collection('services').doc(ticket.serviceId).get();
        final tempsMoyen = lireEntier(service.data()?['tempsMoyen'], 5);
        var enCours = 0;
        var attente = <int>[];

        void emit() => controller.add(
              TicketView(ticket: ticket, ticketEnCours: enCours, tempsMoyen: tempsMoyen, attente: attente),
            );

        subTicket = ref.snapshots().listen((d) {
          if (d.exists) {
            ticket = Ticket.fromDoc(d);
            emit();
          }
        }, onError: controller.addError);
        subQueue = base.collection('queues').doc(ticket.serviceId).snapshots().listen((d) {
          enCours = lireEntier(d.data()?['ticketEnCours']);
          attente = _ints(d.data()?['attente']);
          emit();
        }, onError: controller.addError);
      } catch (e) {
        controller.addError(e);
      }
    };
    controller.onCancel = () async {
      await subTicket?.cancel();
      await subQueue?.cancel();
    };
    return controller.stream;
  }

  /// Tickets du citoyen connecté, du plus récent au plus ancien, en direct.
  Stream<List<Ticket>> myTickets() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Stream.empty();
    return _db.collection('tickets').where('utilisateur', isEqualTo: uid).snapshots().map((s) {
      final list = s.docs.map(Ticket.fromDoc).toList();
      final now = DateTime.now();
      list.sort((a, b) => (b.heureCreation ?? now).compareTo(a.heureCreation ?? now));
      return list;
    });
  }

  /// Annule un ticket encore en attente, et le retire de la file dans la même transaction.
  Future<void> cancelTicket(String ticketId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final ref = _db.collection('tickets').doc(ticketId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final m = snap.data();
      if (m == null) throw TicketException('not-found');
      if (m['utilisateur'] != uid) throw TicketException('not-owner');
      if (m['statut'] != TicketStatus.enAttente) {
        throw TicketException('cannot-cancel');
      }
      final queueRef = _queue(lireTexte(m['etablissementId']), lireTexte(m['serviceId']));
      tx.update(ref, {'statut': TicketStatus.annule, 'annuleLe': FieldValue.serverTimestamp()});
      // derniereAnnulation : les règles vérifient que le numéro retiré est celui de CE ticket.
      tx.update(queueRef, {
        'attente': FieldValue.arrayRemove([m['numero']]),
        'actifs': FieldValue.arrayRemove([m['utilisateur']]),
        'derniereAnnulation': ticketId,
      });
    });
  }

  /// Jour de la numérotation, en UTC, au format AAAAMMJJ.
  /// Les règles de sécurité calculent la même valeur avec l'heure du serveur.
  static int jourUtc(DateTime t) {
    final u = t.toUtc();
    return u.year * 10000 + u.month * 100 + u.day;
  }

  DocumentReference<Map<String, dynamic>> _queue(String estId, String serviceId) =>
      _db.collection('establishments').doc(estId).collection('queues').doc(serviceId);

  static List<int> _ints(Object? v) =>
      v is List ? v.whereType<num>().map((n) => n.toInt()).toList() : <int>[];

  static List<String> _strings(Object? v) =>
      v is List ? v.whereType<String>().toList() : <String>[];
}
