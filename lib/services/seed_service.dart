import 'package:cloud_firestore/cloud_firestore.dart';

/// Crée des établissements de démonstration dans Firestore.
class SeedService {
  Future<void> seedDemo() async {
    final db = FirebaseFirestore.instance;
    final batch = db.batch();

    // (nom, catégorie, adresse, horaires, [(service, minutes/personne, personnes en file)])
    const data = [
      (
        'Mairie de Tunis', 'Mairie', 'Place de la Kasbah', '8h00 – 16h00',
        [('État civil', 2, 12), ('Légalisation', 3, 4), ('Cartes et permis', 2, 9)],
      ),
      (
        'Poste Bab Saadoun', 'Poste', 'Bab Saadoun', '8h00 – 17h00',
        [('Courrier et colis', 2, 5), ('Mandats', 3, 3)],
      ),
      (
        'Hôpital Charles Nicolle', 'Santé', 'Boulevard du 9 Avril', '7h00 – 19h00',
        [('Consultation', 5, 9), ('Analyses', 4, 6)],
      ),
      (
        'CNSS Lafayette', 'Santé', 'Lafayette', '8h00 – 15h00',
        [('Remboursements', 3, 5), ('Cartes CNSS', 3, 4)],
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
      for (final s in e.$5) {
        final service = est.collection('services').doc();
        batch.set(service, {'nom': s.$1, 'tempsMoyen': s.$2, 'actif': true});
        // La file porte le même identifiant que son service.
        batch.set(est.collection('queues').doc(service.id), {
          'etat': 'ouverte',
          'ticketEnCours': 30,
          'dernierNumero': 30 + s.$3,
        });
      }
    }
    await batch.commit();
  }
}