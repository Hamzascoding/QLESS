import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/l10n.dart';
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

/// « 2/3 services ouverts », ou « Aucun service ouvert ».
String _servicesSummary(AppText t, int open, int total) =>
    open == 0 ? t.noServiceOpen : t.servicesOpen(open, total);

class _EstablishmentScreenState extends State<EstablishmentScreen> {
  late final Stream<List<ServiceStatus>> _stream =
      EstablishmentRepository().serviceStatuses(widget.establishment.id);

  String? _selectedId;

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
    final t = AppText.of(context);
    final e = widget.establishment;
    return Scaffold(
      appBar: AppBar(title: Text(e.nom)),
      body: StreamBuilder<List<ServiceStatus>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(t.errLoadServices, style: const TextStyle(color: AppColors.danger)),
            );
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final services = snapshot.data!;
          // Une file est fermée si l'établissement l'est, ou si le guichet a fermé la file.
          bool isOpen(ServiceStatus s) => e.ouvert && s.ouverte;
          final selected = services.where((s) => s.id == _selectedId && isOpen(s));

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
                '${e.ouvert ? t.open : t.closed} · ${_servicesSummary(t, services.where(isOpen).length, services.length)}'
                ' · ${e.horaires} · ${e.adresse}',
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 18),
              Text(t.servicesAvailable,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 10),
              if (services.isEmpty)
                Text(t.noService, style: const TextStyle(color: AppColors.muted)),
              for (final s in services)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: QCard(
                    selected: _selectedId == s.id && isOpen(s),
                    onTap: isOpen(s) ? () => setState(() => _selectedId = s.id) : null,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.nom,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: isOpen(s) ? null : AppColors.muted)),
                              // État explicite du service : ouvert (un guichet ouvert le traite) ou fermé.
                              Text(
                                isOpen(s) ? t.open : t.queueClosed,
                                style: TextStyle(
                                  color: isOpen(s) ? AppColors.success : AppColors.danger,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                [
                                  t.peopleInQueue(s.enFile),
                                  if (isOpen(s) && s.enCoursLabel != null) '${t.nowServing}: ${s.enCoursLabel}',
                                ].join(' · '),
                                style: const TextStyle(color: AppColors.muted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        WaitBadge(minutes: s.attente, closed: !isOpen(s)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              QButton(
                label: t.takeTicket,
                // Désactivé tant qu'aucune file ouverte n'est choisie (une file peut fermer en direct).
                onPressed: selected.isEmpty ? null : () => _confirm(e, selected.first),
              ),
              if (!e.ouvert)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(t.establishmentClosed,
                      textAlign: TextAlign.center, style: const TextStyle(color: AppColors.danger)),
                ),
            ],
          );
        },
      ),
    );
  }
}