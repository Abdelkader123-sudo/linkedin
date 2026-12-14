import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'auth_service.dart';
import 'offline_storage.dart';

class EvenementSante {
  const EvenementSante({
    required this.id,
    required this.animalId,
    required this.type,
    required this.titre,
    required this.date,
    this.note = '',
    this.prochaineEcheance,
    this.poidsKg,
    this.enAttente = false,
  });

  final String id;
  final String animalId;
  final String type;
  final String titre;
  final DateTime date;
  final String note;
  final DateTime? prochaineEcheance;
  final double? poidsKg;
  final bool enAttente;

  factory EvenementSante.fromJson(Map<String, dynamic> json) {
    final id = json['id'] ?? json['event_id'];
    if (id is! String || json['date'] is! String) {
      throw const FormatException('Un événement de santé est invalide.');
    }
    return EvenementSante(
      id: id,
      animalId: '${json['animal_id'] ?? ''}',
      type: '${json['type'] ?? ''}',
      titre: '${json['titre'] ?? ''}',
      date: DateTime.parse(json['date'] as String),
      note: '${json['note'] ?? ''}',
      prochaineEcheance: json['prochaine_echeance'] is String
          ? DateTime.parse(json['prochaine_echeance'] as String)
          : null,
      poidsKg: (json['poids_kg'] as num?)?.toDouble(),
      enAttente: json['en_attente'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'animal_id': animalId,
    ...toApiJson(),
    'en_attente': enAttente,
  };

  Map<String, dynamic> toApiJson() => {
    'type': type,
    'titre': titre,
    'date': date.toUtc().toIso8601String(),
    'note': note,
    'prochaine_echeance': prochaineEcheance?.toUtc().toIso8601String(),
    'poids_kg': poidsKg,
  };

  EvenementSante copyWith({bool? enAttente}) => EvenementSante(
    id: id,
    animalId: animalId,
    type: type,
    titre: titre,
    date: date,
    note: note,
    prochaineEcheance: prochaineEcheance,
    poidsKg: poidsKg,
    enAttente: enAttente ?? this.enAttente,
  );

  static String nouvelIdentifiant() {
    final aleatoire = Random.secure().nextInt(1 << 32);
    return '${DateTime.now().toUtc().microsecondsSinceEpoch}-$aleatoire';
  }
}

class LectureSante {
  const LectureSante({required this.evenements, required this.depuisCache});

  final List<EvenementSante> evenements;
  final bool depuisCache;

  int get enAttente =>
      evenements.where((evenement) => evenement.enAttente).length;
}

class SanteApi {
  static final _stockage = OfflineStorage.instance;

  static Future<LectureSante> charger(String animalId) async {
    final service = AuthService.instance;
    var depuisCache = false;
    List<EvenementSante> evenements;
    try {
      final resultat = await service.requeteApi(
        () => http
            .get(
              service.uriApi('/animaux/${Uri.encodeComponent(animalId)}/sante'),
              headers: service.entetesAutorisation,
            )
            .timeout(const Duration(seconds: 10)),
      );
      if (resultat is! List) {
        throw const FormatException(
          'Le serveur a renvoyé un historique de santé invalide.',
        );
      }
      evenements = resultat
          .map(
            (element) => EvenementSante.fromJson(
              Map<String, dynamic>.from(element as Map),
            ),
          )
          .toList();
      await _stockage.ecrireJson(
        _cleCache(animalId),
        evenements.map((evenement) => evenement.toJson()).toList(),
      );
    } on ErreurConnexionApi {
      final cache = await _stockage.lireJson(_cleCache(animalId));
      if (cache == null) rethrow;
      if (cache is! List) {
        throw const FormatException('Le cache de santé est invalide.');
      }
      evenements = cache
          .map(
            (element) => EvenementSante.fromJson(
              Map<String, dynamic>.from(element as Map),
            ),
          )
          .toList();
      depuisCache = true;
    }

    final enAttente = await _evenementsEnAttente(animalId);
    final fusion = <String, EvenementSante>{
      for (final evenement in evenements) evenement.id: evenement,
      for (final evenement in enAttente)
        evenement.id: evenement.copyWith(enAttente: true),
    };
    final resultat = fusion.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return LectureSante(evenements: resultat, depuisCache: depuisCache);
  }

  static Future<EvenementSante> ajouter(EvenementSante evenement) async {
    final local = evenement.copyWith(enAttente: true);
    await _stockage.ecrireJson(_clePending(local.id), local.toJson());
    await _mettreEnCache(local);
    try {
      final enregistre = await _enregistrerEnLigne(local);
      await _stockage.supprimer(_clePending(local.id));
      final synchronise = enregistre.copyWith(enAttente: false);
      await _mettreEnCache(synchronise);
      return synchronise;
    } on ErreurConnexionApi {
      return local;
    }
  }

  static Future<int> synchroniserEnAttente() async {
    final elements = await _stockage.lireJsonAvecPrefixe('sante_en_attente_');
    var synchronises = 0;
    for (final entry in elements.entries) {
      final valeur = entry.value;
      if (valeur is! Map) {
        throw const FormatException(
          'Un événement de santé en attente est invalide.',
        );
      }
      final evenement = EvenementSante.fromJson(
        Map<String, dynamic>.from(valeur),
      );
      final enregistre = await _enregistrerEnLigne(evenement);
      final synchronise = enregistre.copyWith(enAttente: false);
      await _mettreEnCache(synchronise);
      await _stockage.supprimer(entry.key);
      synchronises++;
    }
    return synchronises;
  }

  static Future<EvenementSante> _enregistrerEnLigne(
    EvenementSante evenement,
  ) async {
    final service = AuthService.instance;
    final resultat = await service.requeteApi(
      () => http
          .put(
            service.uriApi(
              '/animaux/${Uri.encodeComponent(evenement.animalId)}'
              '/sante/${Uri.encodeComponent(evenement.id)}',
            ),
            headers: service.entetesAutorisation,
            body: jsonEncode(evenement.toApiJson()),
          )
          .timeout(const Duration(seconds: 10)),
    );
    if (resultat is! Map) {
      throw const FormatException(
        'Le serveur n’a pas confirmé l’enregistrement du soin.',
      );
    }
    return EvenementSante.fromJson(Map<String, dynamic>.from(resultat));
  }

  static Future<List<EvenementSante>> _evenementsEnAttente(
    String animalId,
  ) async {
    final valeurs = await _stockage.lireJsonAvecPrefixe('sante_en_attente_');
    final evenements = <EvenementSante>[];
    for (final valeur in valeurs.values) {
      if (valeur is! Map) {
        throw const FormatException(
          'Un événement de santé en attente est invalide.',
        );
      }
      final evenement = EvenementSante.fromJson(
        Map<String, dynamic>.from(valeur),
      );
      if (evenement.animalId == animalId) evenements.add(evenement);
    }
    return evenements;
  }

  static Future<int> nombreEnAttente() async =>
      (await _stockage.lireJsonAvecPrefixe('sante_en_attente_')).length;

  static Future<void> _mettreEnCache(EvenementSante evenement) async {
    final nomCache = _cleCache(evenement.animalId);
    final brut = await _stockage.lireJson(nomCache);
    if (brut != null && brut is! List) {
      throw const FormatException('Le cache de santé est invalide.');
    }
    final evenements = <String, EvenementSante>{};
    if (brut is List) {
      for (final element in brut) {
        if (element is! Map) {
          throw const FormatException('Le cache de santé est invalide.');
        }
        final ancien = EvenementSante.fromJson(
          Map<String, dynamic>.from(element),
        );
        evenements[ancien.id] = ancien;
      }
    }
    evenements[evenement.id] = evenement;
    await _stockage.ecrireJson(
      nomCache,
      evenements.values.map((element) => element.toJson()).toList(),
    );
  }

  static String _cleCache(String animalId) =>
      'sante_cache_${_encoder(animalId)}';

  static String _clePending(String id) => 'sante_en_attente_${_encoder(id)}';

  static String _encoder(String valeur) =>
      base64Url.encode(utf8.encode(valeur)).replaceAll('=', '');
}
