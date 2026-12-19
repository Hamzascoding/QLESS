import 'package:flutter/material.dart';

import '../../models/ticket.dart';
import '../app_colors.dart';
import '../l10n.dart';

/// Pastille du statut d'un ticket : En attente, Appelé, En service, Terminé, Annulé, Absent.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.statut});

  final String statut;

  (String, Color) _style(AppText t) {
    switch (statut) {
      case TicketStatus.appele:
        return (t.statusCalled, AppColors.primary);
      case TicketStatus.enService:
        return (t.statusInService, AppColors.primary);
      case TicketStatus.termine:
        return (t.statusDone, AppColors.successDark);
      case TicketStatus.annule:
        return (t.statusCancelled, AppColors.muted);
      case TicketStatus.absent:
        return (t.statusAbsent, AppColors.danger);
      default:
        return (t.statusWaiting, AppColors.accentDark);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (label, color) = _style(AppText.of(context));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}