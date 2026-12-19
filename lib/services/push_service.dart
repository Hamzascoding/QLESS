import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Notifications push (FCM) envoyées par le serveur push-server/ quand l'application est fermée.
/// Ce service enregistre seulement le jeton FCM de l'appareil dans users/{uid}.fcmTokens.
/// Application ouverte : Android n'affiche pas le push, TurnNotifier montre l'alerte locale
/// (même tag Android, donc jamais deux fois la même notification).
class PushService {
  PushService._();
  static final instance = PushService._();

  final _db = FirebaseFirestore.instance;
  StreamSubscription<String>? _refreshSub;
  String? _token;

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  DocumentReference<Map<String, dynamic>>? get _me {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return uid == null ? null : _db.collection('users').doc(uid);
  }

  /// Après la connexion : enregistre le jeton de cet appareil.
  Future<void> start() async {
    if (!_supported) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      await _save(await messaging.getToken());
      _refreshSub ??= messaging.onTokenRefresh.listen(_save);
    } catch (e) {
      debugPrint('Push indisponible : $e');
    }
  }

  Future<void> _save(String? token) async {
    if (token == null) return;
    final me = _me;
    if (me == null) return;
    final ancien = _token;
    _token = token;
    await me.update({
      'fcmTokens': FieldValue.arrayUnion([token]),
    });
    if (ancien != null && ancien != token) {
      await me.update({'fcmTokens': FieldValue.arrayRemove([ancien])});
    }
  }

  /// Avant la déconnexion : cet appareil ne reçoit plus les push de ce compte.
  Future<void> stop() async {
    await _refreshSub?.cancel();
    _refreshSub = null;
    final token = _token;
    _token = null;
    if (token == null) return;
    try {
      await _me?.update({'fcmTokens': FieldValue.arrayRemove([token])});
    } catch (e) {
      debugPrint('Jeton push non retiré : $e');
    }
  }
}
