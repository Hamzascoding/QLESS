import 'package:flutter_test/flutter_test.dart';
import 'package:qless/core/l10n.dart';

void main() {
  for (final code in ['fr', 'ar']) {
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

  test('le texte français de la notification « approche » est inchangé', () {
    final t = AppText.forCode('fr');
    expect(t.notifPeopleBefore(0), 'Vous êtes le prochain. Rendez-vous au guichet.');
    expect(t.notifPeopleBefore(2), 'Plus que 2 personnes avant vous.');
  });
}
