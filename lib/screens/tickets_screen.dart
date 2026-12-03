import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/widgets/q_card.dart';
import '../core/widgets/status_pill.dart';
import '../models/ticket.dart';
import '../services/ticket_repository.dart';
import 'my_ticket_screen.dart';

/// Liste des tickets du citoyen : « En cours » et « Historique ».
class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  late final Stream<List<Ticket>> _stream = TicketRepository().myTickets();
  int _tab = 0; // 0 = en cours, 1 = historique

  String _date(DateTime? d) {
    if (d == null) return 'À l\'instant';
    String p(int n) => n.toString().padLeft(2, '0');
    return '${p(d.day)}/${p(d.month)} · ${p(d.hour)}:${p(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Mes tickets',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('En cours')),
                ButtonSegment(value: 1, label: Text('Historique')),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: StreamBuilder<List<Ticket>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Impossible de charger vos tickets.', style: TextStyle(color: AppColors.danger)),
                  );
                }
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final list = snapshot.data!.where((t) => t.actif == (_tab == 0)).toList();
                if (list.isEmpty) {
                  return Center(
                    child: Text(
                      _tab == 0 ? 'Aucun ticket en cours.' : 'Aucun ticket dans l\'historique.',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final t = list[i];
                    return QCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => MyTicketScreen(ticketId: t.id)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${t.label} · ${t.serviceNom}',
                                    style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text('${t.etablissementNom} · ${_date(t.heureCreation)}',
                                    style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                              ],
                            ),
                          ),
                          StatusPill(statut: t.statut),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}