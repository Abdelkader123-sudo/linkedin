import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

enum MeteoErreur {
  gpsDesactive,
  permissionRefusee,
  permissionRefuseeDefinitivement,
  positionIndisponible,
  connexion,
  api,
  donneesInvalides,
  reglagesIndisponibles,
}

class MeteoException implements Exception {
  const MeteoException(this.erreur);

  final MeteoErreur erreur;
}

class CoordonneesMeteo {
  const CoordonneesMeteo({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

class MeteoJour {
  const MeteoJour({
    required this.heure,
    required this.temperature,
    required this.temperatureRessentie,
    required this.temperatureMax,
    required this.temperatureMin,
    required this.humidite,
    required this.vitesseVent,
    required this.precipitations,
    required this.codeTemps,
    required this.estJour,
  });

  final DateTime heure;
  final double temperature;
  final double temperatureRessentie;
  final double temperatureMax;
  final double temperatureMin;
  final int humidite;
  final double vitesseVent;
  final double precipitations;
  final int codeTemps;
  final bool estJour;

  factory MeteoJour.fromOpenMeteoJson(Map<String, dynamic> json) {
    final actuelBrut = json['current'];
    final journeeBrute = json['daily'];
    if (actuelBrut is! Map || journeeBrute is! Map) {
      throw const FormatException('Les données météo sont incomplètes.');
    }
    final actuel = Map<String, dynamic>.from(actuelBrut);
    final journee = Map<String, dynamic>.from(journeeBrute);
    final heure = actuel['time'];
    final humidite = actuel['relative_humidity_2m'];
    final estJour = actuel['is_day'];
    final codeTemps = actuel['weather_code'];
    if (heure is! String ||
        humidite is! num ||
        !humidite.isFinite ||
        humidite < 0 ||
        humidite > 100 ||
        estJour is! num ||
        (estJour != 0 && estJour != 1) ||
        codeTemps is! num ||
        !codeTemps.isFinite ||
        codeTemps < 0 ||
        codeTemps != codeTemps.round()) {
      throw const FormatException('Les données météo sont invalides.');
    }

    return MeteoJour(
      heure: DateTime.parse(heure),
      temperature: _lireNombre(actuel, 'temperature_2m'),
      temperatureRessentie: _lireNombre(actuel, 'apparent_temperature'),
      temperatureMax: _lirePremierNombre(journee, 'temperature_2m_max'),
      temperatureMin: _lirePremierNombre(journee, 'temperature_2m_min'),
      humidite: humidite.toInt(),
      vitesseVent: _lireNombre(actuel, 'wind_speed_10m'),
      precipitations: _lireNombre(actuel, 'precipitation'),
      codeTemps: codeTemps.toInt(),
      estJour: estJour == 1,
    );
  }
}

double _lireNombre(Map<String, dynamic> source, String cle) {
  final valeur = source[cle];
  if (valeur is! num || !valeur.isFinite) {
    throw FormatException('La valeur météo "$cle" est invalide.');
  }
  return valeur.toDouble();
}

double _lirePremierNombre(Map<String, dynamic> source, String cle) {
  final valeurs = source[cle];
  if (valeurs is! List || valeurs.isEmpty || valeurs.first is! num) {
    throw FormatException('La valeur météo "$cle" est absente.');
  }
  final valeur = valeurs.first as num;
  if (!valeur.isFinite) {
    throw FormatException('La valeur météo "$cle" est invalide.');
  }
  return valeur.toDouble();
}

typedef ChargerPositionMeteo = Future<CoordonneesMeteo> Function();
typedef EnvoyerRequeteMeteo = Future<http.Response> Function(Uri uri);

class MeteoService {
  MeteoService._()
    : _chargerPosition = _obtenirPosition,
      _envoyerRequete = _envoyerRequeteHttp;

  @visibleForTesting
  factory MeteoService.pourTests({
    required ChargerPositionMeteo chargerPosition,
    required EnvoyerRequeteMeteo envoyerRequete,
  }) => MeteoService._custom(chargerPosition, envoyerRequete);

  MeteoService._custom(this._chargerPosition, this._envoyerRequete);

  static final instance = MeteoService._();

  final ChargerPositionMeteo _chargerPosition;
  final EnvoyerRequeteMeteo _envoyerRequete;

  Future<MeteoJour> chargerMeteoDuJour() async {
    final position = await _chargerPosition();
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': position.latitude.toString(),
      'longitude': position.longitude.toString(),
      'current':
          'temperature_2m,relative_humidity_2m,apparent_temperature,is_day,'
          'precipitation,weather_code,wind_speed_10m',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min',
      'timezone': 'auto',
      'forecast_days': '1',
      'temperature_unit': 'celsius',
      'wind_speed_unit': 'kmh',
      'precipitation_unit': 'mm',
    });

    late final http.Response response;
    try {
      response = await _envoyerRequete(uri)
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const MeteoException(MeteoErreur.connexion);
    } on http.ClientException {
      throw const MeteoException(MeteoErreur.connexion);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const MeteoException(MeteoErreur.api);
    }

    try {
      final contenu = jsonDecode(utf8.decode(response.bodyBytes));
      if (contenu is! Map) {
        throw const FormatException('La réponse météo est invalide.');
      }
      return MeteoJour.fromOpenMeteoJson(Map<String, dynamic>.from(contenu));
    } on FormatException {
      throw const MeteoException(MeteoErreur.donneesInvalides);
    }
  }

  Future<void> ouvrirReglagesGps() async {
    try {
      final ouvert = await Geolocator.openLocationSettings();
      if (!ouvert) await ouvrirReglagesApplication();
    } on PlatformException {
      throw const MeteoException(MeteoErreur.reglagesIndisponibles);
    } on MissingPluginException {
      throw const MeteoException(MeteoErreur.reglagesIndisponibles);
    }
  }

  Future<void> ouvrirReglagesApplication() async {
    try {
      final ouvert = await Geolocator.openAppSettings();
      if (!ouvert) {
        throw const MeteoException(MeteoErreur.reglagesIndisponibles);
      }
    } on PlatformException {
      throw const MeteoException(MeteoErreur.reglagesIndisponibles);
    } on MissingPluginException {
      throw const MeteoException(MeteoErreur.reglagesIndisponibles);
    }
  }

  static Future<http.Response> _envoyerRequeteHttp(Uri uri) => http.get(uri);

  static Future<CoordonneesMeteo> _obtenirPosition() async {
    late final bool gpsActif;
    try {
      gpsActif = await Geolocator.isLocationServiceEnabled();
    } on PlatformException {
      throw const MeteoException(MeteoErreur.positionIndisponible);
    }
    if (!gpsActif) {
      throw const MeteoException(MeteoErreur.gpsDesactive);
    }

    late final LocationPermission autorisation;
    try {
      var statut = await Geolocator.checkPermission();
      if (statut == LocationPermission.denied ||
          statut == LocationPermission.unableToDetermine) {
        statut = await Geolocator.requestPermission();
      }
      autorisation = statut;
    } on PlatformException {
      throw const MeteoException(MeteoErreur.positionIndisponible);
    } on MissingPluginException {
      throw const MeteoException(MeteoErreur.positionIndisponible);
    }
    if (autorisation == LocationPermission.deniedForever) {
      throw const MeteoException(MeteoErreur.permissionRefuseeDefinitivement);
    }
    if (autorisation == LocationPermission.denied ||
        autorisation == LocationPermission.unableToDetermine) {
      throw const MeteoException(MeteoErreur.permissionRefusee);
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!position.latitude.isFinite ||
          !position.longitude.isFinite ||
          position.latitude < -90 ||
          position.latitude > 90 ||
          position.longitude < -180 ||
          position.longitude > 180) {
        throw const MeteoException(MeteoErreur.positionIndisponible);
      }
      return CoordonneesMeteo(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } on TimeoutException {
      throw const MeteoException(MeteoErreur.positionIndisponible);
    } on LocationServiceDisabledException {
      throw const MeteoException(MeteoErreur.gpsDesactive);
    } on PermissionDeniedException {
      throw const MeteoException(MeteoErreur.permissionRefusee);
    } on PlatformException {
      throw const MeteoException(MeteoErreur.positionIndisponible);
    }
  }
}
