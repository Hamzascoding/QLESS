import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qless/core/l10n.dart';
import 'package:qless/core/widgets/wait_badge.dart';

void main() {
  for (final code in ['fr', 'ar', 'en']) {
    group('Textes $code', () {
      final t = AppText.forCode(code);

      test('textes principaux non vides', () {
        for (final s in [
          t.welcome,
          t.yourTurn,
          t.turnSoon,
          t.statusWaiting,
          t.statusCalled,
          t.statusInService,
          t.statusDone,
          t.statusCancelled,
          t.statusAbsent,
          t.navProfile,
          t.language,
          t.notifications,
          t.help,
          t.feedback,
          t.signOut,
          t.closed,
          t.queueClosed,
          t.seeMyTicket,
          t.categoryOther,
          t.ticketHere('C-041'),
        ]) {
          expect(s.trim(), isNotEmpty);
        }
      });

      test('chaque erreur de ticket a un message', () {
        for (final c in ['not-signed-in', 'queue-closed', 'already-active', 'not-found', 'not-owner', 'cannot-cancel']) {
          expect(t.ticketError(c).trim(), isNotEmpty);
        }
      });

      test('pluriels et nombres', () {
        expect(t.peopleBefore(0), isNot(t.peopleBefore(3)));
        expect(t.notifPeopleBefore(3), contains('3'));
        expect(t.minutes(12), contains('12'));
      });

      test('aide : questions et réponses', () {
        expect(t.helpItems, isNotEmpty);
        for (final (q, a) in t.helpItems) {
          expect(q.trim(), isNotEmpty);
          expect(a.trim(), isNotEmpty);
        }
      });
    });
  }

  test('chaque langue proposée a ses propres textes', () {
    expect(AppSettings.supportedLocales.map((l) => l.languageCode).toSet(),
        AppSettings.languageNames.keys.toSet());
    final welcomes = AppSettings.languageNames.keys.map((c) => AppText.forCode(c).welcome).toSet();
    expect(welcomes.length, AppSettings.languageNames.length);
    expect(AppText.forCode('en').closed, 'Closed');
    expect(AppText.forCode('xx').welcome, AppText.forCode('fr').welcome);
  });

  test('langue du téléphone : arabe et anglais reconnus, sinon français', () {
    for (final (device, expected) in [('ar', 'ar'), ('en', 'en'), ('fr', 'fr'), ('de', 'fr')]) {
      AppSettings.initFromDevice(Locale(device));
      expect(AppSettings.locale.value.languageCode, expected);
    }
  });

  testWidgets('file fermée : « Fermé » au lieu de « ~0 min »', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('fr'),
      supportedLocales: AppSettings.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Scaffold(body: WaitBadge(minutes: 0, closed: true)),
    ));
    expect(find.text('Fermé'), findsOneWidget);
    expect(find.text('~0 min'), findsNothing);
  });

  test('le texte français de la notification « approche » est inchangé', () {
    final t = AppText.forCode('fr');
    expect(t.notifPeopleBefore(0), 'Vous êtes le prochain. Rendez-vous au guichet.');
    expect(t.notifPeopleBefore(2), 'Plus que 2 personnes avant vous.');
  });
  test('services ouverts : texte dans chaque langue', () {
    expect(AppText.forCode('fr').servicesOpen(2, 3), '2/3 services ouverts');
    expect(AppText.forCode('fr').servicesOpen(1, 1), '1/1 service ouvert');
    expect(AppText.forCode('en').servicesOpen(1, 2), '1/2 services open');
    for (final code in ['fr', 'ar', 'en']) {
      expect(AppText.forCode(code).noServiceOpen.trim(), isNotEmpty);
    }
  });
}
