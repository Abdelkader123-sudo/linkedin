import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/auth_service.dart';
import 'package:traceur_app/offline_storage.dart';
import 'package:traceur_app/temps_travail_service.dart';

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
  test('rejoue une journée et ses tâches sans créer de doublons', () {
    var etat = TravailEtat.vide;
    final debutJournee = {
      'evenement_id': 'event-day-start',
      'type': 'journee_debut',
      'journee_id': 'day-1',
      'horodatage_utc': '2026-11-20T07:00:00.000Z',
      'date_locale': '2026-11-20',
      'decalage_minutes': 60,
    };
    etat = etat.appliquer(debutJournee);
    etat = etat.appliquer({
      'evenement_id': 'event-task-start',
      'type': 'tache_debut',
      'journee_id': 'day-1',
      'tache_id': 'task-1',
      'nom_tache': 'Soins',
      'horodatage_utc': '2026-11-20T07:15:00.000Z',
    });
    etat = etat.appliquer({
      'evenement_id': 'event-task-end',
      'type': 'tache_fin',
      'journee_id': 'day-1',
      'tache_id': 'task-1',
      'horodatage_utc': '2026-11-20T07:45:00.000Z',
    });
    etat = etat.appliquer({
      'evenement_id': 'event-day-end',
      'type': 'journee_fin',
      'journee_id': 'day-1',
      'horodatage_utc': '2026-11-20T11:00:00.000Z',
    });

    expect(etat.journeeActive, isNull);
    expect(etat.tacheActive, isNull);
    expect(etat.journeesDuJour.single.dureeSecondes, 4 * 60 * 60);
    expect(etat.tachesDuJour.single.nom, 'Soins');
    expect(etat.tachesDuJour.single.dureeSecondes, 30 * 60);
    final restaure = TravailEtat.fromJson(etat.toJson());
    expect(restaure.appliquer(debutJournee).journeesDuJour, hasLength(1));
  });

  test('refuse une tâche sans journée active', () {
    expect(
      () => TravailEtat.vide.appliquer({
        'evenement_id': 'event-task-start',
        'type': 'tache_debut',
        'journee_id': 'day-1',
        'tache_id': 'task-1',
        'nom_tache': 'Soins',
        'horodatage_utc': '2026-11-20T07:15:00.000Z',
      }),
      throwsFormatException,
    );
  });

  test('une nouvelle journée répare les événements d’une journée bloquée', () {
    var etat = TravailEtat.vide;
    etat = etat.appliquer({
      'evenement_id': 'journee-debut-1',
      'type': 'journee_debut',
      'journee_id': 'journee-1',
      'tache_id': null,
      'nom_tache': null,
      'horodatage_utc': '2026-11-20T08:00:00Z',
      'date_locale': '2026-11-20',
      'decalage_minutes': 60,
    });
    etat = etat.appliquer({
      'evenement_id': 'tache-debut-1',
      'type': 'tache_debut',
      'journee_id': 'journee-1',
      'tache_id': 'tache-1',
      'nom_tache': 'Soins',
      'horodatage_utc': '2026-11-20T08:15:00Z',
      'date_locale': '2026-11-20',
      'decalage_minutes': 60,
    });
    etat = etat.appliquer({
      'evenement_id': 'journee-debut-2',
      'type': 'journee_debut',
      'journee_id': 'journee-2',
      'tache_id': null,
      'nom_tache': null,
      'horodatage_utc': '2026-11-20T09:00:00Z',
      'date_locale': '2026-11-20',
      'decalage_minutes': 60,
    });
    etat = etat.appliquer({
      'evenement_id': 'tache-fin-retardee',
      'type': 'tache_fin',
      'journee_id': 'journee-1',
      'tache_id': 'tache-1',
      'nom_tache': 'Soins',
      'horodatage_utc': '2026-11-20T09:05:00Z',
      'date_locale': '2026-11-20',
      'decalage_minutes': 60,
    });
    etat = etat.appliquer({
      'evenement_id': 'journee-fin-retardee',
      'type': 'journee_fin',
      'journee_id': 'journee-1',
      'tache_id': null,
      'nom_tache': null,
      'horodatage_utc': '2026-11-20T09:10:00Z',
      'date_locale': '2026-11-20',
      'decalage_minutes': 60,
    });
    etat = etat.appliquer({
      'evenement_id': 'journee-fin-2',
      'type': 'journee_fin',
      'journee_id': 'journee-2',
      'tache_id': null,
      'nom_tache': null,
      'horodatage_utc': '2026-11-20T10:00:00Z',
      'date_locale': '2026-11-20',
      'decalage_minutes': 60,
    });

    expect(etat.journeeActive, isNull);
    expect(etat.journeesDuJour.map((journee) => journee.dureeSecondes), [
      3600,
      3600,
    ]);
    expect(etat.tachesDuJour.single.dureeSecondes, 45 * 60);
  });

  test('calcule le total de travail admin depuis les jours reçus', () {
    final utilisateur = UtilisateurStatistiqueTravail.fromJson({
      'utilisateur_id': 'user-1',
      'nom': 'Samira Ben Ali',
      'journees': [
        {
          'date_locale': '2026-11-19',
          'duree_secondes': 28800,
          'taches': [
            {
              'nom': 'Soins',
              'debut_utc': '2026-11-19T07:00:00.000Z',
              'fin_utc': '2026-11-19T08:00:00.000Z',
              'duree_secondes': 3600,
            },
          ],
        },
        {'date_locale': '2026-11-20', 'duree_secondes': 14400, 'taches': []},
      ],
    });

    expect(utilisateur.totalSecondes, 12 * 60 * 60);
    expect(utilisateur.journees.first.taches.single.nom, 'Soins');
  });

  test(
    'calcule le salaire selon les secondes travaillées et le taux horaire',
    () {
      expect(calculerSalaireJournee(5400, 8), 12);
      expect(() => calculerSalaireJournee(-1, 8), throwsArgumentError);
      expect(
        () => calculerSalaireJournee(3600, double.infinity),
        throwsArgumentError,
      );
    },
  );

  test(
    'conserve les statistiques hors ligne et les actualise au retour du réseau',
    () async {
      final stockage = OfflineStorage(
        driver: _MemoryOfflineStorage(),
        scopeForTesting: () => 'client:proprietaire',
      );
      var enLigne = true;
      var nom = 'Utilisateur avant';
      final service = TempsTravailService.pourTests(
        stockage: stockage,
        chargerStatistiques: (_, _) async {
          if (!enLigne) throw const ErreurConnexionApi();
          return [
            UtilisateurStatistiqueTravail(
              id: 'user-1',
              nom: nom,
              journees: const [],
            ),
          ];
        },
      );
      addTearDown(service.dispose);
      final debut = DateTime(2026, 10, 22);
      final fin = DateTime(2026, 11, 20);

      expect(
        (await service.chargerStatistiquesAdmin(
          debut: debut,
          fin: fin,
        )).single.nom,
        'Utilisateur avant',
      );
      enLigne = false;
      expect(
        (await service.chargerStatistiquesAdmin(
          debut: debut,
          fin: fin,
        )).single.nom,
        'Utilisateur avant',
      );

      enLigne = true;
      nom = 'Utilisateur actualisé';
      expect(
        (await service.chargerStatistiquesAdmin(
          debut: debut,
          fin: fin,
        )).single.nom,
        'Utilisateur actualisé',
      );
      enLigne = false;
      expect(
        (await service.chargerStatistiquesAdmin(
          debut: debut,
          fin: fin,
        )).single.nom,
        'Utilisateur actualisé',
      );
    },
  );

  test('retire de la file un événement déjà enregistré par le serveur', () async {
    final driver = _MemoryOfflineStorage();
    final stockage = OfflineStorage(
      driver: driver,
      scopeForTesting: () => 'client:proprietaire',
    );
    const evenement = {
      'evenement_id': 'event-already-sent',
      'type': 'journee_debut',
      'journee_id': 'day-1',
      'horodatage_utc': '2026-11-27T07:00:00.000Z',
    };
    driver.valeurs['client:proprietaire\u0000temps_travail_evenement_event-already-sent'] =
        evenement;

    final service = TempsTravailService.pourTests(
      stockage: stockage,
      chargerStatistiques: (_, _) async => const [],
      envoyerEvenement: (_) async {
        throw const ErreurApi("Identifiant d’événement déjà utilisé.");
      },
    );
    addTearDown(service.dispose);

    expect(await service.synchroniserEnAttente(actualiserEtat: false), 1);
    expect(service.nombreEnAttente, 0);
    expect(driver.valeurs, isEmpty);
  });

  test('conserve la file pour une erreur serveur différente', () async {
    final driver = _MemoryOfflineStorage();
    final stockage = OfflineStorage(
      driver: driver,
      scopeForTesting: () => 'client:proprietaire',
    );
    const evenement = {
      'evenement_id': 'event-rejected',
      'type': 'journee_debut',
      'journee_id': 'day-1',
      'horodatage_utc': '2026-11-27T07:00:00.000Z',
    };
    const cle =
        'client:proprietaire\u0000temps_travail_evenement_event-rejected';
    driver.valeurs[cle] = evenement;

    final service = TempsTravailService.pourTests(
      stockage: stockage,
      chargerStatistiques: (_, _) async => const [],
      envoyerEvenement: (_) async {
        throw const ErreurApi('La journée est invalide.');
      },
    );
    addTearDown(service.dispose);

    await expectLater(
      service.synchroniserEnAttente(actualiserEtat: false),
      throwsA(isA<ErreurApi>()),
    );
    expect(service.nombreEnAttente, 1);
    expect(driver.valeurs, contains(cle));
  });
}
