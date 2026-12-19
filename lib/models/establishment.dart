import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/firestore_read.dart';

/// Un établissement (mairie, poste, hôpital...).
class Establishment {
  const Establishment({
    required this.id,
    required this.nom,
    required this.categorie,
    required this.adresse,
    required this.horaires,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String nom;
  final String categorie;
  final String adresse;
  final String horaires;

  /// Coordonnées (champ `position`, GeoPoint) : null si l'établissement n'est pas encore placé.
  final double? latitude;
  final double? longitude;

  /// Lien « Itinéraire » : coordonnées si connues, sinon recherche du nom et de l'adresse.
  Uri get itineraireUri {
    final query = (latitude != null && longitude != null)
        ? '$latitude,$longitude'
        : [nom, adresse].where((s) => s.trim().isNotEmpty).join(', ');
    return Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': query});
  }
  // L'ancien champ fixe `ouvert` n'est plus lu : un établissement est ouvert
  // quand au moins un de ses services l'est (voir ServiceStatus.compterOuverts).

  /// Ordre d'affichage des catégories connues ; les autres suivent par ordre alphabétique,
  /// et les établissements sans catégorie viennent en dernier (groupe « Autres », clé '').
  static const ordreCategories = ['Mairie', 'Poste', 'Santé'];

  /// Établissements regroupés par catégorie (champ `categorie`), dans l'ordre d'affichage.
  /// L'ordre des établissements dans chaque groupe est conservé.
  static List<(String, List<Establishment>)> parCategorie(Iterable<Establishment> list) {
    final groupes = <String, List<Establishment>>{};
    for (final e in list) {
      (groupes[e.categorie.trim()] ??= []).add(e);
    }
    int rang(String c) {
      if (c.isEmpty) return ordreCategories.length + 1;
      final i = ordreCategories.indexOf(c);
      return i < 0 ? ordreCategories.length : i;
    }
    final cles = groupes.keys.toList()
      ..sort((a, b) {
        final r = rang(a).compareTo(rang(b));
        return r != 0 ? r : a.compareTo(b);
      });
    return [for (final c in cles) (c, groupes[c]!)];
  }

  factory Establishment.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Establishment(
      id: d.id,
      nom: lireTexte(m['nom']),
      categorie: lireTexte(m['categorie']),
      adresse: lireTexte(m['adresse']),
      horaires: lireTexte(m['horaires']),
      latitude: m['position'] is GeoPoint ? (m['position'] as GeoPoint).latitude : null,
      longitude: m['position'] is GeoPoint ? (m['position'] as GeoPoint).longitude : null,
    );
  }
}

/// Un service avec l'état de sa file d'attente.
class ServiceStatus {
  const ServiceStatus({
    required this.id,
    required this.nom,
    required this.tempsMoyen,
    required this.ticketEnCours,
    required this.dernierNumero,
    this.prefixe = 'T',
    this.enFile = 0,
    this.ouverte = true,
  });

  final String id;
  final String nom;
  final int tempsMoyen; // minutes par personne
  final int ticketEnCours; // dernier numéro appelé
  final int dernierNumero; // dernier numéro distribué

  /// Lettre(s) des tickets de ce service, unique dans l'établissement : « E » → E-001.
  final String prefixe;

  /// Personnes réellement en attente (tickets « en_attente » de la file).
  final int enFile;

  /// La file accepte de nouveaux tickets.
  final bool ouverte;

  /// Dernier ticket appelé, par exemple « C-031 », ou null si aucun.
  String? get enCoursLabel =>
      ticketEnCours <= 0 ? null : '$prefixe-${ticketEnCours.toString().padLeft(3, '0')}';

  /// Résumé pour l'accueil : nombre de services ouverts sur le total.
  static (int ouverts, int total) compterOuverts(List<ServiceStatus> services) =>
      (services.where((s) => s.ouverte).length, services.length);

  /// Attente estimée en minutes pour un nouveau ticket.
  int get attente => estimerAttente(enFile, tempsMoyen);

  /// Règle unique d'estimation : personnes devant soi × temps moyen.
  static int estimerAttente(int devant, int tempsMoyen) => max(0, devant) * tempsMoyen;

  /// Préfixes uniques pour les services d'un établissement ([noms] : id → nom).
  /// Un préfixe déjà défini dans Firestore ([imposes]) est gardé tel quel.
  /// Sinon : première lettre du nom, sans accent ; si elle est déjà prise,
  /// première lettre + lettre suivante du nom (« Passeport », « Permis » → P, PE).
  /// L'ordre des identifiants rend le résultat stable d'un appareil à l'autre.
  static Map<String, String> prefixes(Map<String, String> noms, [Map<String, String> imposes = const {}]) {
    final result = <String, String>{};
    final pris = <String>{...imposes.values};
    final ids = noms.keys.toList()..sort();
    for (final id in ids) {
      final impose = imposes[id];
      if (impose != null && impose.isNotEmpty) {
        result[id] = impose;
        continue;
      }
      final lettres = _lettres(noms[id] ?? '');
      final premiere = lettres.isEmpty ? 'T' : lettres[0];
      var choix = premiere;
      if (pris.contains(choix)) {
        choix = '';
        for (final c in lettres.skip(1)) {
          if (!pris.contains('$premiere$c')) {
            choix = '$premiere$c';
            break;
          }
        }
        for (var n = 2; choix.isEmpty; n++) {
          if (!pris.contains('$premiere$n')) choix = '$premiere$n';
        }
      }
      pris.add(choix);
      result[id] = choix;
    }
    return result;
  }

  /// Lettres A-Z du nom, en majuscules et sans accent.
  static List<String> _lettres(String nom) {
    const from = 'ÀÂÄÉÈÊËÎÏÔÖÙÛÜÇ';
    const to = 'AAAEEEEIIOOUUUC';
    final out = <String>[];
    for (final ch in nom.trim().toUpperCase().split('')) {
      final i = from.indexOf(ch);
      final c = i >= 0 ? to[i] : ch;
      if (RegExp(r'^[A-Z]$').hasMatch(c)) out.add(c);
    }
    return out;
  }
}
