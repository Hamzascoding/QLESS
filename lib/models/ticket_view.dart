import 'establishment.dart';
import 'ticket.dart';

/// Un ticket accompagné de l'état de sa file : tout ce qu'affiche « Mon ticket ».
class TicketView {
  const TicketView({
    required this.ticket,
    required this.ticketEnCours,
    required this.tempsMoyen,
    this.attente = const [],
  });

  final Ticket ticket;
  final int ticketEnCours; // dernier numéro appelé dans la file
  final int tempsMoyen; // minutes par personne

  /// Numéros encore en attente dans la file, du plus ancien au plus récent.
  final List<int> attente;

  /// Rang dans la file (1 = le prochain à être appelé, 0 = inconnu ou plus en attente).
  int get position {
    if (ticket.statut != TicketStatus.enAttente) return 0;
    final i = attente.indexOf(ticket.numero);
    return i < 0 ? 0 : i + 1;
  }

  /// Le guichet a appelé ce ticket.
  bool get appele => ticket.statut == TicketStatus.appele;

  /// Attente estimée en minutes (personnes devant soi × temps moyen).
  int get attenteMinutes => ServiceStatus.estimerAttente(position - 1, tempsMoyen);

  /// Le tour approche (3 personnes ou moins).
  bool get approche => ticket.statut == TicketStatus.enAttente && position > 0 && position <= 3;

  /// Avancement de la file entre la prise du ticket et l'appel, de 0 à 1.
  double get progression {
    final init = ticket.positionInitiale;
    if (init <= 0 || position <= 0) return 0;
    return ((init - position) / init).clamp(0.0, 1.0);
  }

  /// Dernier numéro appelé, par exemple « E-039 ».
  String get enCoursLabel =>
      ticketEnCours <= 0 ? '—' : '${ticket.prefixe}-${ticketEnCours.toString().padLeft(3, '0')}';
}
