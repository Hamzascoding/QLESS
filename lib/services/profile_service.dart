import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/l10n.dart';

/// Profil et réglages du citoyen connecté, stockés dans users/{uid} :
/// profil (nom), langue ('fr' | 'ar' | 'en'), notifications (bool).
/// Les avis sont stockés dans la collection feedback.
class ProfileService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>>? get _me {
    final uid = _auth.currentUser?.uid;
    return uid == null ? null : _db.collection('users').doc(uid);
  }

  /// Applique les réglages enregistrés (après la connexion).
  Future<void> loadSettings() async {
    try {
      final data = (await _me?.get())?.data();
      if (data == null) return;
      final langue = data['langue'];
      if (langue is String && AppSettings.languageNames.containsKey(langue)) AppSettings.locale.value = Locale(langue);
      AppSettings.notifications.value = data['notifications'] != false;
    } catch (e) {
      debugPrint('Réglages non chargés : $e');
    }
  }

  Future<void> setLanguage(String code) async {
    AppSettings.locale.value = Locale(code);
    await _me?.update({'langue': code});
  }

  Future<void> setNotifications(bool on) async {
    AppSettings.notifications.value = on;
    await _me?.update({'notifications': on});
  }

  Future<void> updateName(String name) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await user.updateDisplayName(name.trim());
    await user.reload();
    await _me?.update({'profil': name.trim()});
  }

  Future<void> sendPasswordReset() async {
    final email = _auth.currentUser?.email;
    if (email == null) return;
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> sendFeedback(String message) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _db.collection('feedback').add({
      'utilisateur': user.uid,
      'message': message.trim(),
      'langue': AppSettings.locale.value.languageCode,
      'creeLe': FieldValue.serverTimestamp(),
    });
  }
}
