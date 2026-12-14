import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

class AffectationCollier {
  const AffectationCollier({
    required this.animalId,
    required this.debut,
    required this.fin,
  });

  final String animalId;
  final DateTime debut;
  final DateTime? fin;

  factory AffectationCollier.fromJson(Map<String, dynamic> json) {
    final animalId = json['animal_id'];
    final debut = _lireDate(json['debut']);
    final fin = _lireDate(json['fin'], nullable: true);
    if (animalId is! String || debut == null) {
      throw const FormatException('Une affectation de collier est invalide.');
    }
    return AffectationCollier(animalId: animalId, debut: debut, fin: fin);
  }
}

class Collier {
  const Collier({
    required this.id,
    required this.animalId,
    required this.derniereReception,
    required this.historique,
  });

  final String id;
  final String? animalId;
  final DateTime? derniereReception;
  final List<AffectationCollier> historique;

  factory Collier.fromJson(Map<String, dynamic> json) {
    final id = json['collier_id'];
    final animalId = json['animal_id'];
    final dernierSignal = _lireDate(json['derniere_reception'], nullable: true);
    final historique = json['affectations'];
    if (id is! String ||
        id.trim().isEmpty ||
        (animalId != null && animalId is! String) ||
        historique is! List) {
      throw const FormatException('Les données d’un collier sont invalides.');
    }
    return Collier(
      id: id,
      animalId: animalId as String?,
      derniereReception: dernierSignal,
      historique: historique
          .map(
            (element) => AffectationCollier.fromJson(
              _objetJson(element, 'Une affectation de collier est invalide.'),
            ),
          )
          .toList(),
    );
  }
}

DateTime? _lireDate(dynamic valeur, {bool nullable = false}) {
  if (valeur == null && nullable) return null;
  final date = valeur is String ? DateTime.tryParse(valeur) : null;
  if (date == null) {
    throw const FormatException('Une date d’affectation est invalide.');
  }
  return date;
}

Map<String, dynamic> _objetJson(dynamic valeur, String message) {
  if (valeur is! Map) throw FormatException(message);
  return Map<String, dynamic>.from(valeur);
}

class ColliersService {
  ColliersService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Future<List<Collier>> lister() async {
    final resultat = await _get('/colliers');
    if (resultat is! List) {
      throw const FormatException('La liste des colliers est invalide.');
    }
    return resultat
        .map(
          (element) => Collier.fromJson(
            _objetJson(element, 'Les données d’un collier sont invalides.'),
          ),
        )
        .toList();
  }

  Future<Collier> affecter(String collierId, String animalId) async {
    final resultat = await _put(
      '/colliers/${Uri.encodeComponent(collierId)}/affectation',
      {'animal_id': animalId},
    );
    return Collier.fromJson(
      _objetJson(resultat, 'Le serveur n’a pas confirmé l’affectation.'),
    );
  }

  Future<Collier> dissocier(String collierId) async {
    final resultat = await _delete(
      '/colliers/${Uri.encodeComponent(collierId)}/affectation',
    );
    return Collier.fromJson(
      _objetJson(resultat, 'Le serveur n’a pas confirmé la dissociation.'),
    );
  }

  Future<dynamic> _get(String path) => _authService.requeteApi(
    () => http.get(
      _authService.uriApi(path),
      headers: _authService.entetesAutorisation,
    ),
  );

  Future<dynamic> _put(String path, Map<String, Object> body) =>
      _authService.requeteApi(
        () => http.put(
          _authService.uriApi(path),
          headers: {
            ..._authService.entetesAutorisation,
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        ),
      );

  Future<dynamic> _delete(String path) => _authService.requeteApi(
    () => http.delete(
      _authService.uriApi(path),
      headers: _authService.entetesAutorisation,
    ),
  );
}
