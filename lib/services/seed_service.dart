import 'package:cloud_firestore/cloud_firestore.dart';

/// Crée des établissements de démonstration dans Firestore :
/// services, files vides et guichets (en attendant l'API des établissements).
class SeedService {
  Future<void> seedDemo() async {
    final db = FirebaseFirestore.instance;
    final batch = db.batch();

    // (nom, catégorie, adresse, horaires, [(service, minutes/personne)], guichets)
    // Chaque guichet liste les index des services qu'il traite.
    const data = [
      (
        'Mairie de Tunis', 'Mairie', 'Place de la Kasbah', '8h00 – 16h00',
        [('État civil', 2), ('Légalisation', 3), ('Cartes et permis', 2)],
        [[0], [0, 1], [2]],
      ),
      (
        'Poste Bab Saadoun', 'Poste', 'Bab Saadoun', '8h00 – 17h00',
        [('Courrier et colis', 2), ('Mandats', 3)],
        [[0], [0, 1]],
      ),
      (
        'Hôpital Charles Nicolle', 'Santé', 'Boulevard du 9 Avril', '7h00 – 19h00',
        [('Consultation', 5), ('Analyses', 4)],
        [[0], [0], [1]],
      ),
      (
        'CNSS Lafayette', 'Santé', 'Lafayette', '8h00 – 15h00',
        [('Remboursements', 3), ('Cartes CNSS', 3)],
        [[0, 1], [0, 1]],
      ),
    ];

    for (final e in data) {
      final est = db.collection('establishments').doc();
      batch.set(est, {
        'nom': e.$1,
        'categorie': e.$2,
        'adresse': e.$3,
        'horaires': e.$4,
        'ouvert': true,
      });
      final serviceIds = <String>[];
      for (final s in e.$5) {
        final service = est.collection('services').doc();
        serviceIds.add(service.id);
        batch.set(service, {'nom': s.$1, 'tempsMoyen': s.$2, 'actif': true});
        // La file porte le même identifiant que son service. Elle démarre vide.
        batch.set(est.collection('queues').doc(service.id), {
          'etat': 'ouverte',
          'ticketEnCours': 0,
          'dernierNumero': 0,
          'attente': <int>[],
          'actifs': <String>[],
        });
      }
      for (var g = 0; g < e.$6.length; g++) {
        batch.set(est.collection('guichets').doc(), {
          'nom': 'Guichet ${g + 1}',
          'numero': g + 1,
          'serviceIds': [for (final i in e.$6[g]) serviceIds[i]],
          'etat': 'ferme',
          'agentUid': null,
          'ticketEnCoursId': null,
          'externalId': null,
          'majLe': FieldValue.serverTimestamp(),
        });
      }
    }
    await batch.commit();
  }
}
