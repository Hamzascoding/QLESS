import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/widgets/q_button.dart';
import '../core/widgets/q_card.dart';
import '../core/widgets/wait_badge.dart';

/// Écran provisoire : vérifie le thème et les composants. Sera remplacé par la connexion.
class PreviewScreen extends StatelessWidget {
  const PreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bonjour, Samar')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Ticket A-042 · 3 personnes avant vous · ~8 min',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 14),
          for (final e in const [
            ('Mairie de Tunis', '320 m · Ouvert', 25),
            ('Poste Bab Saadoun', '1,2 km · Ouvert', 10),
            ('Hôpital Charles Nicolle', '2,4 km · Ouvert', 45),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: QCard(
                onTap: () {},
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.$1, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(e.$2, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                    WaitBadge(minutes: e.$3),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          QButton(label: 'Prendre un ticket', onPressed: () {}),
          const SizedBox(height: 10),
          QButton(label: 'Annuler', style: QButtonStyle.outline, onPressed: () {}),
          const SizedBox(height: 10),
          QButton(label: 'Annuler mon ticket', style: QButtonStyle.danger, onPressed: () {}),
        ],
      ),
    );
  }
}