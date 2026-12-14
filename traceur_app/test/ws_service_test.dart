import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/offline_storage.dart';
import 'package:traceur_app/ws_service.dart';

class _MemoryOfflineStorage implements OfflineStorageDriver {
  final Map<String, Object?> valeurs = {};
  Duration delaiLecture = Duration.zero;

  @override
  Future<Object?> read(String scope, String key) async {
    if (delaiLecture > Duration.zero) {
      await Future<void>.delayed(delaiLecture);
    }
    return valeurs['$scope\u0000$key'];
  }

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

void main() {
  test('le widget compte les animaux distincts avec des alertes actives', () {
    expect(
      WsService.compterAlertesActives([
        {'animal_id': 'animal-1', 'type': 'immobilite'},
        {'animal_id': 'animal-1', 'type': 'hors_pature'},
        {'animal_id': 'animal-2', 'type': 'collier_silencieux'},
        {'animal_id': 'animal-3', 'type': 'sortie_zone', 'resolue': true},
      ]),
      2,
    );
  });

  test(
    'les synchronisations concurrentes attendent la restauration du cache',
    () async {
      final driver = _MemoryOfflineStorage()
        ..delaiLecture = const Duration(milliseconds: 10);
      final stockage = OfflineStorage(
        driver: driver,
        scopeForTesting: () => 'client:utilisateur',
      );
      final alerte = {'animal_id': 'animal-1', 'type': 'collier_silencieux'};
      await stockage.ecrireJson('alertes', [alerte]);
      final service = WsService(stockage: stockage);
      addTearDown(service.dispose);

      final premierChargement = service.chargerCachePourTests();
      await Future<void>.delayed(Duration.zero);
      await service.chargerCachePourTests();

      expect(service.alertes, [alerte]);
      await premierChargement;
    },
  );

  test(
    'un état initial sans zone ne supprime pas la zone mise en cache',
    () async {
      final driver = _MemoryOfflineStorage();
      final stockage = OfflineStorage(
        driver: driver,
        scopeForTesting: () => 'client:utilisateur',
      );
      final sommets = [
        {'latitude': 36.7, 'longitude': 3.1},
        {'latitude': 36.71, 'longitude': 3.1},
        {'latitude': 36.71, 'longitude': 3.11},
      ];
      final zone = {
        'coordinates': sommets,
        'name': 'Zone de pâturage',
        'mode': 'manuel',
        'marge_m': 10,
      };
      final premierService = WsService(stockage: stockage);
      addTearDown(premierService.dispose);
      premierService.traiterMessagePourTests({
        'type': 'etat',
        'positions': [],
        'alertes_actives': [],
        'troupeau': null,
        'pature': zone,
      });
      await Future<void>.delayed(Duration.zero);
      expect(await stockage.lireJson('pature'), isNotNull);

      final service = WsService(stockage: stockage);
      addTearDown(service.dispose);
      await service.chargerCachePourTests();
      service.traiterMessagePourTests({
        'type': 'etat',
        'positions': [],
        'alertes_actives': [],
        'troupeau': null,
        'pature': null,
      });

      expect(service.pature, sommets);
      expect(await stockage.lireJson('pature'), isNotNull);
    },
  );

  test(
    'un événement explicite de suppression efface la zone en cache',
    () async {
      final stockage = OfflineStorage(
        driver: _MemoryOfflineStorage(),
        scopeForTesting: () => 'client:utilisateur',
      );
      await stockage.ecrireJson('pature', {
        'coordinates': [
          {'latitude': 36.7, 'longitude': 3.1},
          {'latitude': 36.71, 'longitude': 3.1},
          {'latitude': 36.71, 'longitude': 3.11},
        ],
        'name': 'Zone de pâturage',
      });
      final service = WsService(stockage: stockage);
      addTearDown(service.dispose);
      await service.chargerCachePourTests();

      service.traiterMessagePourTests({'type': 'pature', 'data': null});
      await Future<void>.delayed(Duration.zero);

      expect(service.pature, isNull);
      expect(await stockage.lireJson('pature'), isNull);
    },
  );

  test(
    'les alertes actives sont restaurées et actualisées hors connexion',
    () async {
      final stockage = OfflineStorage(
        driver: _MemoryOfflineStorage(),
        scopeForTesting: () => 'client:utilisateur',
      );
      final alerte = {
        'animal_id': 'animal-1',
        'type': 'collier_silencieux',
        'resolue': false,
        'timestamp': '2026-11-20T10:00:00Z',
      };
      final premierService = WsService(stockage: stockage);
      addTearDown(premierService.dispose);
      premierService.traiterMessagePourTests({
        'type': 'etat',
        'positions': [],
        'alertes_actives': [alerte],
        'troupeau': null,
        'pature': null,
      });
      await Future<void>.delayed(Duration.zero);

      final serviceHorsLigne = WsService(stockage: stockage);
      addTearDown(serviceHorsLigne.dispose);
      await serviceHorsLigne.chargerCachePourTests();
      expect(serviceHorsLigne.alertes, [alerte]);

      serviceHorsLigne.traiterMessagePourTests({
        'type': 'alerte_resolue',
        'data': {'animal_id': 'animal-1', 'type': 'collier_silencieux'},
      });
      await Future<void>.delayed(Duration.zero);
      expect(serviceHorsLigne.alertes, isEmpty);
      expect(await stockage.lireJson('alertes'), isEmpty);
    },
  );

  test(
    'une analyse temporairement absente conserve les groupes calculés',
    () async {
      final stockage = OfflineStorage(
        driver: _MemoryOfflineStorage(),
        scopeForTesting: () => 'client:utilisateur',
      );
      final service = WsService(stockage: stockage);
      addTearDown(service.dispose);
      await service.chargerCachePourTests();
      final troupeau = {
        'statut': 'ok',
        'grand_troupeau': {
          'animaux': ['animal-1', 'animal-2'],
        },
        'autres_groupes': const [],
      };

      service.traiterMessagePourTests({
        'type': 'etat',
        'positions': [
          {'animal_id': 'animal-1', 'lat': 36.8, 'lon': 10.1},
        ],
        'alertes_actives': [],
        'troupeau': troupeau,
        'pature': null,
      });
      service.traiterMessagePourTests({
        'type': 'etat',
        'positions': [
          {'animal_id': 'animal-1', 'lat': 36.8, 'lon': 10.1},
          {'animal_id': 'animal-2', 'lat': 36.81, 'lon': 10.11},
        ],
        'alertes_actives': [],
        'troupeau': null,
        'pature': null,
      });
      service.traiterMessagePourTests({
        'type': 'troupeau',
        'data': {'statut': 'calcul_en_cours'},
      });
      service.traiterMessagePourTests({
        'type': 'etat',
        'positions': [],
        'alertes_actives': [],
        'troupeau': {
          'statut': "pas assez d'animaux actifs",
          'animaux_actifs': 1,
        },
        'pature': null,
      });

      expect(service.troupeau, troupeau);
      expect(await stockage.lireJson('troupeau'), troupeau);
    },
  );
}
