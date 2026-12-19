/// Lecture sûre des champs Firestore : une valeur absente ou d'un autre type
/// donne la valeur par défaut au lieu de faire planter l'application.
library;

import 'package:cloud_firestore/cloud_firestore.dart';

String lireTexte(Object? v, [String defaut = '']) => v is String ? v : defaut;
String? lireTexteOuNull(Object? v) => v is String ? v : null;
int lireEntier(Object? v, [int defaut = 0]) => v is num ? v.toInt() : defaut;
DateTime? lireDate(Object? v) => v is Timestamp ? v.toDate() : null;
List<int> lireEntiers(Object? v) => v is List ? v.whereType<num>().map((n) => n.toInt()).toList() : <int>[];
List<String> lireTextes(Object? v) => v is List ? v.whereType<String>().toList() : <String>[];
