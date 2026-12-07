import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/l10n.dart';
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

  String _date(DateTime? d, AppText t) {
    if (d == null) return t.justNow;
    String p(int n) => n.toString().padLeft(2, '0');
    return '${p(d.day)}/${p(d.month)} · ${p(d.hour)}:${p(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.navTickets,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 0, label: Text(t.tabCurrent)),
                ButtonSegment(value: 1, label: Text(t.tabHistory)),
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
                  return Center(
                    child: Text(t.errLoadTickets, style: const TextStyle(color: AppColors.danger)),
                  );
                }
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final list = snapshot.data!.where((x) => x.actif == (_tab == 0)).toList();
                if (list.isEmpty) {
                  return Center(
                    child: Text(
                      _tab == 0 ? t.noCurrent : t.noHistory,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final tk = list[i];
                    return QCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => MyTicketScreen(ticketId: tk.id)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${tk.label} · ${tk.serviceNom}',
                                    style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text('${tk.etablissementNom} · ${_date(tk.heureCreation, t)}',
                                    style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                              ],
                            ),
                          ),
                          StatusPill(statut: tk.statut),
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