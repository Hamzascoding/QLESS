import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/establishment.dart';

/// Lecture des établissements, des services et de l'état des files.
class EstablishmentRepository {
  final _db = FirebaseFirestore.instance;

  /// Liste des établissements, mise à jour en direct.
  Stream<List<Establishment>> establishments() {
    return _db
        .collection('establishments')
        .orderBy('nom')
        .snapshots()
        .map((s) => s.docs.map(Establishment.fromDoc).toList());
  }

  /// Services d'un établissement avec l'état de leur file, en temps réel.
  /// Les services sont lus une fois, puis l'état des files est écouté en direct.
  Stream<List<ServiceStatus>> serviceStatuses(String establishmentId) async* {
    final base = _db.collection('establishments').doc(establishmentId);
    final all = (await base.collection('services').get()).docs;
    // Préfixes calculés sur TOUS les services (actifs ou non) : ils ne changent pas
    // quand un service est désactivé.
    final prefixes = ServiceStatus.prefixes(
      {for (final d in all) d.id: (d.data()['nom'] ?? '') as String},
      {
        for (final d in all)
          if (d.data()['prefixe'] is String) d.id: d.data()['prefixe'] as String,
      },
    );
    final services = all.where((d) => d.data()['actif'] != false).toList();

    await for (final queues in base.collection('queues').snapshots()) {
      final byId = {for (final q in queues.docs) q.id: q.data()};
      yield services.map((s) {
        final data = s.data();
        final q = byId[s.id] ?? {};
        return ServiceStatus(
          id: s.id,
          nom: (data['nom'] ?? '') as String,
          tempsMoyen: (data['tempsMoyen'] as num?)?.toInt() ?? 5,
          ticketEnCours: (q['ticketEnCours'] as num?)?.toInt() ?? 0,
          dernierNumero: (q['dernierNumero'] as num?)?.toInt() ?? 0,
          prefixe: prefixes[s.id] ?? 'T',
          enFile: (q['attente'] as List?)?.length ?? 0,
          ouverte: q['etat'] != 'fermee',
        );
      }).toList();
    }
  }
}
