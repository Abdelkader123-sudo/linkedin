import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:traceur_app/meteo_service.dart';

Map<String, dynamic> _reponseMeteo() => {
  'current': {
    'time': '2026-11-27T16:00',
    'temperature_2m': 18.4,
    'apparent_temperature': 17.8,
    'relative_humidity_2m': 62,
    'is_day': 1,
    'precipitation': 0.1,
    'weather_code': 2,
    'wind_speed_10m': 12.5,
  },
  'daily': {
    'weather_code': [2],
    'temperature_2m_max': [20.0],
    'temperature_2m_min': [11.0],
  },
};

void main() {
  test(
    'demande les prévisions du jour pour les coordonnées GPS reçues',
    () async {
      Uri? uriRecu;
      final service = MeteoService.pourTests(
        chargerPosition: () async =>
            const CoordonneesMeteo(latitude: 36.8, longitude: 10.1),
        envoyerRequete: (uri) async {
          uriRecu = uri;
          return http.Response(
            jsonEncode(_reponseMeteo()),
            200,
            headers: {'content-type': 'application/json'},
          );
        },
      );

      final meteo = await service.chargerMeteoDuJour();

      expect(uriRecu?.host, 'api.open-meteo.com');
      expect(uriRecu?.path, '/v1/forecast');
      expect(uriRecu?.queryParameters['latitude'], '36.8');
      expect(uriRecu?.queryParameters['longitude'], '10.1');
      expect(uriRecu?.queryParameters['timezone'], 'auto');
      expect(uriRecu?.queryParameters['forecast_days'], '1');
      expect(meteo.temperature, 18.4);
      expect(meteo.temperatureMax, 20);
      expect(meteo.temperatureMin, 11);
      expect(meteo.humidite, 62);
      expect(meteo.codeTemps, 2);
    },
  );

  test('signale explicitement les erreurs du service météo', () async {
    final service = MeteoService.pourTests(
      chargerPosition: () async =>
          const CoordonneesMeteo(latitude: 36.8, longitude: 10.1),
      envoyerRequete: (_) async => http.Response('', 503),
    );

    await expectLater(
      service.chargerMeteoDuJour(),
      throwsA(
        isA<MeteoException>().having(
          (erreur) => erreur.erreur,
          'erreur',
          MeteoErreur.api,
        ),
      ),
    );
  });
}
