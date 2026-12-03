import 'package:cloud_firestore/cloud_firestore.dart';

/// Statuts possibles d'un ticket. Le système du guichet les fera évoluer.
class TicketStatus {
  static const enAttente = 'en_attente';
  static const appele = 'appele';
  static const termine = 'termine';
  static const annule = 'annule';

  /// Statuts d'un ticket encore actif.
  static const actifs = [enAttente, appele];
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

  /// Numéro affiché au citoyen, par exemple « E-043 ».
  String get label => '$prefixe-${numero.toString().padLeft(3, '0')}';

  bool get actif => TicketStatus.actifs.contains(statut);

  factory Ticket.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Ticket(
      id: d.id,
      numero: (m['numero'] as num?)?.toInt() ?? 0,
      prefixe: (m['prefixe'] ?? 'T') as String,
      utilisateur: (m['utilisateur'] ?? '') as String,
      etablissementId: (m['etablissementId'] ?? '') as String,
      etablissementNom: (m['etablissementNom'] ?? '') as String,
      serviceId: (m['serviceId'] ?? '') as String,
      serviceNom: (m['serviceNom'] ?? '') as String,
      statut: (m['statut'] ?? TicketStatus.enAttente) as String,
      positionInitiale: (m['positionInitiale'] as num?)?.toInt() ?? 0,
      heureCreation: (m['heureCreation'] as Timestamp?)?.toDate(),
    );
  }
}