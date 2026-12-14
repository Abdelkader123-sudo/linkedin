import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/auth_service.dart';
import 'package:traceur_app/offline_storage.dart';
import 'package:traceur_app/utilisateurs_cache_service.dart';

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

Utilisateur _utilisateur(String nom) => Utilisateur(
  id: 'user-1',
  nom: nom,
  prenom: 'Test',
  residence: '',
  telephone: '',
  role: 'utilisateur',
  numeroClient: 'client-1',
  biometrieActivee: false,
  pagesAutorisees: const ['map'],
);

void main() {
  test(
    'la liste des utilisateurs reste disponible hors ligne et se synchronise',
    () async {
      final stockage = OfflineStorage(
        driver: _MemoryOfflineStorage(),
        scopeForTesting: () => 'client:proprietaire',
      );
      var enLigne = true;
      var nomActuel = 'Avant';
      final service = UtilisateursCacheService(
        stockage: stockage,
        chargerEnLigne: () async {
          if (!enLigne) throw const ErreurConnexionApi();
          return [_utilisateur(nomActuel)];
        },
      );

      expect((await service.lister()).single.nom, 'Avant');
      enLigne = false;
      expect((await service.lister()).single.nom, 'Avant');

      enLigne = true;
      nomActuel = 'Après';
      expect((await service.lister()).single.nom, 'Après');
      enLigne = false;
      expect((await service.lister()).single.nom, 'Après');
    },
  );
}
