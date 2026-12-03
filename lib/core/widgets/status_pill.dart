import 'package:flutter/material.dart';

import '../../models/ticket.dart';
import '../app_colors.dart';

/// Pastille du statut d'un ticket : En attente, Appelé, Terminé, Annulé.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.statut});

  final String statut;

  (String, Color) get _style {
    switch (statut) {
      case TicketStatus.appele:
        return ('Appelé', AppColors.primary);
      case TicketStatus.termine:
        return ('Terminé', AppColors.success);
      case TicketStatus.annule:
        return ('Annulé', AppColors.muted);
      default:
        return ('En attente', AppColors.accent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (label, color) = _style;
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