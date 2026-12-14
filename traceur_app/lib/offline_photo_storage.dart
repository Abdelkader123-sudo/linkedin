import 'dart:typed_data';

import 'auth_service.dart';
import 'native/canaux.dart';

class OfflinePhotoStorage {
  OfflinePhotoStorage({this.scopeForTesting});

  static final instance = OfflinePhotoStorage();

  final String Function()? scopeForTesting;

  Future<void> ecrire(String animalId, List<int> contenu) =>
      CanauxNatifs.ecrirePhotoHorsLigne(
        scope: _scope,
        animalId: animalId,
        bytes: Uint8List.fromList(contenu),
      );

  Future<Uint8List?> lire(String animalId) =>
      CanauxNatifs.lirePhotoHorsLigne(scope: _scope, animalId: animalId);

  Future<void> supprimer(String animalId) =>
      CanauxNatifs.supprimerPhotoHorsLigne(scope: _scope, animalId: animalId);

  String get _scope {
    final utilisateur = AuthService.instance.utilisateur;
    return scopeForTesting?.call() ??
        (utilisateur == null
            ? throw const ErreurApi(
                'Connectez-vous pour accéder aux photos hors connexion.',
              )
            : '${utilisateur.numeroClient}:${utilisateur.id}');
  }
}
