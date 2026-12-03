import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/widgets/q_button.dart';
import '../core/widgets/status_pill.dart';
import '../models/ticket.dart';
import '../models/ticket_view.dart';
import '../services/ticket_repository.dart';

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
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Annuler le ticket ?'),
        content: Text('Le ticket ${t.label} sera annulé et vous perdrez votre place.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Non')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Oui, annuler', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _cancelling = true);
    try {
      await _repo.cancelTicket(t.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pas de connexion. Réessayez.')),
        );
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mon ticket')),
      body: StreamBuilder<TicketView>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Impossible de charger le ticket.', style: TextStyle(color: AppColors.danger)),
            );
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final v = snapshot.data!;
          final t = v.ticket;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (t.actif && (v.appele || v.approche)) _Alert(view: v),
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
                    StatusPill(statut: v.appele && t.actif ? TicketStatus.appele : t.statut),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _Stat(label: 'Position', value: t.actif && !v.appele ? '${v.position}' : '—')),
                  const SizedBox(width: 10),
                  Expanded(child: _Stat(label: 'Attente', value: t.actif && !v.appele ? '~${v.attente} min' : '—')),
                  const SizedBox(width: 10),
                  Expanded(child: _Stat(label: 'En cours', value: v.enCoursLabel)),
                ],
              ),
              const SizedBox(height: 18),
              const Text('Progression de la file', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: t.actif ? (v.appele ? 1 : v.progression) : (t.statut == TicketStatus.termine ? 1 : 0),
                  minHeight: 10,
                  backgroundColor: AppColors.primaryLight,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              const Text('Mise à jour en temps réel', style: TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 24),
              if (t.statut == TicketStatus.enAttente)
                QButton(
                  label: 'Annuler mon ticket',
                  style: QButtonStyle.danger,
                  loading: _cancelling,
                  onPressed: () => _cancel(t),
                )
              else if (!t.actif)
                Text(
                  t.statut == TicketStatus.annule ? 'Ce ticket a été annulé.' : 'Ce ticket est terminé.',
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
    final title = view.appele ? 'C\'est votre tour !' : 'Votre tour approche';
    final text = view.appele
        ? 'Ticket ${view.ticket.label} : présentez-vous au guichet.'
        : 'Plus que ${view.position - 1} personne${view.position - 1 > 1 ? 's' : ''} avant vous. Rendez-vous bientôt au guichet.';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(14)),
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