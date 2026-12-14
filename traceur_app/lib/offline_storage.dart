import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'auth_service.dart';
import 'native/canaux.dart';

abstract interface class OfflineStorageDriver {
  Future<Object?> read(String scope, String key);
  Future<void> write(String scope, String key, Object? value);
  Future<void> delete(String scope, String key);
  Future<Map<String, Object?>> readAll(String scope, String prefix);
}

class _NativeOfflineStorageDriver implements OfflineStorageDriver {
  const _NativeOfflineStorageDriver();

  @override
  Future<Object?> read(String scope, String key) =>
      CanauxNatifs.lireDonneeHorsLigne(scope, key);

  @override
  Future<void> write(String scope, String key, Object? value) =>
      CanauxNatifs.ecrireDonneeHorsLigne(scope, key, value);

  @override
  Future<void> delete(String scope, String key) =>
      CanauxNatifs.supprimerDonneeHorsLigne(scope, key);

  @override
  Future<Map<String, Object?>> readAll(String scope, String prefix) =>
      CanauxNatifs.lireToutesDonneesHorsLigne(scope, prefix);
}

class OfflineStorage {
  OfflineStorage({OfflineStorageDriver? driver, this.scopeForTesting})
    : _driver = driver ?? const _NativeOfflineStorageDriver();

  static final instance = OfflineStorage();

  final OfflineStorageDriver _driver;
  final String Function()? scopeForTesting;
  static const _ancienStockage = FlutterSecureStorage();

  String get _scope {
    final scope = scopeForTesting?.call();
    if (scope != null) return scope;
    final utilisateur = AuthService.instance.utilisateur;
    if (utilisateur == null) {
      throw const ErreurApi(
        'Connectez-vous pour accéder aux données hors connexion.',
      );
    }
    return '${utilisateur.numeroClient}:${utilisateur.id}';
  }

  Future<Object?> lireJson(String nom) => _driver.read(_scope, nom);

  Future<void> ecrireJson(String nom, Object? valeur) =>
      _driver.write(_scope, nom, valeur);

  Future<void> supprimer(String nom) => _driver.delete(_scope, nom);

  Future<Map<String, Object?>> lireJsonAvecPrefixe(String nomPrefixe) =>
      _driver.readAll(_scope, nomPrefixe);

  Future<void> migrerAnciennesDonnees() async {
    final scope = _scope;
    final prefixe =
        'traceur_offline_'
        '${base64Url.encode(utf8.encode(scope)).replaceAll('=', '')}_';
    final anciennesValeurs = await _ancienStockage.readAll();
    final donnees = <String, String>{
      for (final entree in anciennesValeurs.entries)
        if (entree.key.startsWith(prefixe))
          entree.key.substring(prefixe.length): entree.value,
    };
    if (donnees.isEmpty) return;

    await CanauxNatifs.importerAnciennesDonneesHorsLigne(scope, donnees);
    for (final cle in anciennesValeurs.keys) {
      if (cle.startsWith(prefixe)) {
        await _ancienStockage.delete(key: cle);
      }
    }
  }
}
