import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/establishment.dart';
import '../models/ticket.dart';
import '../models/ticket_view.dart';

/// Erreur métier avec un message prêt à afficher.
class TicketException implements Exception {
  TicketException(this.message);
  final String message;
}

class TicketRepository {
  final _db = FirebaseFirestore.instance;

  /// Crée un ticket : réserve le prochain numéro de la file puis enregistre le ticket,
  /// le tout dans une transaction pour éviter deux numéros identiques.
  Future<Ticket> createTicket({
    required Establishment establishment,
    required ServiceStatus service,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw TicketException('Vous devez être connecté.');

    // Un seul ticket actif par service et par citoyen.
    final mine = await _db.collection('tickets').where('utilisateur', isEqualTo: user.uid).get();
    final dejaActif = mine.docs.any((d) {
      final m = d.data();
      return m['serviceId'] == service.id && TicketStatus.actifs.contains(m['statut']);
    });
    if (dejaActif) {
      throw TicketException('Vous avez déjà un ticket actif pour ce service.');
    }

    final queueRef = _db
        .collection('establishments')
        .doc(establishment.id)
        .collection('queues')
        .doc(service.id);
    final ticketRef = _db.collection('tickets').doc();
    final prefixe = _prefix(service.nom);

    final result = await _db.runTransaction<(int, int)>((tx) async {
      final snap = await tx.get(queueRef);
      final data = snap.data() ?? {};
      if (data['etat'] == 'fermee') {
        throw TicketException('Cette file est fermée pour le moment.');
      }
      final enCours = (data['ticketEnCours'] as num?)?.toInt() ?? 0;
      final suivant = ((data['dernierNumero'] as num?)?.toInt() ?? 0) + 1;
      final positionInitiale = suivant - enCours;

      if (snap.exists) {
        tx.update(queueRef, {'dernierNumero': suivant});
      } else {
        tx.set(queueRef, {'etat': 'ouverte', 'ticketEnCours': 0, 'dernierNumero': suivant});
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
          controller.addError(TicketException('Ticket introuvable.'));
          return;
        }
        var ticket = Ticket.fromDoc(first);
        final base = _db.collection('establishments').doc(ticket.etablissementId);
        final service = await base.collection('services').doc(ticket.serviceId).get();
        final tempsMoyen = (service.data()?['tempsMoyen'] as num?)?.toInt() ?? 5;
        var enCours = 0;

        void emit() => controller.add(
              TicketView(ticket: ticket, ticketEnCours: enCours, tempsMoyen: tempsMoyen),
            );

        subTicket = ref.snapshots().listen((d) {
          if (d.exists) {
            ticket = Ticket.fromDoc(d);
            emit();
          }
        }, onError: controller.addError);
        subQueue = base.collection('queues').doc(ticket.serviceId).snapshots().listen((d) {
          enCours = (d.data()?['ticketEnCours'] as num?)?.toInt() ?? 0;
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

  /// Annule un ticket encore en attente.
  Future<void> cancelTicket(String ticketId) {
    return _db.collection('tickets').doc(ticketId).update({'statut': TicketStatus.annule});
  }

  /// Première lettre du service, sans accent : « État civil » → E.
  static String _prefix(String name) {
    const from = 'ÀÂÄÉÈÊËÎÏÔÖÙÛÜÇ';
    const to = 'AAAEEEEIIOOUUUC';
    for (final ch in name.trim().toUpperCase().split('')) {
      final i = from.indexOf(ch);
      final c = i >= 0 ? to[i] : ch;
      if (RegExp(r'[A-Z]').hasMatch(c)) return c;
    }
    return 'T';
  }
}