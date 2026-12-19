import 'package:flutter/material.dart';

/// Palette QLESS, reprise du prototype haute fidélité.
class AppColors {
  static const primary = Color(0xFF0F766E); // vert-bleu : actions et navigation
  static const primaryDark = Color(0xFF0B3D3E); // fond sombre
  static const primaryLight = Color(0xFFE6F0F0); // cartes claires
  static const accent = Color(0xFFF59E0B); // orange : ticket actif, notification
  static const accentDark = Color(0xFFB45309); // orange foncé : texte et fonds sous texte blanc (contraste ≥ 4,5:1)
  static const success = Color(0xFF16A34A); // vert : attente courte
  static const successDark = Color(0xFF15803D); // vert foncé : texte sur fond clair (contraste ≥ 4,5:1)
  static const danger = Color(0xFFDC2626); // rouge : attente longue, erreurs
  static const ink = Color(0xFF0F2E2E); // texte principal
  static const muted = Color(0xFF64748B); // texte secondaire
  static const border = Color(0xFFD5E0E0); // bordures
}