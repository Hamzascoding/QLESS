import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/l10n.dart';
import '../core/widgets/q_card.dart';
import '../models/establishment.dart';
import '../services/establishment_repository.dart';
import 'establishment_screen.dart';
import '../models/ticket.dart';
import '../services/ticket_repository.dart';
import 'my_ticket_screen.dart';

/// Accueil du citoyen : recherche, filtres et liste des établissements.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Valeurs du champ « categorie » ; '' = toutes. Le libellé affiché est traduit.
  static const _categories = ['', 'Mairie', 'Poste', 'Santé'];

  final _repo = EstablishmentRepository();
  late final Stream<List<Establishment>> _stream = _repo.establishments();
  late final Stream<List<Ticket>> _tickets = TicketRepository().myTickets();
  final Stream<User?> _user = FirebaseAuth.instance.userChanges();

  String _query = '';
  String _category = '';

  List<Establishment> _filter(List<Establishment> all) {
    final q = _query.trim().toLowerCase();
    return all.where((e) {
      final okCategory = _category.isEmpty || e.categorie == _category;
      final okQuery = q.isEmpty ||
          e.nom.toLowerCase().contains(q) ||
          e.categorie.toLowerCase().contains(q) ||
          e.adresse.toLowerCase().contains(q);
      return okCategory && okQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final tx = AppText.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Suivi en direct : à l'inscription, le nom est enregistré juste après l'ouverture de l'accueil.
          StreamBuilder<User?>(
            stream: _user,
            builder: (context, _) {
              final fullName = (FirebaseAuth.instance.currentUser?.displayName ?? '').trim();
              return Text(tx.hello(fullName.isEmpty ? tx.defaultName : fullName.split(' ').first),
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink));
            },
          ),
          const SizedBox(height: 14),
          StreamBuilder<List<Ticket>>(
            stream: _tickets,
            builder: (context, snapshot) {
              final actifs = (snapshot.data ?? []).where((t) => t.actif).toList();
              if (actifs.isEmpty) return const SizedBox.shrink();
              final t = actifs.first;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: AppColors.accentDark,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => MyTicketScreen(ticketId: t.id)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              tx.activeTicket(t.label, t.serviceNom),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: tx.searchHint,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final c = _categories[i];
                return ChoiceChip(
                  label: Text(c.isEmpty ? tx.categoryAll : tx.category(c)),
                  selected: _category == c,
                  onSelected: (_) => setState(() => _category = c),
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: _category == c ? Colors.white : AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                  showCheckmark: false,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: StreamBuilder<List<Establishment>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(tx.errLoadEstablishments,
                        style: const TextStyle(color: AppColors.danger)),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final all = snapshot.data!;
                if (all.isEmpty) return _empty(tx);
                final list = _filter(all);
                if (list.isEmpty) {
                  return Center(
                    child: Text(tx.noEstablishmentFound, style: const TextStyle(color: AppColors.muted)),
                  );
                }
                // Établissements regroupés par catégorie, chaque groupe sous un titre avec icône.
                return ListView(
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    for (final (categorie, items) in Establishment.parCategorie(list)) ...[
                      _CategoryHeader(categorie: categorie, count: items.length),
                      for (final e in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _EstablishmentCard(
                            key: ValueKey(e.id),
                            establishment: e,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => EstablishmentScreen(establishment: e)),
                            ),
                          ),
                        ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _empty(AppText tx) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.apartment_outlined, size: 48, color: AppColors.muted),
          const SizedBox(height: 8),
          Text(tx.noEstablishments, style: const TextStyle(color: AppColors.muted)),
        ],
      ),
    );
  }
}

/// Icône d'une catégorie d'établissement.
IconData _categoryIcon(String categorie) => switch (categorie) {
      'Mairie' => Icons.account_balance,
      'Poste' => Icons.local_post_office,
      'Santé' => Icons.local_hospital,
      _ => Icons.apartment,
    };

/// Titre d'un groupe : icône, nom de la catégorie traduit, nombre d'établissements.
class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({required this.categorie, required this.count});

  final String categorie;
  final int count;

  @override
  Widget build(BuildContext context) {
    final tx = AppText.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Row(
        children: [
          Icon(_categoryIcon(categorie), size: 20, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            categorie.isEmpty ? tx.categoryOther : tx.category(categorie),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.ink),
          ),
          const SizedBox(width: 6),
          Text('($count)', style: const TextStyle(color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _EstablishmentCard extends StatefulWidget {
  const _EstablishmentCard({super.key, required this.establishment, required this.onTap});

  final Establishment establishment;
  final VoidCallback onTap;

  @override
  State<_EstablishmentCard> createState() => _EstablishmentCardState();
}

class _EstablishmentCardState extends State<_EstablishmentCard> {
  // Services ouverts de l'établissement, en direct (même calcul que l'écran de l'établissement).
  late final Stream<List<ServiceStatus>> _services =
      EstablishmentRepository().serviceStatuses(widget.establishment.id);

  @override
  Widget build(BuildContext context) {
    final e = widget.establishment;
    final tx = AppText.of(context);
    return QCard(
      onTap: widget.onTap,
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
              child: Icon(_categoryIcon(e.categorie), color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.nom, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 2),
                if (e.adresse.isNotEmpty)
                  Text(
                    e.adresse,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                // Ouvert si au moins un service est ouvert (un guichet ouvert le traite).
                StreamBuilder<List<ServiceStatus>>(
                  stream: _services,
                  builder: (context, snap) {
                    if (!snap.hasData) return const SizedBox.shrink();
                    final (open, total) = ServiceStatus.compterOuverts(snap.data!);
                    return Row(
                      children: [
                        Icon(open == 0 ? Icons.cancel : Icons.check_circle,
                            size: 14, color: open == 0 ? AppColors.danger : AppColors.successDark),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            open == 0 ? '${tx.closed} · ${tx.noServiceOpen}' : '${tx.open} · ${tx.servicesOpen(open, total)}',
                            style: TextStyle(
                              color: open == 0 ? AppColors.danger : AppColors.successDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ],
      ),
    );
  }
}