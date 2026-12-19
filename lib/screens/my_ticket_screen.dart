import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/l10n.dart';
import '../core/widgets/q_button.dart';
import '../core/widgets/status_pill.dart';
import '../models/ticket.dart';
import '../models/ticket_view.dart';
import '../services/ticket_repository.dart';

/// Demande confirmation, puis annule le ticket (même logique partout).
/// Renvoie true si le ticket a été annulé. Les erreurs sont affichées dans un SnackBar.
Future<bool> confirmerAnnulation(BuildContext context, Ticket t) async {
  final tx = AppText.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(tx.cancelTitle),
      content: Text(tx.cancelBody(t.label)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(tx.no)),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(tx.yesCancel, style: const TextStyle(color: AppColors.danger)),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    await TicketRepository().cancelTicket(t.id);
    return true;
  } on TicketException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(tx.ticketError(e.code))));
  } catch (_) {
    messenger.showSnackBar(SnackBar(content: Text(tx.noConnection)));
  }
  return false;
}

/// Suivi en direct d'un ticket : numéro, position, attente, progression.
class MyTicketScreen extends StatefulWidget {
  const MyTicketScreen({super.key, required this.ticketId});

  final String ticketId;

  @override
  State<MyTicketScreen> createState() => _MyTicketScreenState();
}

class _MyTicketScreenState extends State<MyTicketScreen> {
  final _repo = TicketRepository();
  late final Stream<TicketView> _stream = _repo.watchTicket(widget.ticketId);
  bool _cancelling = false;

  Future<void> _cancel(Ticket t) async {
    setState(() => _cancelling = true);
    try {
      await confirmerAnnulation(context, t);
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tx = AppText.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(tx.myTicket)),
      body: StreamBuilder<TicketView>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(tx.errLoadTicket, style: const TextStyle(color: AppColors.danger)),
            );
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final v = snapshot.data!;
          final t = v.ticket;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (t.actif && (v.appele || v.approche)) _Alert(view: v),
              if (t.statut == TicketStatus.enService)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(tx.inService(t.guichetNom),
                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                ),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Text('${t.etablissementNom} · ${t.serviceNom}',
                        style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text(t.label,
                        style: const TextStyle(color: Colors.white, fontSize: 54, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    StatusPill(statut: t.statut),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _Stat(label: tx.position, value: v.position > 0 ? '${v.position}' : '—')),
                  const SizedBox(width: 10),
                  Expanded(child: _Stat(label: tx.wait, value: v.position > 0 ? tx.minutes(v.attenteMinutes) : '—')),
                  const SizedBox(width: 10),
                  Expanded(child: _Stat(label: tx.nowServing, value: v.enCoursLabel)),
                ],
              ),
              const SizedBox(height: 18),
              Text(tx.queueProgress, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: t.actif
                      ? (t.statut == TicketStatus.enAttente ? v.progression : 1)
                      : (t.statut == TicketStatus.termine ? 1 : 0),
                  minHeight: 10,
                  backgroundColor: AppColors.primaryLight,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(tx.realtime, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 24),
              if (t.statut == TicketStatus.enAttente)
                QButton(
                  label: tx.cancelMyTicket,
                  style: QButtonStyle.danger,
                  loading: _cancelling,
                  onPressed: () => _cancel(t),
                )
              else if (!t.actif)
                Text(
                  switch (t.statut) {
                    TicketStatus.annule => tx.ticketCancelled,
                    TicketStatus.absent => tx.ticketAbsent,
                    _ => tx.ticketDone,
                  },
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Alert extends StatelessWidget {
  const _Alert({required this.view});

  final TicketView view;

  @override
  Widget build(BuildContext context) {
    final tx = AppText.of(context);
    final title = view.appele ? tx.yourTurn : tx.turnSoon;
    final text = view.appele
        ? tx.goToCounter(view.ticket.label, view.ticket.guichetNom)
        : tx.peopleBefore(view.position - 1);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.accentDark, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 2),
          Text(text, style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      ),
    );
  }
}
