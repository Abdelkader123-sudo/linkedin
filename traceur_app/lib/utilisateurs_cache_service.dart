import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'auth_service.dart';
import 'offline_storage.dart';

typedef ChargerUtilisateurs = Future<List<Utilisateur>> Function();

class UtilisateursCacheService {
  UtilisateursCacheService({
    ChargerUtilisateurs? chargerEnLigne,
    OfflineStorage? stockage,
  }) : _chargerEnLigne =
           chargerEnLigne ?? AuthService.instance.listerUtilisateurs,
       _stockage = stockage ?? OfflineStorage.instance;

  static const _cleCache = 'gestion_utilisateurs';

  final ChargerUtilisateurs _chargerEnLigne;
  final OfflineStorage _stockage;

  Future<List<Utilisateur>> lister() async {
    try {
      final utilisateurs = await _chargerEnLigne();
      await enregistrerCache(utilisateurs);
      return utilisateurs;
    } on ErreurConnexionApi {
      final cache = await _stockage.lireJson(_cleCache);
      if (cache == null) rethrow;
      if (cache is! List) {
        throw const FormatException('Le cache des utilisateurs est invalide.');
      }
      return cache
          .map(
            (element) => Utilisateur.fromJson(
              _objetJson(element, 'Un utilisateur enregistré est invalide.'),
            ),
          )
          .toList();
    }
  }

  Future<void> enregistrerCache(List<Utilisateur> utilisateurs) async {
    try {
      await _stockage.ecrireJson(
        _cleCache,
        utilisateurs.map((utilisateur) => utilisateur.toJson()).toList(),
      );
    } on PlatformException catch (erreur) {
      debugPrint(
        'Écriture du cache des utilisateurs impossible : ${erreur.message}',
      );
    } on MissingPluginException catch (erreur) {
      debugPrint(
        'Canal du cache des utilisateurs indisponible : ${erreur.message}',
      );
    } on ErreurApi catch (erreur) {
      debugPrint('Écriture du cache des utilisateurs impossible : $erreur');
    }
  }

  Map<String, dynamic> _objetJson(dynamic valeur, String message) {
    if (valeur is! Map) throw FormatException(message);
    return Map<String, dynamic>.from(valeur);
  }
}
