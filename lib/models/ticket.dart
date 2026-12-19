import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/firestore_read.dart';

/// Statuts possibles d'un ticket. Le système du guichet les fera évoluer.
class TicketStatus {
  static const enAttente = 'en_attente';
  static const appele = 'appele';
  static const enService = 'en_service';
  static const termine = 'termine';
  static const annule = 'annule';
  static const absent = 'absent';

  /// Statuts d'un ticket encore actif.
  static const actifs = [enAttente, appele, enService];
}

class Ticket {
  const Ticket({
    required this.id,
    required this.numero,
    required this.prefixe,
    required this.utilisateur,
    required this.etablissementId,
    required this.etablissementNom,
    required this.serviceId,
    required this.serviceNom,
    required this.statut,
    this.positionInitiale = 0,
    this.heureCreation,
    this.guichetId,
    this.guichetNom,
    this.demo = false,
  });

  final String id;
  final int numero;
  final String prefixe;
  final String utilisateur;
  final String etablissementId;
  final String etablissementNom;
  final String serviceId;
  final String serviceNom;
  final String statut;
  final int positionInitiale; // position au moment de la prise du ticket
  final DateTime? heureCreation;
  final String? guichetId; // guichet qui a appelé le ticket
  final String? guichetNom; // par exemple « Guichet 3 »
  final bool demo; // ticket de démonstration (`demo: true`, posé depuis la console)

  /// Numéro affiché au citoyen, par exemple « E-043 ».
  String get label => '$prefixe-${numero.toString().padLeft(3, '0')}';

  bool get actif => TicketStatus.actifs.contains(statut);

  /// Ticket actif (en attente, appelé ou en service) du citoyen pour ce service, ou null.
  static Ticket? actifPour(Iterable<Ticket> tickets, String etablissementId, String serviceId) {
    for (final t in tickets) {
      if (t.actif && t.etablissementId == etablissementId && t.serviceId == serviceId) return t;
    }
    return null;
  }

  factory Ticket.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Ticket(
      id: d.id,
      numero: lireEntier(m['numero']),
      prefixe: lireTexte(m['prefixe'], 'T'),
      utilisateur: lireTexte(m['utilisateur']),
      etablissementId: lireTexte(m['etablissementId']),
      etablissementNom: lireTexte(m['etablissementNom']),
      serviceId: lireTexte(m['serviceId']),
      serviceNom: lireTexte(m['serviceNom']),
      // Statut absent ou illisible : traité comme terminé (jamais compté comme ticket actif).
      statut: lireTexte(m['statut'], TicketStatus.termine),
      positionInitiale: lireEntier(m['positionInitiale']),
      heureCreation: lireDate(m['heureCreation']),
      guichetId: lireTexteOuNull(m['guichetId']),
      guichetNom: lireTexteOuNull(m['guichetNom']),
      demo: m['demo'] == true,
    );
  }
}
