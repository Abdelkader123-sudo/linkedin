import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/presence_travail_service.dart';

Map<String, dynamic> _presenceJson({
  Object? latitude = 36.8,
  Object? longitude = 10.1,
  Object? demandeStatut,
  DateTime? derniereVerification,
}) => {
  'utilisateur_id': 'user-1',
  'nom': 'Employe',
  'journee_active': true,
  'tache_active': null,
  'statut': 'dans_ferme',
  'presence_verifiee': true,
  'derniere_verification_utc': (derniereVerification ?? DateTime.now().toUtc())
      .toIso8601String(),
  'demande_localisation_statut': demandeStatut,
  'latitude': latitude,
  'longitude': longitude,
};

void main() {
  test('rejette une position dont la précision est insuffisante', () {
    expect(
      () => PositionFerme.fromNative({
        'latitude': 36.8,
        'longitude': 10.1,
        'precisionMetres': 31.0,
        'simulee': false,
      }),
      throwsA(
        isA<PresenceTravailException>().having(
          (erreur) => erreur.erreur,
          'erreur',
          PresenceTravailErreur.positionImprecise,
        ),
      ),
    );
  });

  test('rejette une position hors des limites géographiques', () {
    expect(
      () => PositionFerme.fromNative({
        'latitude': 91.0,
        'longitude': 10.1,
        'precisionMetres': 5.0,
        'simulee': false,
      }),
      throwsFormatException,
    );
  });

  test('parse une position GPS valide', () {
    final presence = PresenceUtilisateur.fromJson(_presenceJson());

    expect(presence.latitude, 36.8);
    expect(presence.longitude, 10.1);
  });

  test('accepte une position absente', () {
    final presence = PresenceUtilisateur.fromJson(
      _presenceJson(latitude: null, longitude: null),
    );

    expect(presence.latitude, isNull);
    expect(presence.longitude, isNull);
  });

  test('inclut une position GPS meme sans tache active', () {
    final etat = EtatPresencesTravail.fromJson({
      'zone': null,
      'utilisateurs': [_presenceJson()],
    });

    expect(etat.utilisateursAvecPosition, hasLength(1));
    expect(etat.utilisateursAvecPosition.single.tacheActive, isNull);
  });

  test('exclut les positions trop anciennes de la carte', () {
    final etat = EtatPresencesTravail.fromJson({
      'zone': null,
      'utilisateurs': [
        _presenceJson(
          derniereVerification: DateTime.now().subtract(
            const Duration(minutes: 31),
          ),
        ),
      ],
    });

    expect(etat.utilisateursAvecPosition, isEmpty);
  });

  test('parse le statut de la demande de position admin', () {
    final presence = PresenceUtilisateur.fromJson(
      _presenceJson(demandeStatut: 'en_attente'),
    );

    expect(presence.demandeLocalisationStatut, 'en_attente');
  });

  test('rejette une paire de coordonnées incomplète', () {
    expect(
      () => PresenceUtilisateur.fromJson(_presenceJson(longitude: null)),
      throwsFormatException,
    );
  });

  test('rejette un statut de demande invalide', () {
    expect(
      () => PresenceUtilisateur.fromJson(_presenceJson(demandeStatut: 42)),
      throwsFormatException,
    );
  });
}
