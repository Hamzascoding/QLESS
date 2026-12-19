import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/l10n.dart';
import '../services/profile_service.dart';
import '../services/push_service.dart';
import '../services/turn_notifier.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'tickets_screen.dart';

/// Structure de l'espace citoyen : barre du bas Accueil / Mes tickets / Profil.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    ProfileService().loadSettings(); // langue et notifications enregistrées
    TurnNotifier.instance.start(); // alertes « votre tour approche » / « c'est votre tour »
    PushService.instance.start(); // jeton FCM : alertes même application fermée
  }

  @override
  void dispose() {
    TurnNotifier.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppText.of(context);
    final pages = [
      const HomeScreen(),
      const TicketsScreen(),
      const ProfileScreen(),
    ];
    return Scaffold(
      body: SafeArea(child: pages[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primaryLight,
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home, color: AppColors.primary), label: t.navHome),
          NavigationDestination(icon: const Icon(Icons.schedule_outlined), selectedIcon: const Icon(Icons.schedule, color: AppColors.primary), label: t.navTickets),
          NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person, color: AppColors.primary), label: t.navProfile),
        ],
      ),
    );
  }
}