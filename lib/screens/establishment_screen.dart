import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/widgets/q_button.dart';
import '../core/widgets/q_card.dart';
import '../core/widgets/wait_badge.dart';
import '../models/establishment.dart';
import '../services/establishment_repository.dart';
import '../models/ticket.dart';
import 'confirm_ticket_sheet.dart';
import 'my_ticket_screen.dart';

/// Détail d'un établissement : horaires, services et files en direct.
class EstablishmentScreen extends StatefulWidget {
  const EstablishmentScreen({super.key, required this.establishment});

  final Establishment establishment;

  @override
  State<EstablishmentScreen> createState() => _EstablishmentScreenState();
}

class _EstablishmentScreenState extends State<EstablishmentScreen> {
  late final Stream<List<ServiceStatus>> _stream =
      EstablishmentRepository().serviceStatuses(widget.establishment.id);

  String? _selectedId;

    /// Ouvre la feuille de confirmation. Si le ticket est créé, retour à l'accueil.
    /// Ouvre la feuille de confirmation. Si le ticket est créé, on affiche « Mon ticket ».
  Future<void> _confirm(Establishment e, ServiceStatus s) async {
    final nav = Navigator.of(context);
    final ticket = await showModalBottomSheet<Ticket>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => ConfirmTicketSheet(establishment: e, service: s),
    );
    if (ticket == null || !mounted) return;
    nav.popUntil((r) => r.isFirst);
    nav.push(MaterialPageRoute(builder: (_) => MyTicketScreen(ticketId: ticket.id)));
  }
  @override
  Widget build(BuildContext context) {
    final e = widget.establishment;
    return Scaffold(
      appBar: AppBar(title: Text(e.nom)),
      body: StreamBuilder<List<ServiceStatus>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Impossible de charger les services.', style: TextStyle(color: AppColors.danger)),
            );
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final services = snapshot.data!;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.apartment, size: 44, color: AppColors.primary),
              ),
              const SizedBox(height: 10),
              Text(
                '${e.ouvert ? 'Ouvert' : 'Fermé'} · ${e.horaires} · ${e.adresse}',
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 18),
              const Text('Services disponibles',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 10),
              if (services.isEmpty)
                const Text('Aucun service disponible.', style: TextStyle(color: AppColors.muted)),
              for (final s in services)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: QCard(
                    selected: _selectedId == s.id,
                    onTap: () => setState(() => _selectedId = s.id),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.nom, style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text(
                                '${s.enFile} personne${s.enFile > 1 ? 's' : ''} en file',
                                style: const TextStyle(color: AppColors.muted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        WaitBadge(minutes: s.attente),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              QButton(
                label: 'Prendre un ticket',
                onPressed: (_selectedId == null || !e.ouvert)
                    ? null
                    : () {
                        final selected = services.where((s) => s.id == _selectedId);
                        if (selected.isNotEmpty) _confirm(e, selected.first);
                      },
              ),
              if (!e.ouvert)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Cet établissement est fermé.',
                      textAlign: TextAlign.center, style: TextStyle(color: AppColors.danger)),
                ),
            ],
          );
        },
      ),
    );
  }
}