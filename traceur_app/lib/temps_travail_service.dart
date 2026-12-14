import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';
import 'offline_storage.dart';

class SessionJournee {
  const SessionJournee({
    required this.id,
    required this.debut,
    required this.dateLocale,
    required this.decalageMinutes,
  });

  final String id;
  final DateTime debut;
  final String dateLocale;
  final int decalageMinutes;

  factory SessionJournee.fromJson(Map<String, dynamic> json) {
    final id = json['journee_id'] ?? json['id'];
    final debut = json['debut_utc'];
    final dateLocale = json['date_locale'];
    final decalage = json['decalage_minutes'];
    if (id is! String ||
        debut is! String ||
        dateLocale is! String ||
        decalage is! num) {
      throw const FormatException('Une session de journée est invalide.');
    }
    return SessionJournee(
      id: id,
      debut: DateTime.parse(debut),
      dateLocale: dateLocale,
      decalageMinutes: decalage.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    'journee_id': id,
    'debut_utc': debut.toUtc().toIso8601String(),
    'date_locale': dateLocale,
    'decalage_minutes': decalageMinutes,
  };
}

class TacheEnCours {
  const TacheEnCours({
    required this.id,
    required this.nom,
    required this.debut,
    required this.journeeId,
  });

  final String id;
  final String nom;
  final DateTime debut;
  final String journeeId;

  factory TacheEnCours.fromJson(Map<String, dynamic> json) {
    final id = json['tache_id'] ?? json['id'];
    final nom = json['nom'];
    final debut = json['debut_utc'];
    final journeeId = json['journee_id'];
    if (id is! String ||
        nom is! String ||
        debut is! String ||
        journeeId is! String) {
      throw const FormatException('La tâche en cours est invalide.');
    }
    return TacheEnCours(
      id: id,
      nom: nom,
      debut: DateTime.parse(debut),
      journeeId: journeeId,
    );
  }

  Map<String, dynamic> toJson() => {
    'tache_id': id,
    'nom': nom,
    'debut_utc': debut.toUtc().toIso8601String(),
    'journee_id': journeeId,
  };
}

class TacheTerminee {
  const TacheTerminee({
    required this.id,
    required this.nom,
    required this.debut,
    required this.fin,
    required this.dureeSecondes,
  });

  final String id;
  final String nom;
  final DateTime debut;
  final DateTime fin;
  final int dureeSecondes;

  factory TacheTerminee.fromJson(Map<String, dynamic> json) {
    final id = json['tache_id'] ?? json['id'];
    final nom = json['nom'];
    final debut = json['debut_utc'];
    final fin = json['fin_utc'];
    final duree = json['duree_secondes'];
    if (id is! String ||
        nom is! String ||
        debut is! String ||
        fin is! String ||
        duree is! num ||
        duree < 0) {
      throw const FormatException('Une tâche terminée est invalide.');
    }
    final debutDate = DateTime.parse(debut);
    final finDate = DateTime.parse(fin);
    if (finDate.isBefore(debutDate)) {
      throw const FormatException('La durée de tâche est invalide.');
    }
    return TacheTerminee(
      id: id,
      nom: nom,
      debut: debutDate,
      fin: finDate,
      dureeSecondes: duree.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    'tache_id': id,
    'nom': nom,
    'debut_utc': debut.toUtc().toIso8601String(),
    'fin_utc': fin.toUtc().toIso8601String(),
    'duree_secondes': dureeSecondes,
  };
}

class JourneeTerminee {
  const JourneeTerminee({
    required this.id,
    required this.debut,
    required this.fin,
    required this.dateLocale,
    required this.dureeSecondes,
  });

  final String id;
  final DateTime debut;
  final DateTime fin;
  final String dateLocale;
  final int dureeSecondes;

  factory JourneeTerminee.fromJson(Map<String, dynamic> json) {
    final id = json['journee_id'] ?? json['id'];
    final debut = json['debut_utc'];
    final fin = json['fin_utc'];
    final dateLocale = json['date_locale'];
    final duree = json['duree_secondes'];
    if (id is! String ||
        debut is! String ||
        fin is! String ||
        dateLocale is! String ||
        duree is! num ||
        duree < 0) {
      throw const FormatException('Une journée terminée est invalide.');
    }
    final debutDate = DateTime.parse(debut);
    final finDate = DateTime.parse(fin);
    if (finDate.isBefore(debutDate)) {
      throw const FormatException('La durée de journée est invalide.');
    }
    return JourneeTerminee(
      id: id,
      debut: debutDate,
      fin: finDate,
      dateLocale: dateLocale,
      dureeSecondes: duree.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    'journee_id': id,
    'debut_utc': debut.toUtc().toIso8601String(),
    'fin_utc': fin.toUtc().toIso8601String(),
    'date_locale': dateLocale,
    'duree_secondes': dureeSecondes,
  };
}

TacheTerminee _cloreTache(TacheEnCours tache, DateTime fin) {
  if (fin.isBefore(tache.debut)) {
    throw const FormatException('La fin de tâche ne correspond pas.');
  }
  return TacheTerminee(
    id: tache.id,
    nom: tache.nom,
    debut: tache.debut,
    fin: fin,
    dureeSecondes: fin.difference(tache.debut).inSeconds,
  );
}

JourneeTerminee _cloreJournee(SessionJournee journee, DateTime fin) {
  if (fin.isBefore(journee.debut)) {
    throw const FormatException('La fin de journée ne correspond pas.');
  }
  return JourneeTerminee(
    id: journee.id,
    debut: journee.debut,
    fin: fin,
    dateLocale: journee.dateLocale,
    dureeSecondes: fin.difference(journee.debut).inSeconds,
  );
}

class TravailEtat {
  const TravailEtat({
    this.journeeActive,
    this.tacheActive,
    this.journeesDuJour = const [],
    this.tachesDuJour = const [],
    this.evenementsLocauxAppliques = const {},
  });

  static const vide = TravailEtat();

  final SessionJournee? journeeActive;
  final TacheEnCours? tacheActive;
  final List<JourneeTerminee> journeesDuJour;
  final List<TacheTerminee> tachesDuJour;
  final Set<String> evenementsLocauxAppliques;

  factory TravailEtat.fromJson(Map<String, dynamic> json) {
    final journee = json['journee_active'];
    final tache = json['tache_active'];
    final journees = json['journees_du_jour'] ?? const [];
    final taches = json['taches_du_jour'] ?? const [];
    final evenementsAppliques = json['evenements_locaux_appliques'] ?? const [];
    if ((journee != null && journee is! Map) ||
        (tache != null && tache is! Map) ||
        journees is! List ||
        taches is! List ||
        evenementsAppliques is! List ||
        !evenementsAppliques.every((element) => element is String)) {
      throw const FormatException('L’état du temps de travail est invalide.');
    }
    return TravailEtat(
      journeeActive: journee == null
          ? null
          : SessionJournee.fromJson(Map<String, dynamic>.from(journee)),
      tacheActive: tache == null
          ? null
          : TacheEnCours.fromJson(Map<String, dynamic>.from(tache)),
      journeesDuJour: journees
          .map(
            (element) => JourneeTerminee.fromJson(
              Map<String, dynamic>.from(element as Map),
            ),
          )
          .toList(),
      tachesDuJour: taches
          .map(
            (element) => TacheTerminee.fromJson(
              Map<String, dynamic>.from(element as Map),
            ),
          )
          .toList(),
      evenementsLocauxAppliques: Set<String>.from(evenementsAppliques),
    );
  }

  Map<String, dynamic> toJson() => {
    'journee_active': journeeActive?.toJson(),
    'tache_active': tacheActive?.toJson(),
    'journees_du_jour': journeesDuJour
        .map((journee) => journee.toJson())
        .toList(),
    'taches_du_jour': tachesDuJour.map((tache) => tache.toJson()).toList(),
    'evenements_locaux_appliques': evenementsLocauxAppliques.toList(),
  };

  TravailEtat appliquer(Map<String, dynamic> evenement) {
    final evenementId = evenement['evenement_id'];
    final type = evenement['type'];
    final journeeId = evenement['journee_id'];
    final tacheId = evenement['tache_id'];
    final horodatage = evenement['horodatage_utc'];
    if (evenementId is! String ||
        type is! String ||
        journeeId is! String ||
        horodatage is! String) {
      throw const FormatException('Un événement de travail est invalide.');
    }
    if (evenementsLocauxAppliques.contains(evenementId)) return this;
    final instant = DateTime.parse(horodatage);
    final evenementsAppliques = {...evenementsLocauxAppliques, evenementId};

    switch (type) {
      case 'journee_debut':
        if (journeeActive != null) {
          if (journeeActive!.id == journeeId) {
            return TravailEtat(
              journeeActive: journeeActive,
              tacheActive: tacheActive,
              journeesDuJour: journeesDuJour,
              tachesDuJour: tachesDuJour,
              evenementsLocauxAppliques: evenementsAppliques,
            );
          }
          if (instant.isBefore(journeeActive!.debut)) {
            throw const FormatException('Le début de journée est invalide.');
          }
        }
        final dateLocale = evenement['date_locale'];
        final decalage = evenement['decalage_minutes'];
        if (dateLocale is! String || decalage is! num) {
          throw const FormatException('Le début de journée est invalide.');
        }
        final journeesDuMemeJour = journeesDuJour
            .where((journee) => journee.dateLocale == dateLocale)
            .toList();
        final journeeExistanteDuMemeJour =
            journeesDuMemeJour.isNotEmpty ||
            journeeActive?.dateLocale == dateLocale;
        final tachesDuMemeJour = journeeExistanteDuMemeJour
            ? [...tachesDuJour]
            : <TacheTerminee>[];
        if (journeeActive?.dateLocale == dateLocale) {
          journeesDuMemeJour.add(_cloreJournee(journeeActive!, instant));
          if (tacheActive != null) {
            tachesDuMemeJour.add(_cloreTache(tacheActive!, instant));
          }
        }
        return TravailEtat(
          journeeActive: SessionJournee(
            id: journeeId,
            debut: instant,
            dateLocale: dateLocale,
            decalageMinutes: decalage.toInt(),
          ),
          journeesDuJour: journeesDuMemeJour,
          tachesDuJour: tachesDuMemeJour,
          evenementsLocauxAppliques: evenementsAppliques,
        );
      case 'tache_debut':
        final nom = evenement['nom_tache'];
        final journee = journeeActive;
        if (journee == null ||
            journee.id != journeeId ||
            tacheId is! String ||
            nom is! String ||
            instant.isBefore(journee.debut)) {
          throw const FormatException('Le début de tâche est invalide.');
        }
        final taches = [...tachesDuJour];
        if (tacheActive != null) {
          if (tacheActive!.id == tacheId) {
            return TravailEtat(
              journeeActive: journeeActive,
              tacheActive: tacheActive,
              journeesDuJour: journeesDuJour,
              tachesDuJour: taches,
              evenementsLocauxAppliques: evenementsAppliques,
            );
          }
          taches.add(_cloreTache(tacheActive!, instant));
        }
        return TravailEtat(
          journeeActive: journee,
          tacheActive: TacheEnCours(
            id: tacheId,
            nom: nom,
            debut: instant,
            journeeId: journeeId,
          ),
          journeesDuJour: journeesDuJour,
          tachesDuJour: taches,
          evenementsLocauxAppliques: evenementsAppliques,
        );
      case 'tache_fin':
        final journee = journeeActive;
        final tache = tacheActive;
        if (journee == null ||
            journee.id != journeeId ||
            tache == null ||
            tache.id != tacheId ||
            tache.journeeId != journeeId ||
            instant.isBefore(tache.debut)) {
          if (tachesDuJour.any((terminee) => terminee.id == tacheId)) {
            return TravailEtat(
              journeeActive: journeeActive,
              tacheActive: tacheActive,
              journeesDuJour: journeesDuJour,
              tachesDuJour: tachesDuJour,
              evenementsLocauxAppliques: evenementsAppliques,
            );
          }
          throw const FormatException('La fin de tâche ne correspond pas.');
        }
        return TravailEtat(
          journeeActive: journee,
          journeesDuJour: journeesDuJour,
          tachesDuJour: [...tachesDuJour, _cloreTache(tache, instant)],
          evenementsLocauxAppliques: evenementsAppliques,
        );
      case 'journee_fin':
        final journee = journeeActive;
        if (journee == null || journee.id != journeeId) {
          if (journeesDuJour.any((terminee) => terminee.id == journeeId)) {
            return TravailEtat(
              journeeActive: journeeActive,
              tacheActive: tacheActive,
              journeesDuJour: journeesDuJour,
              tachesDuJour: tachesDuJour,
              evenementsLocauxAppliques: evenementsAppliques,
            );
          }
          throw const FormatException('La fin de journée ne correspond pas.');
        }
        if (instant.isBefore(journee.debut)) {
          throw const FormatException('La fin de journée ne correspond pas.');
        }
        final taches = [...tachesDuJour];
        final tache = tacheActive;
        if (tache != null) {
          taches.add(_cloreTache(tache, instant));
        }
        return TravailEtat(
          journeesDuJour: [...journeesDuJour, _cloreJournee(journee, instant)],
          tachesDuJour: taches,
          evenementsLocauxAppliques: evenementsAppliques,
        );
      default:
        throw const FormatException(
          'Le type d’événement de travail est inconnu.',
        );
    }
  }
}

class TacheStatistique {
  const TacheStatistique({
    required this.nom,
    required this.debut,
    required this.fin,
    required this.dureeSecondes,
  });

  final String nom;
  final DateTime debut;
  final DateTime fin;
  final int dureeSecondes;

  Map<String, dynamic> toJson() => {
    'nom': nom,
    'debut_utc': debut.toUtc().toIso8601String(),
    'fin_utc': fin.toUtc().toIso8601String(),
    'duree_secondes': dureeSecondes,
  };

  factory TacheStatistique.fromJson(Map<String, dynamic> json) {
    final nom = json['nom'];
    final debut = json['debut_utc'];
    final fin = json['fin_utc'];
    final duree = json['duree_secondes'];
    if (nom is! String ||
        debut is! String ||
        fin is! String ||
        duree is! num ||
        duree < 0) {
      throw const FormatException('Une statistique de tâche est invalide.');
    }
    final debutDate = DateTime.parse(debut);
    final finDate = DateTime.parse(fin);
    if (finDate.isBefore(debutDate)) {
      throw const FormatException('La durée de statistique est invalide.');
    }
    return TacheStatistique(
      nom: nom,
      debut: debutDate,
      fin: finDate,
      dureeSecondes: duree.toInt(),
    );
  }
}

class JourneeStatistique {
  const JourneeStatistique({
    required this.dateLocale,
    required this.dureeSecondes,
    required this.taches,
  });

  final String dateLocale;
  final int dureeSecondes;
  final List<TacheStatistique> taches;

  Map<String, dynamic> toJson() => {
    'date_locale': dateLocale,
    'duree_secondes': dureeSecondes,
    'taches': taches.map((tache) => tache.toJson()).toList(),
  };

  factory JourneeStatistique.fromJson(Map<String, dynamic> json) {
    final date = json['date_locale'];
    final duree = json['duree_secondes'];
    final taches = json['taches'];
    if (date is! String || duree is! num || duree < 0 || taches is! List) {
      throw const FormatException('Une statistique de journée est invalide.');
    }
    return JourneeStatistique(
      dateLocale: date,
      dureeSecondes: duree.toInt(),
      taches: taches
          .map(
            (element) => TacheStatistique.fromJson(
              Map<String, dynamic>.from(element as Map),
            ),
          )
          .toList(),
    );
  }
}

class UtilisateurStatistiqueTravail {
  const UtilisateurStatistiqueTravail({
    required this.id,
    required this.nom,
    required this.journees,
  });

  final String id;
  final String nom;
  final List<JourneeStatistique> journees;

  int get totalSecondes =>
      journees.fold(0, (total, journee) => total + journee.dureeSecondes);

  Map<String, dynamic> toJson() => {
    'utilisateur_id': id,
    'nom': nom,
    'journees': journees.map((journee) => journee.toJson()).toList(),
  };

  factory UtilisateurStatistiqueTravail.fromJson(Map<String, dynamic> json) {
    final id = json['utilisateur_id'];
    final nom = json['nom'];
    final journees = json['journees'];
    if (id is! String || nom is! String || journees is! List) {
      throw const FormatException(
        'Les statistiques utilisateur sont invalides.',
      );
    }
    return UtilisateurStatistiqueTravail(
      id: id,
      nom: nom,
      journees: journees
          .map(
            (element) => JourneeStatistique.fromJson(
              Map<String, dynamic>.from(element as Map),
            ),
          )
          .toList(),
    );
  }
}

double calculerSalaireJournee(int dureeSecondes, double tauxHoraire) {
  if (dureeSecondes < 0 || !tauxHoraire.isFinite || tauxHoraire < 0) {
    throw ArgumentError('La durée ou le taux horaire est invalide.');
  }
  return dureeSecondes / 3600 * tauxHoraire;
}

typedef ChargerStatistiquesTravail =
    Future<List<UtilisateurStatistiqueTravail>> Function(
      DateTime debut,
      DateTime fin,
    );
typedef EnvoyerEvenementTravail = Future<dynamic> Function(
  Map<String, dynamic> evenement,
);

class TempsTravailService extends ChangeNotifier {
  TempsTravailService._({
    OfflineStorage? stockage,
    this._chargerStatistiques,
    this._verifierClient,
    this.envoyerEvenement,
  }) : _stockage = stockage ?? OfflineStorage.instance;

  static final instance = TempsTravailService._();

  static const _cleEtat = 'temps_travail_etat';
  static const _prefixeEvenement = 'temps_travail_evenement_';
  static const _prefixeStatistiques = 'temps_travail_statistiques_';
  final OfflineStorage _stockage;
  final ChargerStatistiquesTravail? _chargerStatistiques;
  final bool Function()? _verifierClient;
  @visibleForTesting
  final EnvoyerEvenementTravail? envoyerEvenement;
  TravailEtat _etat = TravailEtat.vide;
  int _nombreEnAttente = 0;
  bool _horsLigne = false;
  Future<int>? _synchronisationEnCours;

  TravailEtat get etat => _etat;
  int get nombreEnAttente => _nombreEnAttente;
  bool get horsLigne => _horsLigne;

  Future<Map<String, double>> chargerTauxHoraireAdmin() async {
    if (!(_verifierClient?.call() ?? AuthService.instance.estClient)) {
      throw const ErreurApi('Réservé au client propriétaire.');
    }
    final resultat = await AuthService.instance.requeteApi(
      () => http.get(
        AuthService.instance.uriApi('/admin/temps-travail/salaires'),
        headers: AuthService.instance.entetesAutorisation,
      ),
    );
    if (resultat is! Map || resultat['salaires'] is! List) {
      throw const FormatException('Les taux horaires reçus sont invalides.');
    }
    final tauxParUtilisateur = <String, double>{};
    for (final element in resultat['salaires'] as List) {
      if (element is! Map) {
        throw const FormatException('Un taux horaire reçu est invalide.');
      }
      final utilisateurId = element['utilisateur_id'];
      final taux = element['taux_horaire'];
      if (utilisateurId is! String ||
          taux is! num ||
          !taux.isFinite ||
          taux <= 0 ||
          tauxParUtilisateur.containsKey(utilisateurId)) {
        throw const FormatException('Un taux horaire reçu est invalide.');
      }
      tauxParUtilisateur[utilisateurId] = taux.toDouble();
    }
    return tauxParUtilisateur;
  }

  Future<double> enregistrerTauxHoraireAdmin({
    required String utilisateurId,
    required double tauxHoraire,
  }) async {
    if (!(_verifierClient?.call() ?? AuthService.instance.estClient)) {
      throw const ErreurApi('Réservé au client propriétaire.');
    }
    if (utilisateurId.isEmpty || !tauxHoraire.isFinite || tauxHoraire <= 0) {
      throw const FormatException('Le taux horaire doit être supérieur à zéro.');
    }
    final resultat = await AuthService.instance.requeteApi(
      () => http.put(
        AuthService.instance.uriApi(
          '/admin/temps-travail/salaires/${Uri.encodeComponent(utilisateurId)}',
        ),
        headers: {
          ...AuthService.instance.entetesAutorisation,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'taux_horaire': tauxHoraire}),
      ),
    );
    if (resultat is! Map ||
        resultat['utilisateur_id'] != utilisateurId ||
        resultat['taux_horaire'] is! num ||
        !(resultat['taux_horaire'] as num).isFinite ||
        (resultat['taux_horaire'] as num) <= 0) {
      throw const FormatException('Le taux horaire enregistré est invalide.');
    }
    return (resultat['taux_horaire'] as num).toDouble();
  }

  Future<TravailEtat> charger() async {
    _etat = TravailEtat.vide;
    _nombreEnAttente = 0;
    _horsLigne = false;
    notifyListeners();

    final brutCache = await _stockage.lireJson(_cleEtat);
    if (brutCache != null && brutCache is! Map) {
      throw const FormatException('Le cache du temps de travail est invalide.');
    }
    final cache = brutCache == null
        ? null
        : _limiterAuJourCourant(
            TravailEtat.fromJson(Map<String, dynamic>.from(brutCache as Map)),
          );
    final evenements = await _lireEvenementsEnAttente();
    _nombreEnAttente = evenements.length;
    _etat = _rejouer(cache ?? TravailEtat.vide, evenements);
    await _sauvegarderEtat();
    notifyListeners();

    try {
      await synchroniserEnAttente(actualiserEtat: false);
      _etat = await _chargerEtatDistant();
      _horsLigne = false;
      await _sauvegarderEtat();
    } on ErreurConnexionApi {
      if (cache == null && evenements.isEmpty) rethrow;
      _etat = _rejouer(cache ?? TravailEtat.vide, evenements);
      _horsLigne = true;
      await _sauvegarderEtat();
    }
    await _actualiserNombreEnAttente();
    notifyListeners();
    return _etat;
  }

  Future<void> debuterJournee() async {
    if (_etat.journeeActive != null) {
      throw StateError('Une journée de travail est déjà en cours.');
    }
    final maintenant = DateTime.now();
    await _emettre({
      'type': 'journee_debut',
      'journee_id': _nouvelIdentifiant(),
      'tache_id': null,
      'nom_tache': null,
      'horodatage_utc': maintenant.toUtc().toIso8601String(),
      'date_locale': _dateLocale(maintenant),
      'decalage_minutes': maintenant.timeZoneOffset.inMinutes,
    });
  }

  Future<void> terminerJournee() async {
    final journee = _etat.journeeActive;
    if (journee == null) {
      throw StateError('Aucune journée de travail n’est en cours.');
    }
    if (_etat.tacheActive != null) await terminerTache();
    final maintenant = DateTime.now();
    await _emettre({
      'type': 'journee_fin',
      'journee_id': journee.id,
      'tache_id': null,
      'nom_tache': null,
      'horodatage_utc': maintenant.toUtc().toIso8601String(),
      'date_locale': journee.dateLocale,
      'decalage_minutes': maintenant.timeZoneOffset.inMinutes,
    });
  }

  Future<void> debuterTache(String nom) async {
    final journee = _etat.journeeActive;
    final nomTache = nom.trim();
    if (journee == null) {
      throw StateError('Commencez votre journée avant une tâche.');
    }
    if (_etat.tacheActive != null) {
      throw StateError(
        'Terminez la tâche en cours avant d’en démarrer une autre.',
      );
    }
    if (nomTache.isEmpty) {
      throw ArgumentError.value(
        nom,
        'nom',
        'Le nom de la tâche est obligatoire.',
      );
    }
    final maintenant = DateTime.now();
    await _emettre({
      'type': 'tache_debut',
      'journee_id': journee.id,
      'tache_id': _nouvelIdentifiant(),
      'nom_tache': nomTache,
      'horodatage_utc': maintenant.toUtc().toIso8601String(),
      'date_locale': journee.dateLocale,
      'decalage_minutes': maintenant.timeZoneOffset.inMinutes,
    });
  }

  Future<void> terminerTache() async {
    final journee = _etat.journeeActive;
    final tache = _etat.tacheActive;
    if (journee == null || tache == null) {
      throw StateError('Aucune tâche de travail n’est en cours.');
    }
    final maintenant = DateTime.now();
    await _emettre({
      'type': 'tache_fin',
      'journee_id': journee.id,
      'tache_id': tache.id,
      'nom_tache': tache.nom,
      'horodatage_utc': maintenant.toUtc().toIso8601String(),
      'date_locale': journee.dateLocale,
      'decalage_minutes': maintenant.timeZoneOffset.inMinutes,
    });
  }

  Future<int> synchroniserEnAttente({bool actualiserEtat = true}) {
    final enCours = _synchronisationEnCours;
    if (enCours != null) return enCours;
    final synchronisation = _synchroniserEnAttente(
      actualiserEtat: actualiserEtat,
    );
    _synchronisationEnCours = synchronisation;
    return synchronisation.whenComplete(() {
      if (identical(_synchronisationEnCours, synchronisation)) {
        _synchronisationEnCours = null;
      }
    });
  }

  Future<int> _synchroniserEnAttente({required bool actualiserEtat}) async {
    final evenements = await _lireEvenementsEnAttente();
    _nombreEnAttente = evenements.length;
    if (evenements.isEmpty) return 0;
    var synchronises = 0;
    for (final evenement in evenements) {
      var dejaEnregistre = false;
      dynamic resultat;
      try {
        resultat = await _envoyer(evenement);
      } on ErreurApi catch (erreur) {
        if (!_estEvenementDejaEnregistre(erreur)) rethrow;
        dejaEnregistre = true;
        debugPrint(
          'Événement de travail déjà reçu par le serveur; '
          'suppression de sa copie locale.',
        );
      }
      if (!dejaEnregistre &&
          (resultat is! Map ||
              resultat['evenement_id'] != evenement['evenement_id'])) {
        throw const FormatException(
          'Le serveur n’a pas confirmé l’événement de travail.',
        );
      }
      await _stockage.supprimer(
        '$_prefixeEvenement${evenement['evenement_id']}',
      );
      _nombreEnAttente--;
      synchronises++;
      notifyListeners();
    }
    _horsLigne = false;
    if (actualiserEtat) {
      _etat = await _chargerEtatDistant();
      await _sauvegarderEtat();
      notifyListeners();
    }
    return synchronises;
  }

  Future<List<UtilisateurStatistiqueTravail>> chargerStatistiquesAdmin({
    required DateTime debut,
    required DateTime fin,
  }) async {
    if (!(_verifierClient?.call() ?? AuthService.instance.estClient)) {
      throw const ErreurApi('Réservé au client propriétaire.');
    }
    final cleCache =
        '$_prefixeStatistiques${_dateLocale(debut)}_${_dateLocale(fin)}';
    try {
      final chargeur = _chargerStatistiques;
      final statistiques = chargeur == null
          ? await _chargerStatistiquesDistant(debut: debut, fin: fin)
          : await chargeur(debut, fin);
      await _sauvegarderStatistiques(cleCache, statistiques);
      return statistiques;
    } on ErreurConnexionApi {
      final cache = await _stockage.lireJson(cleCache);
      if (cache == null) rethrow;
      if (cache is! List) {
        throw const FormatException(
          'Le cache des statistiques de travail est invalide.',
        );
      }
      return cache
          .map(
            (element) => UtilisateurStatistiqueTravail.fromJson(
              _objetStatistiqueJson(
                element,
                'Une statistique utilisateur enregistrée est invalide.',
              ),
            ),
          )
          .toList();
    }
  }

  Future<List<UtilisateurStatistiqueTravail>> _chargerStatistiquesDistant({
    required DateTime debut,
    required DateTime fin,
  }) async {
    final uri = AuthService.instance
        .uriApi('/admin/temps-travail')
        .replace(
          queryParameters: {
            'debut': _dateLocale(debut),
            'fin': _dateLocale(fin),
          },
        );
    final resultat = await AuthService.instance.requeteApi(
      () => http.get(uri, headers: AuthService.instance.entetesAutorisation),
    );
    if (resultat is! Map || resultat['utilisateurs'] is! List) {
      throw const FormatException(
        'Les statistiques de temps de travail sont invalides.',
      );
    }
    return (resultat['utilisateurs'] as List)
        .map(
          (element) => UtilisateurStatistiqueTravail.fromJson(
            Map<String, dynamic>.from(element as Map),
          ),
        )
        .toList();
  }

  Future<void> _sauvegarderStatistiques(
    String cle,
    List<UtilisateurStatistiqueTravail> statistiques,
  ) async {
    try {
      await _stockage.ecrireJson(
        cle,
        statistiques.map((utilisateur) => utilisateur.toJson()).toList(),
      );
    } on PlatformException catch (erreur) {
      debugPrint(
        'Écriture du cache des statistiques impossible : ${erreur.message}',
      );
    } on MissingPluginException catch (erreur) {
      debugPrint(
        'Canal du cache des statistiques indisponible : ${erreur.message}',
      );
    } on ErreurApi catch (erreur) {
      debugPrint('Écriture du cache des statistiques impossible : $erreur');
    }
  }

  Map<String, dynamic> _objetStatistiqueJson(dynamic valeur, String message) {
    if (valeur is! Map) throw FormatException(message);
    return Map<String, dynamic>.from(valeur);
  }

  @visibleForTesting
  factory TempsTravailService.pourTests({
    required OfflineStorage stockage,
    required ChargerStatistiquesTravail chargerStatistiques,
    EnvoyerEvenementTravail? envoyerEvenement,
  }) => TempsTravailService._(
    stockage: stockage,
    chargerStatistiques: chargerStatistiques,
    verifierClient: () => true,
    envoyerEvenement: envoyerEvenement,
  );

  Future<dynamic> _envoyer(Map<String, dynamic> evenement) {
    final envoyer = envoyerEvenement;
    if (envoyer != null) return envoyer(evenement);

    return AuthService.instance.requeteApi(
      () => http
          .post(
            AuthService.instance.uriApi('/temps-travail/evenements'),
            headers: {
              ...AuthService.instance.entetesAutorisation,
              'Content-Type': 'application/json',
            },
            body: jsonEncode(evenement),
          )
          .timeout(const Duration(seconds: 15)),
    );
  }

  bool _estEvenementDejaEnregistre(ErreurApi erreur) {
    final message = erreur.message
        .trim()
        .toLowerCase()
        .replaceAll('’', "'")
        .replaceFirst(RegExp(r'[.!]+$'), '');
    return message == "identifiant d'événement déjà utilisé";
  }

  Future<TravailEtat> _chargerEtatDistant() async {
    final resultat = await AuthService.instance.requeteApi(
      () => http
          .get(
            AuthService.instance.uriApi('/temps-travail/etat'),
            headers: AuthService.instance.entetesAutorisation,
          )
          .timeout(const Duration(seconds: 15)),
    );
    if (resultat is! Map) {
      throw const FormatException('L’état du temps de travail est invalide.');
    }
    return TravailEtat.fromJson(Map<String, dynamic>.from(resultat));
  }

  Future<void> _emettre(Map<String, dynamic> donnees) async {
    final evenement = {...donnees, 'evenement_id': _nouvelIdentifiant()};
    final prochainEtat = _etat.appliquer(evenement);
    await _stockage.ecrireJson(
      '$_prefixeEvenement${evenement['evenement_id']}',
      evenement,
    );
    _etat = prochainEtat;
    _nombreEnAttente++;
    await _sauvegarderEtat();
    notifyListeners();
    try {
      await synchroniserEnAttente();
    } on ErreurConnexionApi {
      _horsLigne = true;
      notifyListeners();
    }
  }

  Future<List<Map<String, dynamic>>> _lireEvenementsEnAttente() async {
    final elements = await _stockage.lireJsonAvecPrefixe(_prefixeEvenement);
    final evenements = <Map<String, dynamic>>[];
    for (final valeur in elements.values) {
      if (valeur is! Map ||
          valeur['evenement_id'] is! String ||
          valeur['type'] is! String ||
          valeur['journee_id'] is! String ||
          valeur['horodatage_utc'] is! String) {
        throw const FormatException(
          'Un événement de travail en attente est invalide.',
        );
      }
      evenements.add(Map<String, dynamic>.from(valeur));
    }
    evenements.sort((a, b) {
      final temps = (a['horodatage_utc'] as String).compareTo(
        b['horodatage_utc'] as String,
      );
      return temps != 0
          ? temps
          : (a['evenement_id'] as String).compareTo(
              b['evenement_id'] as String,
            );
    });
    return evenements;
  }

  TravailEtat _rejouer(
    TravailEtat depart,
    List<Map<String, dynamic>> evenements,
  ) {
    var resultat = depart;
    for (final evenement in evenements) {
      if (!resultat.evenementsLocauxAppliques.contains(
        evenement['evenement_id'],
      )) {
        resultat = resultat.appliquer(evenement);
      }
    }
    return resultat;
  }

  TravailEtat _limiterAuJourCourant(TravailEtat cache) {
    if (cache.journeeActive != null) return cache;
    final dateAujourdhui = _dateLocale(DateTime.now());
    final journees = cache.journeesDuJour
        .where((journee) => journee.dateLocale == dateAujourdhui)
        .toList();
    if (journees.length == cache.journeesDuJour.length) return cache;
    return TravailEtat(
      journeesDuJour: journees,
      tachesDuJour: journees.isEmpty ? const [] : cache.tachesDuJour,
      evenementsLocauxAppliques: cache.evenementsLocauxAppliques,
    );
  }

  Future<void> _sauvegarderEtat() =>
      _stockage.ecrireJson(_cleEtat, _etat.toJson());

  Future<void> _actualiserNombreEnAttente() async {
    _nombreEnAttente = (await _stockage.lireJsonAvecPrefixe(_prefixeEvenement))
        .length;
  }

  static String _nouvelIdentifiant() {
    final aleatoire = Random.secure().nextInt(1 << 32);
    return '${DateTime.now().toUtc().microsecondsSinceEpoch}-$aleatoire';
  }

  static String _dateLocale(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
