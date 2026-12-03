import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Un établissement (mairie, poste, hôpital...).
class Establishment {
  const Establishment({
    required this.id,
    required this.nom,
    required this.categorie,
    required this.adresse,
    required this.horaires,
    required this.ouvert,
  });

  final String id;
  final String nom;
  final String categorie;
  final String adresse;
  final String horaires;
  final bool ouvert;

  factory Establishment.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? {};
    return Establishment(
      id: d.id,
      nom: (m['nom'] ?? '') as String,
      categorie: (m['categorie'] ?? '') as String,
      adresse: (m['adresse'] ?? '') as String,
      horaires: (m['horaires'] ?? '') as String,
      ouvert: (m['ouvert'] ?? true) as bool,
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
  });

  final String id;
  final String nom;
  final int tempsMoyen; // minutes par personne
  final int ticketEnCours; // numéro en cours de traitement
  final int dernierNumero; // dernier numéro distribué

  /// Personnes en attente.
  int get enFile => max(0, dernierNumero - ticketEnCours);

  /// Attente estimée en minutes.
  int get attente => enFile * tempsMoyen;
}