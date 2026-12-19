import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../l10n.dart';

/// Pastille « ~25 min » : vert (court), orange (moyen), rouge (long).
/// File fermée : pastille grise « Fermé » à la place de l'attente.
class WaitBadge extends StatelessWidget {
  const WaitBadge({super.key, required this.minutes, this.closed = false});

  final int minutes;
  final bool closed;

  Color get _color {
    if (closed) return AppColors.muted;
    if (minutes <= 15) return AppColors.successDark;
    if (minutes <= 30) return AppColors.accentDark;
    return AppColors.danger;
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    // Lu en entier par le lecteur d'écran (« Fermé » ou « ~25 min ») : la couleur n'est pas la seule information.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        closed ? AppText.of(context).closed : AppText.of(context).minutes(minutes),
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}