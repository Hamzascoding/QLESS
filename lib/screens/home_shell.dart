import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/widgets/q_button.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';
import 'tickets_screen.dart';
/// Structure de l'espace citoyen : barre du bas Accueil / Mes tickets / Profil.
/// Les onglets sont provisoires, ils seront remplacés aux étapes suivantes.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomeScreen(),
      const TicketsScreen(),
      const _ProfilePlaceholder(),
    ];
    return Scaffold(
      body: SafeArea(child: pages[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primaryLight,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: AppColors.primary), label: 'Accueil'),
          NavigationDestination(icon: Icon(Icons.schedule_outlined), selectedIcon: Icon(Icons.schedule, color: AppColors.primary), label: 'Mes tickets'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: AppColors.primary), label: 'Profil'),
        ],
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text('$title (à venir)', style: const TextStyle(color: AppColors.muted, fontSize: 16)),
    );
  }
}

class _ProfilePlaceholder extends StatelessWidget {
  const _ProfilePlaceholder();

  @override
  Widget build(BuildContext context) {
    final auth = AuthService();
    final user = auth.currentUser;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Profil', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          Text(user?.displayName ?? 'Citoyen', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
          Text(user?.email ?? '', style: const TextStyle(color: AppColors.muted)),
          const Spacer(),
          QButton(label: 'Se déconnecter', style: QButtonStyle.danger, onPressed: auth.signOut),
        ],
      ),
    );
  }
}