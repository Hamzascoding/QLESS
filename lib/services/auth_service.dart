import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/l10n.dart';
import 'push_service.dart';

/// Regroupe tout ce qui touche au compte du citoyen (Firebase Auth + profil Firestore).
class AuthService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  /// Émet l'utilisateur connecté, ou null s'il est déconnecté.
  Stream<User?> get userChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<void> signIn(String email, String password) {
    return _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
  }

  /// Crée le compte, puis son profil dans la collection `users`.
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(name.trim());
    await _db.collection('users').doc(cred.user!.uid).set({
      'profil': name.trim(),
      'email': email.trim(),
      'role': 'citoyen',
      'langue': AppSettings.locale.value.languageCode,
      'notifications': true,
      'creeLe': FieldValue.serverTimestamp(),
    });
    // L'accueil s'ouvre avant la création du profil : le jeton push n'a pas pu y être enregistré.
    unawaited(PushService.instance.start());
  }

  Future<void> signOut() async {
    await PushService.instance.stop(); // avant la déconnexion : les règles exigent d'être connecté
    await _auth.signOut();
  }
}