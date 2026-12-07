import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../l10n.dart';

/// Pastille « ~25 min » : vert (court), orange (moyen), rouge (long).
class WaitBadge extends StatelessWidget {
  const WaitBadge({super.key, required this.minutes});

  final int minutes;

  Color get _color {
    if (minutes <= 15) return AppColors.success;
    if (minutes <= 30) return AppColors.accent;
    return AppColors.danger;
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        AppText.of(context).minutes(minutes),
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}