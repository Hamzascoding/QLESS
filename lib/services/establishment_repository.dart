import 'dart:async';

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
  /// Les services sont lus une fois, puis l'état des files et des guichets est écouté en direct.
  /// Une file est ouverte si le guichet ne l'a pas fermée ET qu'au moins un guichet
  /// ouvert (libre ou occupé) traite ce service.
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

    // Les deux flux (files, guichets) sont combinés : chaque changement de l'un
    // recalcule la liste avec la dernière valeur de l'autre.
    Map<String, Map<String, dynamic>>? queues;
    Set<String>? servisParGuichetOuvert; // null : guichets illisibles → on suit seulement la file
    var guichetsRecus = false;
    final controller = StreamController<List<ServiceStatus>>();

    void emit() {
      if (queues == null || !guichetsRecus || controller.isClosed) return;
      controller.add(services.map((s) {
        final data = s.data();
        final q = queues![s.id] ?? {};
        return ServiceStatus(
          id: s.id,
          nom: (data['nom'] ?? '') as String,
          tempsMoyen: (data['tempsMoyen'] as num?)?.toInt() ?? 5,
          ticketEnCours: (q['ticketEnCours'] as num?)?.toInt() ?? 0,
          dernierNumero: (q['dernierNumero'] as num?)?.toInt() ?? 0,
          prefixe: prefixes[s.id] ?? 'T',
          enFile: (q['attente'] as List?)?.length ?? 0,
          ouverte: q['etat'] != 'fermee' &&
              (servisParGuichetOuvert?.contains(s.id) ?? true),
        );
      }).toList());
    }

    final subs = <StreamSubscription>[
      base.collection('queues').snapshots().listen((snap) {
        queues = {for (final q in snap.docs) q.id: q.data()};
        emit();
      }, onError: controller.addError),
      base.collection('guichets').snapshots().listen((snap) {
        servisParGuichetOuvert = servicesOuverts(snap.docs.map((d) => d.data()));
        guichetsRecus = true;
        emit();
      }, onError: (Object e) {
        // Règles pas encore déployées : la file seule décide (comportement d'avant).
        servisParGuichetOuvert = null;
        guichetsRecus = true;
        emit();
      }),
    ];
    controller.onCancel = () async {
      for (final sub in subs) {
        await sub.cancel();
      }
    };
    yield* controller.stream;
  }

  /// Services traités par au moins un guichet ouvert (état « libre » ou « occupe »).
  static Set<String> servicesOuverts(Iterable<Map<String, dynamic>> guichets) => {
        for (final g in guichets)
          if ((g['etat'] ?? 'ferme') != 'ferme')
            ...((g['serviceIds'] as List?) ?? const []).whereType<String>(),
      };
}
