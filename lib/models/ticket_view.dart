import 'dart:math';

import 'ticket.dart';

/// Un ticket accompagné de l'état de sa file : tout ce qu'affiche « Mon ticket ».
class TicketView {
  const TicketView({
    required this.ticket,
    required this.ticketEnCours,
    required this.tempsMoyen,
  });

  final Ticket ticket;
  final int ticketEnCours; // numéro en cours de traitement au guichet
  final int tempsMoyen; // minutes par personne

  /// Rang dans la file (1 = le prochain à être appelé).
  int get position => max(0, ticket.numero - ticketEnCours);

  /// Le guichet a appelé ce ticket.
  bool get appele => ticket.statut == TicketStatus.appele || (ticket.actif && position == 0);

  /// Attente estimée en minutes.
  int get attente => position <= 1 ? 0 : (position - 1) * tempsMoyen;

  /// Le tour approche (3 personnes ou moins).
  bool get approche => ticket.statut == TicketStatus.enAttente && position > 0 && position <= 3;

  /// Avancement de la file entre la prise du ticket et l'appel, de 0 à 1.
  double get progression {
    final init = ticket.positionInitiale;
    if (init <= 0) return 0;
    return ((init - position) / init).clamp(0.0, 1.0);
  }

  /// Numéro actuellement servi, par exemple « E-039 ».
  String get enCoursLabel => '${ticket.prefixe}-${ticketEnCours.toString().padLeft(3, '0')}';
}