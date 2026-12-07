import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_theme.dart';
import 'core/l10n.dart';
import 'firebase_options.dart';
import 'screens/auth_gate.dart';
import 'services/turn_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppSettings.initFromDevice(WidgetsBinding.instance.platformDispatcher.locale);
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await TurnNotifier.instance.init();
  runApp(const QlessApp());
}

class QlessApp extends StatelessWidget {
  const QlessApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Toute l'application se reconstruit quand la langue change (Profil ou écran de connexion).
    // En arabe, Flutter passe automatiquement l'interface de droite à gauche (RTL).
    return ValueListenableBuilder<Locale>(
      valueListenable: AppSettings.locale,
      builder: (context, locale, _) => MaterialApp(
        title: 'QLESS',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: locale,
        supportedLocales: AppSettings.supportedLocales,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const AuthGate(),
      ),
    );
  }
}
