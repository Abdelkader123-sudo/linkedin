import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/offline_storage.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('traceur_app/offline_storage');

  test(
    'les enregistrements structurés sont transmis au stockage natif',
    () async {
      final valeurs = <String, Object?>{};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            final arguments = Map<Object?, Object?>.from(call.arguments as Map);
            final scope = arguments['scope'] as String;
            final key = arguments['key'] as String?;
            final scopedKey = '$scope\u0000$key';
            switch (call.method) {
              case 'write':
                valeurs[scopedKey] = arguments['value'];
                return null;
              case 'read':
                return valeurs[scopedKey];
              case 'readAll':
                final prefix = arguments['prefix'] as String;
                final start = '$scope\u0000';
                return {
                  for (final entry in valeurs.entries)
                    if (entry.key.startsWith('$start$prefix'))
                      entry.key.substring(start.length): entry.value,
                };
              case 'delete':
                valeurs.remove(scopedKey);
                return null;
              default:
                throw MissingPluginException('Méthode inattendue.');
            }
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      final stockage = OfflineStorage(
        scopeForTesting: () => 'ferme:utilisateur',
      );
      final donnees = {
        'position': [36.8, 10.1],
      };

      await stockage.ecrireJson('positions', donnees);

      expect(valeurs.values.single, isA<Map<Object?, Object?>>());
      expect(await stockage.lireJson('positions'), donnees);
    },
  );

  test('les données hors connexion sont isolées par compte', () async {
    final driver = _MemoryOfflineStorage();
    final compteA = OfflineStorage(
      driver: driver,
      scopeForTesting: () => 'ferme-a:utilisateur-a',
    );
    final compteB = OfflineStorage(
      driver: driver,
      scopeForTesting: () => 'ferme-b:utilisateur-b',
    );

    await compteA.ecrireJson('positions', [
      {'animal_id': 'animal-1'},
    ]);

    expect(await compteA.lireJson('positions'), [
      {'animal_id': 'animal-1'},
    ]);
    expect(await compteB.lireJson('positions'), isNull);
  });

  test('la lecture par préfixe retourne les saisies en attente', () async {
    final stockage = OfflineStorage(
      driver: _MemoryOfflineStorage(),
      scopeForTesting: () => 'ferme:utilisateur',
    );
    await stockage.ecrireJson('sante_en_attente_event-1', {'id': 'event-1'});
    await stockage.ecrireJson('sante_cache_animal-1', []);

    expect(await stockage.lireJsonAvecPrefixe('sante_en_attente_'), {
      'sante_en_attente_event-1': {'id': 'event-1'},
    });
  });
}
