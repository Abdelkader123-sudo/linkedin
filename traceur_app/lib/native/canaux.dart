import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class CanauxNatifs {
  CanauxNatifs._();

  static const MethodChannel _methodes = MethodChannel(
    'traceur_app/notifications',
  );
  static const MethodChannel _methodesWidget = MethodChannel(
    'traceur_app/widget',
  );
  static const EventChannel _evenementsNotification = EventChannel(
    'traceur_app/notifications/open_events',
  );
  static const MethodChannel _methodesHorsLigne = MethodChannel(
    'traceur_app/offline_storage',
  );
  static const MethodChannel _methodesContrat = MethodChannel(
    'traceur_app/sales_contract',
  );
  static const MethodChannel _methodesPresence = MethodChannel(
    'traceur_app/work_presence',
  );
  static const MethodChannel _methodesSms = MethodChannel('sms/recus');
  static const EventChannel _evenementsSms = EventChannel('sms/recus/events');

  static bool get disponible =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<Object?> lireDonneeHorsLigne(String scope, String cle) =>
      _methodesHorsLigne.invokeMethod<Object?>('read', {
        'scope': scope,
        'key': cle,
      });

  static Future<void> ecrireDonneeHorsLigne(
    String scope,
    String cle,
    Object? valeur,
  ) async {
    await _methodesHorsLigne.invokeMethod<void>('write', {
      'scope': scope,
      'key': cle,
      'value': valeur,
    });
  }

  static Future<void> supprimerDonneeHorsLigne(String scope, String cle) async {
    await _methodesHorsLigne.invokeMethod<void>('delete', {
      'scope': scope,
      'key': cle,
    });
  }

  static Future<Map<String, Object?>> lireToutesDonneesHorsLigne(
    String scope,
    String prefixe,
  ) async {
    final valeurs = await _methodesHorsLigne.invokeMapMethod<String, Object?>(
      'readAll',
      {'scope': scope, 'prefix': prefixe},
    );
    return valeurs ?? const {};
  }

  static Future<void> importerAnciennesDonneesHorsLigne(
    String scope,
    Map<String, String> valeurs,
  ) async {
    await _methodesHorsLigne.invokeMethod<void>('importLegacy', {
      'scope': scope,
      'values': valeurs,
    });
  }

  static Future<String?> lirePreferenceString(String cle) => _methodesHorsLigne
      .invokeMethod<String>('readPreferenceString', {'key': cle});

  static Future<void> ecrirePreferenceString(String cle, String valeur) async {
    await _methodesHorsLigne.invokeMethod<void>('writePreferenceString', {
      'key': cle,
      'value': valeur,
    });
  }

  static Future<bool?> lirePreferenceBoolean(String cle) => _methodesHorsLigne
      .invokeMethod<bool>('readPreferenceBoolean', {'key': cle});

  static Future<void> ecrirePreferenceBoolean(String cle, bool valeur) async {
    await _methodesHorsLigne.invokeMethod<void>('writePreferenceBoolean', {
      'key': cle,
      'value': valeur,
    });
  }

  static Future<double?> lirePreferenceDouble(String cle) =>
      _methodesHorsLigne.invokeMethod<double>('readPreferenceDouble', {
        'key': cle,
      });

  static Future<void> ecrirePreferenceDouble(String cle, double valeur) async {
    await _methodesHorsLigne.invokeMethod<void>('writePreferenceDouble', {
      'key': cle,
      'value': valeur,
    });
  }

  static Future<Uint8List?> lirePhotoHorsLigne({
    required String scope,
    required String animalId,
  }) => _methodesHorsLigne.invokeMethod<Uint8List>('readPhoto', {
    'scope': scope,
    'animalId': animalId,
  });

  static Future<void> ecrirePhotoHorsLigne({
    required String scope,
    required String animalId,
    required Uint8List bytes,
  }) async {
    await _methodesHorsLigne.invokeMethod<void>('writePhoto', {
      'scope': scope,
      'animalId': animalId,
      'bytes': bytes,
    });
  }

  static Future<void> supprimerPhotoHorsLigne({
    required String scope,
    required String animalId,
  }) async {
    await _methodesHorsLigne.invokeMethod<void>('deletePhoto', {
      'scope': scope,
      'animalId': animalId,
    });
  }

  static Future<Uint8List?> chargerTuileCarteHorsLigne(String url) =>
      _methodesHorsLigne.invokeMethod<Uint8List>('loadMapTile', {'url': url});

  static Future<void> imprimerContratVente(Map<String, Object?> contrat) async {
    if (!disponible) {
      throw PlatformException(
        code: 'contract_pdf_not_supported',
        message: 'La création du PDF est disponible uniquement sur Android.',
      );
    }
    try {
      await _methodesContrat.invokeMethod<void>('printSaleContract', contrat);
    } on MissingPluginException catch (error) {
      throw PlatformException(
        code: 'contract_pdf_channel_unavailable',
        message: 'Le service PDF Android est indisponible. Reconstruisez puis réinstallez l’application.',
        details: error.message,
      );
    }
  }

  static Future<void> demarrerSuiviPresence({
    required String journeeId,
    required String urlPresence,
  }) async {
    if (!disponible) {
      throw PlatformException(
        code: 'work_presence_not_supported',
        message: 'Le suivi de présence est disponible uniquement sur Android.',
      );
    }
    await _methodesPresence.invokeMethod<void>('start', {
      'journeeId': journeeId,
      'urlPresence': urlPresence,
    });
  }

  static Future<void> arreterSuiviPresence() async {
    if (!disponible) return;
    await _methodesPresence.invokeMethod<void>('stop');
  }

  static Future<bool> suiviPresenceActif() async {
    if (!disponible) return false;
    return await _methodesPresence.invokeMethod<bool>('isRunning') ?? false;
  }

  static Future<Map<String, Object?>> positionActuelle() async {
    if (!disponible) {
      throw PlatformException(
        code: 'work_presence_not_supported',
        message: 'La position est disponible uniquement sur Android.',
      );
    }
    final position = await _methodesPresence.invokeMapMethod<String, Object?>(
      'currentLocation',
    );
    if (position == null) {
      throw PlatformException(
        code: 'work_presence_location_unavailable',
        message: 'La position actuelle est indisponible.',
      );
    }
    return position;
  }

  static Future<void> ouvrirReglagesLocalisation() async {
    if (!disponible) {
      throw PlatformException(
        code: 'work_presence_not_supported',
        message: 'Les réglages de localisation sont disponibles sur Android.',
      );
    }
    await _methodesPresence.invokeMethod<void>('openLocationSettings');
  }

  static Future<T?> _appeler<T>(
    String methode, [
    Map<String, Object?>? arguments,
  ]) async {
    try {
      return await _methodes.invokeMethod<T>(methode, arguments);
    } on MissingPluginException catch (erreur) {
      throw PlatformException(
        code: 'notifications_channel_unavailable',
        message:
            'Le canal natif des notifications est indisponible. '
            'Vérifiez que l’application Android a été reconstruite et réinstallée.',
        details: erreur.message,
      );
    }
  }

  static Future<T?> _appelerWidget<T>(
    String methode, [
    Map<String, Object?>? arguments,
  ]) async {
    try {
      return await _methodesWidget.invokeMethod<T>(methode, arguments);
    } on MissingPluginException catch (erreur) {
      throw PlatformException(
        code: 'widget_channel_unavailable',
        message:
            'Le canal natif du widget est indisponible. '
            'Reconstruisez puis réinstallez l’application Android.',
        details: erreur.message,
      );
    }
  }

  static Future<void> enregistrerAuthentificationWidget({
    required String urlAlertes,
    required String urlRenouvellement,
    required String jeton,
    required String jetonRenouvellement,
  }) async {
    if (!disponible) return;
    await _appelerWidget<void>('saveAuth', {
      'urlAlertes': urlAlertes,
      'urlRenouvellement': urlRenouvellement,
      'jeton': jeton,
      'jetonRenouvellement': jetonRenouvellement,
    });
  }

  static Future<Map<String, String>?> lireAuthentificationWidget() async {
    if (!disponible) return null;
    final valeurs = await _methodesWidget.invokeMapMethod<Object?, Object?>(
      'readAuth',
    );
    if (valeurs == null) return null;
    final resultat = <String, String>{};
    for (final cle in const [
      'urlAlertes',
      'urlRenouvellement',
      'jeton',
      'jetonRenouvellement',
    ]) {
      final valeur = valeurs[cle];
      if (valeur is! String || valeur.isEmpty) return null;
      resultat[cle] = valeur;
    }
    return resultat;
  }

  static Future<int> actualiserWidgetAlertes({
    required int nombreAlertes,
    required String urlAlertes,
    required String urlRenouvellement,
    required String jeton,
    required String jetonRenouvellement,
  }) async {
    if (!disponible) return 0;
    return await _appelerWidget<int>('updateAlertCount', {
          'nombreAlertes': nombreAlertes,
          'urlAlertes': urlAlertes,
          'urlRenouvellement': urlRenouvellement,
          'jeton': jeton,
          'jetonRenouvellement': jetonRenouvellement,
        }) ??
        0;
  }

  static Future<void> effacerAuthentificationWidget() async {
    if (!disponible) return;
    await _appelerWidget<void>('clearAuth');
  }

  static Stream<Map<String, Object?>> get ouverturesNotifications =>
      _evenementsNotification
          .receiveBroadcastStream()
          .where((event) {
            return event is Map;
          })
          .map((event) => Map<String, Object?>.from(event as Map));

  static Stream<Map<String, Object?>> get smsSecours =>
      _evenementsSms.receiveBroadcastStream().where((event) {
        return event is Map;
      }).map((event) => Map<String, Object?>.from(event as Map));

  static Future<bool> demanderPermissionSms() async {
    if (!disponible) return false;
    return await _methodesSms.invokeMethod<bool>('requestPermission') ?? false;
  }

  static Future<bool> permissionSmsAccordee() async {
    if (!disponible) return false;
    return await _methodesSms.invokeMethod<bool>('hasPermission') ?? false;
  }

  static Future<Map<String, Object?>> dernierSmsSecours() async {
    if (!disponible) return const {};
    final sms = await _methodesSms.invokeMapMethod<String, Object?>(
      'getLastSms',
    );
    return sms ?? const {};
  }

  static Future<bool> demanderPermissionNotifications() async {
    if (!disponible) return false;
    return await _appeler<bool>('requestNotificationPermission') ?? false;
  }

  static Future<String> obtenirJetonFcm() async {
    final jeton = await _appeler<String>('getFcmRegistrationToken');
    if (jeton == null || jeton.isEmpty) {
      throw PlatformException(
        code: 'empty_fcm_token',
        message: 'Firebase n’a pas fourni de jeton FCM.',
      );
    }
    return jeton;
  }

  static Future<void> demarrerSurveillance({
    required String urlAlertes,
    required String jeton,
    required String urlRenouvellement,
    required String jetonRenouvellement,
    required int dureeSecondes,
    required String titreNotification,
    required String texteNotification,
  }) async {
    if (!disponible) {
      throw PlatformException(
        code: 'unsupported_platform',
        message: 'La surveillance des alertes est disponible sur Android.',
      );
    }
    await _appeler<void>('startAlertMonitoring', {
      'url': urlAlertes,
      'token': jeton,
      'refreshUrl': urlRenouvellement,
      'refreshToken': jetonRenouvellement,
      'durationSeconds': dureeSecondes,
      'notificationTitle': titreNotification,
      'notificationText': texteNotification,
    });
  }

  static Future<void> arreterSurveillance() async {
    if (!disponible) return;
    await _appeler<void>('stopAlertMonitoring');
  }

  static Future<bool> surveillanceActive() async {
    if (!disponible) return false;
    return await _appeler<bool>('isAlertMonitoringActive') ?? false;
  }
}
