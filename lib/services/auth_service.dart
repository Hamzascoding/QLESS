import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
      'jeton': null, // token de notification, enregistré à l'étape des notifications
      'creeLe': FieldValue.serverTimestamp(),
    });
  }

  Future<void> signOut() => _auth.signOut();

  /// Traduit les codes d'erreur Firebase en messages clairs.
  static String message(String code) {
    switch (code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Mot de passe incorrect. Réessayez ou créez un compte.';
      case 'invalid-email':
        return 'Adresse e-mail invalide.';
      case 'email-already-in-use':
        return 'Un compte existe déjà avec cet e-mail.';
      case 'weak-password':
        return 'Mot de passe trop court (6 caractères minimum).';
      case 'network-request-failed':
        return 'Pas de connexion internet. Réessayez.';
      case 'too-many-requests':
        return 'Trop de tentatives. Patientez un instant.';
      default:
        return 'Une erreur est survenue ($code).';
    }
  }
}