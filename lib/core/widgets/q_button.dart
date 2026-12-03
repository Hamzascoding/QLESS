import 'package:flutter/material.dart';
import '../app_colors.dart';

enum QButtonStyle { primary, outline, danger }

/// Bouton pleine largeur utilisé sur tous les écrans.
/// Exemple : QButton(label: 'Se connecter', onPressed: () {})
class QButton extends StatelessWidget {
  const QButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = QButtonStyle.primary,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final QButtonStyle style;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final child = loading
        ? const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          )
        : Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15));
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    const size = Size.fromHeight(52);

    final Widget button;
    switch (style) {
      case QButtonStyle.primary:
        button = FilledButton(
          onPressed: enabled ? onPressed : null,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: size,
            shape: shape,
          ),
          child: child,
        );
      case QButtonStyle.outline:
      case QButtonStyle.danger:
        final color = style == QButtonStyle.danger ? AppColors.danger : AppColors.primary;
        button = OutlinedButton(
          onPressed: enabled ? onPressed : null,
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color),
            minimumSize: size,
            shape: shape,
          ),
          child: child,
        );
    }
    return button;
  }
}