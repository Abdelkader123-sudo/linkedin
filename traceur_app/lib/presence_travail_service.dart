import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';

import 'auth_service.dart';
import 'native/canaux.dart';

enum PresenceTravailErreur {
  androidRequis,
  permissionLocalisation,
  permissionArrierePlan,
  positionImprecise,
  positionIndisponible,
  gpsDesactive,
  serviceIndisponible,
}

class PresenceTravailException implements Exception {
  const PresenceTravailException(this.erreur);

  final PresenceTravailErreur erreur;
}

class ZoneTravail {
  const ZoneTravail({
    required this.latitude,
    required this.longitude,
    required this.rayonMetres,
  });

  final double latitude;
  final double longitude;
  final int rayonMetres;

  factory ZoneTravail.fromJson(Map<String, dynamic> json) {
    final latitude = json['latitude'];
    final longitude = json['longitude'];
    final rayon = json['rayon_m'];
    if (latitude is! num ||
        longitude is! num ||
        rayon is! num ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180 ||
        rayon < 30 ||
        rayon > 5000) {
      throw const FormatException('La zone de travail est invalide.');
    }
    return ZoneTravail(
      latitude: latitude.toDouble(),
      longitude: longitude.toDouble(),
      rayonMetres: rayon.toInt(),
    );
  }
}

class PresenceUtilisateur {
  const PresenceUtilisateur({
    required this.id,
    required this.nom,
    required this.journeeActive,
    required this.tacheActive,
    required this.statut,
    required this.presenceVerifiee,
    required this.derniereVerification,
    this.demandeLocalisationStatut,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String nom;
  final bool journeeActive;
  final String? tacheActive;
  final String statut;
  final bool presenceVerifiee;
  final DateTime? derniereVerification;
  final String? demandeLocalisationStatut;
  final double? latitude;
  final double? longitude;

  factory PresenceUtilisateur.fromJson(Map<String, dynamic> json) {
    final id = json['utilisateur_id'];
    final nom = json['nom'];
    final journeeActive = json['journee_active'];
    final tache = json['tache_active'];
    final statut = json['statut'];
    final verifiee = json['presence_verifiee'];
    final demandeStatut = json['demande_localisation_statut'];
    final derniere = json['derniere_verification_utc'];
    final latitudeBrute = json['latitude'];
    final longitudeBrute = json['longitude'];
    if (id is! String ||
        nom is! String ||
        journeeActive is! bool ||
        (tache != null && tache is! String) ||
        statut is! String ||
        verifiee is! bool ||
        (demandeStatut != null && demandeStatut is! String) ||
        (derniere != null && derniere is! String) ||
        (latitudeBrute != null && latitudeBrute is! num) ||
        (longitudeBrute != null && longitudeBrute is! num)) {
      throw const FormatException('Une présence utilisateur est invalide.');
    }
    final latitude = latitudeBrute is num ? latitudeBrute.toDouble() : null;
    final longitude = longitudeBrute is num ? longitudeBrute.toDouble() : null;
    if ((latitude == null) != (longitude == null) ||
        (latitude != null &&
            longitude != null &&
            (!latitude.isFinite ||
                latitude < -90 ||
                latitude > 90 ||
                !longitude.isFinite ||
                longitude < -180 ||
                longitude > 180))) {
      throw const FormatException(
        'Les coordonnées de présence sont invalides.',
      );
    }
    return PresenceUtilisateur(
      id: id,
      nom: nom,
      journeeActive: journeeActive,
      tacheActive: tache as String?,
      statut: statut,
      presenceVerifiee: verifiee,
      derniereVerification: derniere == null
          ? null
          : DateTime.parse(derniere).toLocal(),
      demandeLocalisationStatut: demandeStatut as String?,
      latitude: latitude,
      longitude: longitude,
    );
  }
}

class EtatPresencesTravail {
  const EtatPresencesTravail({required this.zone, required this.utilisateurs});

  final ZoneTravail? zone;
  final List<PresenceUtilisateur> utilisateurs;

  List<PresenceUtilisateur> get utilisateursAvecPosition {
    final maintenant = DateTime.now();
    return utilisateurs
        .where((utilisateur) {
          final derniereVerification = utilisateur.derniereVerification;
          if (utilisateur.latitude == null ||
              utilisateur.longitude == null ||
              derniereVerification == null) {
            return false;
          }
          final age = maintenant.difference(derniereVerification);
          return age >= Duration.zero && age <= const Duration(minutes: 30);
        })
        .toList(growable: false);
  }

  factory EtatPresencesTravail.fromJson(Map<String, dynamic> json) {
    final zone = json['zone'];
    final utilisateurs = json['utilisateurs'];
    if ((zone != null && zone is! Map) || utilisateurs is! List) {
      throw const FormatException('Les présences des employés sont invalides.');
    }
    return EtatPresencesTravail(
      zone: zone == null
          ? null
          : ZoneTravail.fromJson(Map<String, dynamic>.from(zone)),
      utilisateurs: utilisateurs
          .map(
            (element) => PresenceUtilisateur.fromJson(
              Map<String, dynamic>.from(element as Map),
            ),
          )
          .toList(),
    );
  }
}

class PositionFerme {
  static const precisionMaximaleMetres = 30.0;

  const PositionFerme({
    required this.latitude,
    required this.longitude,
    required this.precisionMetres,
    required this.simulee,
  });

  final double latitude;
  final double longitude;
  final double precisionMetres;
  final bool simulee;

  factory PositionFerme.fromNative(Map<String, Object?> values) {
    final latitude = values['latitude'];
    final longitude = values['longitude'];
    final precision = values['precisionMetres'];
    final simulee = values['simulee'];
    if (latitude is! num ||
        longitude is! num ||
        precision is! num ||
        simulee is! bool) {
      throw const FormatException('La position actuelle est invalide.');
    }
    final latitudeDouble = latitude.toDouble();
    final longitudeDouble = longitude.toDouble();
    final precisionDouble = precision.toDouble();
    if (!latitudeDouble.isFinite ||
        latitudeDouble < -90 ||
        latitudeDouble > 90 ||
        !longitudeDouble.isFinite ||
        longitudeDouble < -180 ||
        longitudeDouble > 180 ||
        !precisionDouble.isFinite ||
        precisionDouble < 0 ||
        simulee) {
      throw const FormatException('La position actuelle est invalide.');
    }
    if (precisionDouble > precisionMaximaleMetres) {
      throw const PresenceTravailException(
        PresenceTravailErreur.positionImprecise,
      );
    }
    return PositionFerme(
      latitude: latitudeDouble,
      longitude: longitudeDouble,
      precisionMetres: precisionDouble,
      simulee: simulee,
    );
  }
}

class PresenceTravailService {
  PresenceTravailService._();

  static final instance = PresenceTravailService._();

  Future<void> _demanderPermissionLocalisation() async {
    if (!CanauxNatifs.disponible ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      throw const PresenceTravailException(PresenceTravailErreur.androidRequis);
    }
    var status = await Permission.locationWhenInUse.status;
    if (!status.isGranted) {
      status = await Permission.locationWhenInUse.request();
    }
    if (!status.isGranted) {
      throw const PresenceTravailException(
        PresenceTravailErreur.permissionLocalisation,
      );
    }
  }

  Future<void> demarrerSuivi(String journeeId) async {
    try {
      await _demanderPermissionLocalisation();
      var status = await Permission.locationAlways.status;
      if (!status.isGranted) {
        status = await Permission.locationAlways.request();
      }
      if (!status.isGranted) {
        throw const PresenceTravailException(
          PresenceTravailErreur.permissionArrierePlan,
        );
      }

      final auth = AuthService.instance;
      final jeton = auth.jeton;
      final jetonRenouvellement = auth.jetonRenouvellement;
      if (!auth.connecte || jeton == null || jetonRenouvellement == null) {
        throw const ErreurApi(
          'Connectez-vous pour activer le suivi de présence.',
        );
      }
      await CanauxNatifs.enregistrerAuthentificationWidget(
        urlAlertes: auth.uriApi('/alertes?actives=true&limite=100').toString(),
        urlRenouvellement: auth.uriApi('/auth/renouveler').toString(),
        jeton: jeton,
        jetonRenouvellement: jetonRenouvellement,
      );
      await CanauxNatifs.demarrerSuiviPresence(
        journeeId: journeeId,
        urlPresence: auth.uriApi('/temps-travail/presence').toString(),
      );
    } on PlatformException catch (erreur) {
      throw PresenceTravailException(
        erreur.code == 'work_presence_precise_location_required'
            ? PresenceTravailErreur.positionImprecise
            : PresenceTravailErreur.serviceIndisponible,
      );
    }
  }

  Future<void> arreterSuivi() async {
    try {
      await CanauxNatifs.arreterSuiviPresence();
    } on PlatformException {
      throw const PresenceTravailException(
        PresenceTravailErreur.serviceIndisponible,
      );
    }
  }

  Future<bool> suiviActif() async {
    try {
      return await CanauxNatifs.suiviPresenceActif();
    } on PlatformException {
      throw const PresenceTravailException(
        PresenceTravailErreur.serviceIndisponible,
      );
    }
  }

  Future<PositionFerme> obtenirPositionActuelle() async {
    try {
      await _demanderPermissionLocalisation();
      return PositionFerme.fromNative(await CanauxNatifs.positionActuelle());
    } on PlatformException catch (erreur) {
      if (erreur.code == 'work_presence_precise_location_required' ||
          erreur.code == 'work_presence_location_imprecise') {
        throw const PresenceTravailException(
          PresenceTravailErreur.positionImprecise,
        );
      }
      if (erreur.code == 'work_presence_location_disabled') {
        throw const PresenceTravailException(
          PresenceTravailErreur.gpsDesactive,
        );
      }
      throw const PresenceTravailException(
        PresenceTravailErreur.positionIndisponible,
      );
    }
  }

  Future<void> ouvrirReglagesLocalisation() async {
    try {
      await CanauxNatifs.ouvrirReglagesLocalisation();
    } on PlatformException {
      throw const PresenceTravailException(
        PresenceTravailErreur.serviceIndisponible,
      );
    }
  }

  Future<EtatPresencesTravail> chargerPresencesAdmin() async {
    final resultat = await AuthService.instance.requeteApi(
      () => http.get(
        AuthService.instance.uriApi('/admin/temps-travail/presence'),
        headers: AuthService.instance.entetesAutorisation,
      ),
    );
    if (resultat is! Map) {
      throw const FormatException('Les présences des employés sont invalides.');
    }
    return EtatPresencesTravail.fromJson(Map<String, dynamic>.from(resultat));
  }

  Future<String> demanderPosition(String utilisateurId) async {
    final resultat = await AuthService.instance.requeteApi(
      () => http.post(
        AuthService.instance.uriApi(
          '/admin/temps-travail/presence/demandes/'
          '${Uri.encodeComponent(utilisateurId)}',
        ),
        headers: AuthService.instance.entetesAutorisation,
      ),
    );
    if (resultat is! Map || resultat['demande_id'] is! String) {
      throw const FormatException('Le serveur n’a pas confirmé la demande.');
    }
    return resultat['demande_id'] as String;
  }

  Future<void> envoyerPositionDemandee(
    String demandeId,
    PositionFerme position,
  ) async {
    await AuthService.instance.requeteApi(
      () => http.post(
        AuthService.instance.uriApi(
          '/temps-travail/presence/demandes/'
          '${Uri.encodeComponent(demandeId)}/position',
        ),
        headers: AuthService.instance.entetesAutorisation,
        body: jsonEncode({
          'latitude': position.latitude,
          'longitude': position.longitude,
          'precision_m': position.precisionMetres,
          'est_simulee': position.simulee,
        }),
      ),
    );
  }

  Future<void> refuserDemandePosition(String demandeId) async {
    await AuthService.instance.requeteApi(
      () => http.post(
        AuthService.instance.uriApi(
          '/temps-travail/presence/demandes/'
          '${Uri.encodeComponent(demandeId)}/refus',
        ),
        headers: AuthService.instance.entetesAutorisation,
      ),
    );
  }

  Future<ZoneTravail> definirZone({
    required double latitude,
    required double longitude,
    required int rayonMetres,
  }) async {
    final resultat = await AuthService.instance.requeteApi(
      () => http.put(
        AuthService.instance.uriApi('/admin/temps-travail/presence/zone'),
        headers: AuthService.instance.entetesAutorisation,
        body: jsonEncode({
          'latitude': latitude,
          'longitude': longitude,
          'rayon_m': rayonMetres,
        }),
      ),
    );
    if (resultat is! Map) {
      throw const FormatException('Le serveur n’a pas confirmé la zone.');
    }
    return ZoneTravail.fromJson(Map<String, dynamic>.from(resultat));
  }
}
