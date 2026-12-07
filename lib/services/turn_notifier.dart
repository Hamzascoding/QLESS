import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/l10n.dart';
import '../models/ticket.dart';
import '../models/ticket_view.dart';
import 'ticket_repository.dart';

/// Notifications locales du citoyen (sans serveur) :
/// - « Votre tour approche » quand 3 personnes ou moins sont devant lui ;
/// - « C'est votre tour » quand un guichet appelle son ticket.
/// Elles partent tant que l'application tourne (ouverte ou récemment en arrière-plan).
/// Application fermée : aucune notification (il faudrait un serveur, voir Cloud Functions).
class TurnNotifier {
  TurnNotifier._();
  static final instance = TurnNotifier._();

  final _plugin = FlutterLocalNotificationsPlugin();
  final _db = FirebaseFirestore.instance;
  bool _ready = false;

  StreamSubscription<List<Ticket>>? _ticketsSub;
  final _queueSubs = <String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>{};
  final _tickets = <String, Ticket>{};
  final _sent = <String>{}; // « ticketId:type » déjà notifiés

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'qless_tour',
      'Mon tour',
      channelDescription: 'Alerte quand votre tour approche ou arrive',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
    macOS: DarwinNotificationDetails(),
  );

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  /// À appeler une fois au démarrage. Demande l'autorisation d'afficher des notifications.
  Future<void> init() async {
    if (!_supported || _ready) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
          macOS: DarwinInitializationSettings(),
        ),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _ready = true;
    } catch (e) {
      debugPrint('Notifications indisponibles : $e');
    }
  }

  /// Commence à suivre les tickets actifs du citoyen connecté.
  void start() {
    stop();
    _ticketsSub = TicketRepository().myTickets().listen(_onTickets, onError: (_) {});
  }

  /// Arrête le suivi (déconnexion).
  void stop() {
    _ticketsSub?.cancel();
    _ticketsSub = null;
    for (final s in _queueSubs.values) {
      s.cancel();
    }
    _queueSubs.clear();
    _tickets.clear();
  }

  void _onTickets(List<Ticket> list) {
    final actifs = {for (final t in list.where((t) => t.actif)) t.id: t};
    _tickets
      ..clear()
      ..addAll(actifs);

    // Arrête d'écouter les files des tickets terminés ou annulés.
    for (final id in _queueSubs.keys.toList()) {
      if (!actifs.containsKey(id) || actifs[id]!.statut != TicketStatus.enAttente) {
        _queueSubs.remove(id)?.cancel();
      }
    }

    for (final t in actifs.values) {
      if (t.statut == TicketStatus.appele) {
        final tx = AppText.current;
        _notify(t, 'appele', tx.yourTurn, tx.goToCounter(t.label, t.guichetNom));
      } else if (!_queueSubs.containsKey(t.id)) {
        _queueSubs[t.id] = _db
            .collection('establishments')
            .doc(t.etablissementId)
            .collection('queues')
            .doc(t.serviceId)
            .snapshots()
            .listen((q) => _onQueue(t.id, q.data()), onError: (_) {});
      }
    }
  }

  void _onQueue(String ticketId, Map<String, dynamic>? q) {
    final t = _tickets[ticketId];
    if (t == null) return;
    final attente = (q?['attente'] as List?)?.whereType<num>().map((n) => n.toInt()).toList() ?? <int>[];
    final view = TicketView(ticket: t, ticketEnCours: 0, tempsMoyen: 0, attente: attente);
    if (view.approche) {
      final tx = AppText.current;
      _notify(t, 'approche', tx.turnSoon,
          '${tx.activeTicket(t.label, t.serviceNom)}. ${tx.notifPeopleBefore(view.position - 1)}');
    }
  }

  Future<void> _notify(Ticket t, String type, String title, String body) async {
    final key = '${t.id}:$type';
    // Désactivées dans le Profil : rien n'est affiché.
    if (!_ready || !AppSettings.notifications.value || _sent.contains(key)) return;
    _sent.add(key);
    try {
      await _plugin.show(
        id: key.hashCode & 0x7fffffff,
        title: title,
        body: body,
        notificationDetails: _details,
      );
    } catch (e) {
      debugPrint('Notification non affichée : $e');
    }
  }
}
