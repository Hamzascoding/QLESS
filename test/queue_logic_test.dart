import 'package:flutter_test/flutter_test.dart';
import 'package:qless/models/establishment.dart';
import 'package:qless/models/ticket.dart';
import 'package:qless/models/ticket_view.dart';
import 'package:qless/services/establishment_repository.dart';
import 'package:qless/services/ticket_repository.dart';

Ticket _ticket({int numero = 5, String statut = TicketStatus.enAttente, int positionInitiale = 4}) => Ticket(
      id: 't1',
      numero: numero,
      prefixe: 'E',
      utilisateur: 'u1',
      etablissementId: 'e1',
      etablissementNom: 'Mairie',
      serviceId: 's1',
      serviceNom: 'État civil',
      statut: statut,
      positionInitiale: positionInitiale,
    );

void main() {
  group('Préfixes de tickets', () {
    test('première lettre sans accent', () {
      expect(ServiceStatus.prefixes({'a': 'État civil', 'b': 'Mandats'}), {'a': 'E', 'b': 'M'});
    });

    test('deux services avec la même lettre reçoivent des préfixes différents', () {
      final p = ServiceStatus.prefixes({'a': 'Passeport', 'b': 'Permis', 'c': 'Poste'});
      expect(p['a'], 'P');
      expect(p.values.toSet().length, 3);
    });

    test('résultat stable quel que soit l\'ordre de lecture', () {
      final p1 = ServiceStatus.prefixes({'a': 'Passeport', 'b': 'Permis'});
      final p2 = ServiceStatus.prefixes({'b': 'Permis', 'a': 'Passeport'});
      expect(p1, p2);
    });

    test('un préfixe défini dans Firestore est gardé et réservé', () {
      final p = ServiceStatus.prefixes({'a': 'Passeport', 'b': 'Permis'}, {'b': 'P'});
      expect(p['b'], 'P');
      expect(p['a'], isNot('P'));
    });

    test('nom sans lettre : préfixe T', () {
      expect(ServiceStatus.prefixes({'a': '123'})['a'], 'T');
    });
  });

  group('Attente et position', () {
    test('attente = personnes devant × temps moyen, jamais négative', () {
      expect(ServiceStatus.estimerAttente(3, 4), 12);
      expect(ServiceStatus.estimerAttente(-1, 4), 0);
    });

    test('position = rang du numéro dans la liste d\'attente', () {
      final v = TicketView(ticket: _ticket(numero: 7), ticketEnCours: 3, tempsMoyen: 5, attente: const [4, 6, 7, 9]);
      expect(v.position, 3);
      expect(v.attenteMinutes, 10);
      expect(v.approche, isTrue);
    });

    test('ticket appelé : plus de position', () {
      final v = TicketView(
        ticket: _ticket(statut: TicketStatus.appele),
        ticketEnCours: 5,
        tempsMoyen: 5,
        attente: const [6],
      );
      expect(v.position, 0);
      expect(v.appele, isTrue);
    });

    test('progression entre 0 et 1', () {
      final v = TicketView(ticket: _ticket(numero: 5, positionInitiale: 4), ticketEnCours: 0, tempsMoyen: 5, attente: const [5]);
      expect(v.progression, 0.75);
    });

    test('libellé du ticket sur 3 chiffres', () {
      expect(_ticket(numero: 7).label, 'E-007');
    });

    test('statuts actifs', () {
      expect(_ticket(statut: TicketStatus.enService).actif, isTrue);
      expect(_ticket(statut: TicketStatus.absent).actif, isFalse);
    });
  });

  group('Remise à zéro quotidienne', () {
    test('jour au format AAAAMMJJ, en UTC', () {
      expect(TicketRepository.jourUtc(DateTime.utc(2026, 12, 6, 23, 59)), 20261206);
      expect(TicketRepository.jourUtc(DateTime.utc(2027, 1, 2)), 20270102);
    });
  });

  test('service ouvert seulement si un guichet libre ou occupé le traite', () {
    final ouverts = EstablishmentRepository.servicesOuverts([
      {'etat': 'libre', 'serviceIds': ['a']},
      {'etat': 'occupe', 'serviceIds': ['b']},
      {'etat': 'ferme', 'serviceIds': ['c']},
      {'serviceIds': ['d']}, // sans état : fermé
    ]);
    expect(ouverts, {'a', 'b'});
    expect(EstablishmentRepository.servicesOuverts([]), isEmpty);
  });
  group('Services ouverts', () {
    ServiceStatus s(bool ouverte, [int enCours = 0]) => ServiceStatus(
        id: 'x', nom: 'X', tempsMoyen: 3, ticketEnCours: enCours, dernierNumero: 9, prefixe: 'C', ouverte: ouverte);

    test('compte les services ouverts sur le total', () {
      expect(ServiceStatus.compterOuverts([s(true), s(false), s(true)]), (2, 3));
      expect(ServiceStatus.compterOuverts([]), (0, 0));
    });

    test('ticket en cours affiché seulement après un premier appel', () {
      expect(s(true).enCoursLabel, isNull);
      expect(s(true, 31).enCoursLabel, 'C-031');
    });
  });
  group('Ticket actif pour un service', () {
    test('trouve le ticket actif du service, ignore les autres', () {
      final list = [
        _ticket(numero: 1, statut: TicketStatus.termine),
        _ticket(numero: 2, statut: TicketStatus.appele),
      ];
      expect(Ticket.actifPour(list, 'e1', 's1')?.numero, 2);
      expect(Ticket.actifPour(list, 'e1', 's2'), isNull);
      expect(Ticket.actifPour(list, 'e2', 's1'), isNull);
      expect(Ticket.actifPour([_ticket(statut: TicketStatus.annule)], 'e1', 's1'), isNull);
    });
  });

  group('Établissements par catégorie', () {
    Establishment est(String nom, String cat) =>
        Establishment(id: nom, nom: nom, categorie: cat, adresse: '', horaires: '');

    test('catégories connues d\'abord, puis les autres, puis sans catégorie', () {
      final g = Establishment.parCategorie([
        est('H1', 'Santé'),
        est('X', ''),
        est('B', 'Banque'),
        est('M1', 'Mairie'),
        est('H2', 'Santé'),
        est('P1', 'Poste'),
      ]);
      expect(g.map((e) => e.$1).toList(), ['Mairie', 'Poste', 'Santé', 'Banque', '']);
      expect(g[2].$2.map((e) => e.nom).toList(), ['H1', 'H2']);
    });

    test('liste vide : aucun groupe', () {
      expect(Establishment.parCategorie([]), isEmpty);
    });
  });
  group('Itinéraire', () {
    test('coordonnées connues : lien vers le point', () {
      const e = Establishment(
          id: 'x', nom: 'Poste', categorie: 'Poste', adresse: 'Rue X, Tunis', horaires: '',
          latitude: 36.8, longitude: 10.18);
      expect(e.itineraireUri.toString(), 'https://www.google.com/maps/search/?api=1&query=36.8%2C10.18');
    });

    test('sans coordonnées : recherche du nom et de l\'adresse', () {
      const e = Establishment(id: 'x', nom: 'Mairie de Tunis', categorie: '', adresse: 'Kasbah, Tunis', horaires: '');
      expect(e.itineraireUri.queryParameters['query'], 'Mairie de Tunis, Kasbah, Tunis');
    });
  });
  group('numérotation du jour', () {
    test('repart de 1 un nouveau jour quand la file est vide', () {
      expect(TicketRepository.numerotationRepart(attente: [], actifs: [], jour: 20261218, today: 20261219), isTrue);
    });
    test('ne repart pas tant qu\'un ticket est actif (démo au guichet comprise)', () {
      expect(TicketRepository.numerotationRepart(attente: [], actifs: ['demo'], jour: 20261218, today: 20261219), isFalse);
      expect(TicketRepository.numerotationRepart(attente: [31], actifs: ['demo'], jour: 20261218, today: 20261219), isFalse);
    });
    test('ne repart pas le même jour', () {
      expect(TicketRepository.numerotationRepart(attente: [], actifs: [], jour: 20261219, today: 20261219), isFalse);
    });
  });
}
