import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:traceur_app/lstm_page.dart';
import 'package:traceur_app/offline_storage.dart';
import 'package:traceur_app/services/historique_service.dart';

class _MemoryOfflineStorage implements OfflineStorageDriver {
  final Map<String, Object?> valeurs = {};

  @override
  Future<Object?> read(String scope, String key) async =>
      valeurs['$scope\u0000$key'];

  @override
  Future<void> write(String scope, String key, Object? value) async {
    valeurs['$scope\u0000$key'] = value;
  }

  @override
  Future<void> delete(String scope, String key) async {
    valeurs.remove('$scope\u0000$key');
  }

  @override
  Future<Map<String, Object?>> readAll(String scope, String prefix) async {
    final start = '$scope\u0000';
    return {
      for (final entry in valeurs.entries)
        if (entry.key.startsWith('$start$prefix'))
          entry.key.substring(start.length): entry.value,
    };
  }
}

class _ControlledHttpClient extends http.BaseClient {
  _ControlledHttpClient(this.repondre);

  final Future<http.StreamedResponse> Function(http.BaseRequest) repondre;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      repondre(request);
}

void main() {
  test('l’historique d’activité est relu du cache quand le serveur est indisponible', () async {
    var statut = 200;
    final stockage = OfflineStorage(
      driver: _MemoryOfflineStorage(),
      scopeForTesting: () => 'ferme:utilisateur',
    );
    final client = _ControlledHttpClient((_) async {
      return http.StreamedResponse(
        Stream<Uint8List>.value(
          Uint8List.fromList(
            utf8.encode(
              jsonEncode({
                'animal_id': 'collier01',
                'statut': 'normal',
                'heures_valides': 1,
                'points': [
                  {
                    'heure': '2026-11-22T22:00:00',
                    'valide': true,
                    'pas': 10,
                    'pas_attendus': 12,
                  },
                ],
              }),
            ),
          ),
        ),
        statut,
      );
    });
    final service = HistoriqueService(client: client, stockage: stockage);
    addTearDown(service.close);

    final enLigneResultat = await service.charger('collier01');
    statut = 503;
    final horsLigneResultat = await service.charger('collier01');

    expect(enLigneResultat.points, hasLength(1));
    expect(horsLigneResultat.points, hasLength(1));
    expect(horsLigneResultat.points.single.pas, 10);
  });

  test(
    'les événements LSTM restent consultables après une perte réseau',
    () async {
      var enLigne = true;
      var statut = 200;
      final stockage = OfflineStorage(
        driver: _MemoryOfflineStorage(),
        scopeForTesting: () => 'ferme:utilisateur',
      );
      final client = _ControlledHttpClient((_) async {
        if (!enLigne) throw http.ClientException('hors ligne');
        return http.StreamedResponse(
          Stream<Uint8List>.value(
            Uint8List.fromList(
              utf8.encode(
                jsonEncode([
                  {
                    'animal_id': 'troupeau_principal',
                    'nom_trajectoire': 'Troupeau principal',
                    'instant_local': '2026-11-22T22:00:00',
                    'erreur_m': 198.9,
                    'seuil_m': 100.0,
                    'reel_lat': 36.8,
                    'reel_lon': 10.1,
                    'prevu_lat': 36.81,
                    'prevu_lon': 10.11,
                  },
                ]),
              ),
            ),
          ),
          statut,
        );
      });

      final enLigneResultat = await chargerEvenementsLstm(
        client: client,
        stockage: stockage,
      );
      enLigne = false;
      final horsLigneResultat = await chargerEvenementsLstm(
        client: client,
        stockage: stockage,
      );
      enLigne = true;
      statut = 503;
      final serveurIndisponibleResultat = await chargerEvenementsLstm(
        client: client,
        stockage: stockage,
      );

      expect(enLigneResultat, hasLength(1));
      expect(horsLigneResultat.single.nomTrajectoire, 'Troupeau principal');
      expect(horsLigneResultat.single.reelLat, 36.8);
      expect(horsLigneResultat.single.prevuLon, 10.11);
      expect(serveurIndisponibleResultat, hasLength(1));
      expect(serveurIndisponibleResultat.single.ecartM, 198.9);
    },
  );
}
