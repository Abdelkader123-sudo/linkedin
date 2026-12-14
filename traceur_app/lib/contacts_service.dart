import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

Map<String, dynamic> _objetJson(dynamic valeur, String message) {
  if (valeur is! Map) throw FormatException(message);
  return Map<String, dynamic>.from(valeur);
}

class ContactAnnuaire {
  const ContactAnnuaire({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.telephone,
  });

  final String id;
  final String nom;
  final String prenom;
  final String telephone;

  String get nomComplet => prenom.isEmpty ? nom : '$prenom $nom';

  factory ContactAnnuaire.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final nom = json['nom'];
    final prenom = json['prenom'];
    final telephone = json['telephone'];
    if (id is! String ||
        nom is! String ||
        prenom is! String ||
        telephone is! String ||
        telephone.trim().isEmpty) {
      throw const FormatException('Un contact de l’annuaire est invalide.');
    }
    return ContactAnnuaire(
      id: id,
      nom: nom,
      prenom: prenom,
      telephone: telephone,
    );
  }
}

class EtatAnnuaire {
  const EtatAnnuaire({required this.contacts});

  final List<ContactAnnuaire> contacts;

  factory EtatAnnuaire.fromJson(
    Map<String, dynamic> json, {
    required String? utilisateurId,
  }) {
    final contacts = json['contacts'];
    if (contacts is! List) {
      throw const FormatException('Les données de l’annuaire sont invalides.');
    }
    return EtatAnnuaire(
      contacts: contacts
          .map(
            (element) => ContactAnnuaire.fromJson(
              _objetJson(element, 'Un contact de l’annuaire est invalide.'),
            ),
          )
          .where((contact) => contact.id != utilisateurId)
          .toList(),
    );
  }
}

class PartageFicheVente {
  const PartageFicheVente({required this.id, required this.nom});

  final String id;
  final String nom;

  factory PartageFicheVente.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final nom = json['nom'];
    if (id is! String || nom is! String) {
      throw const FormatException('Un partage de fiche est invalide.');
    }
    return PartageFicheVente(id: id, nom: nom);
  }
}

class FicheVenteAnimal {
  const FicheVenteAnimal({
    required this.id,
    required this.animalId,
    required this.especeRace,
    required this.ageSexe,
    required this.prixDemande,
    required this.etatSanitaire,
    required this.observations,
    required this.proprietaireId,
    required this.proprietaireNom,
    required this.partages,
  });

  final String id;
  final String animalId;
  final String especeRace;
  final String ageSexe;
  final double? prixDemande;
  final String etatSanitaire;
  final String observations;
  final String proprietaireId;
  final String proprietaireNom;
  final List<PartageFicheVente> partages;

  bool get estProprietaire =>
      proprietaireId == AuthService.instance.utilisateur?.id;

  factory FicheVenteAnimal.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final animalId = json['animal_id'];
    final especeRace = json['espece_race'];
    final ageSexe = json['age_sexe'];
    final prixDemande = json['prix_demande'];
    final etatSanitaire = json['etat_sanitaire'];
    final observations = json['observations'];
    final proprietaireId = json['proprietaire_id'];
    final proprietaireNom = json['proprietaire_nom'];
    final partages = json['partage_avec'];
    if (id is! String ||
        animalId is! String ||
        especeRace is! String ||
        ageSexe is! String ||
        (prixDemande != null && prixDemande is! num) ||
        etatSanitaire is! String ||
        observations is! String ||
        proprietaireId is! String ||
        proprietaireNom is! String ||
        partages is! List) {
      throw const FormatException('Une fiche de vente est invalide.');
    }
    return FicheVenteAnimal(
      id: id,
      animalId: animalId,
      especeRace: especeRace,
      ageSexe: ageSexe,
      prixDemande: (prixDemande as num?)?.toDouble(),
      etatSanitaire: etatSanitaire,
      observations: observations,
      proprietaireId: proprietaireId,
      proprietaireNom: proprietaireNom,
      partages: partages
          .map(
            (element) => PartageFicheVente.fromJson(
              _objetJson(element, 'Un partage de fiche est invalide.'),
            ),
          )
          .toList(),
    );
  }
}

class ContactsService {
  ContactsService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Future<EtatAnnuaire> chargerAnnuaire() async {
    final resultat = await _get('/messagerie/annuaire');
    return EtatAnnuaire.fromJson(
      _objetJson(resultat, 'La réponse de l’annuaire est invalide.'),
      utilisateurId: _authService.utilisateur?.id,
    );
  }

  Future<void> modifierMonTelephone(String telephone) async {
    final valeur = telephone.trim();
    final resultat = await _patch('/messagerie/annuaire/telephone', {
      'telephone': valeur,
    });
    if (resultat is! Map || resultat['telephone'] != valeur) {
      throw const FormatException(
        'Le serveur n’a pas confirmé la mise à jour du numéro.',
      );
    }
    await _authService.actualiserTelephone(valeur);
  }

  Future<List<FicheVenteAnimal>> listerFichesVente() async {
    final resultat = await _get('/ventes-animaux');
    if (resultat is! List) {
      throw const FormatException('La liste des fiches de vente est invalide.');
    }
    return resultat
        .map(
          (element) => FicheVenteAnimal.fromJson(
            _objetJson(element, 'Une fiche de vente est invalide.'),
          ),
        )
        .toList();
  }

  Future<FicheVenteAnimal> creerFicheVente({
    required String animalId,
    required String especeRace,
    required String ageSexe,
    required double? prixDemande,
    required String etatSanitaire,
    required String observations,
  }) async {
    final resultat = await _post('/ventes-animaux', {
      'animal_id': animalId.trim(),
      'espece_race': especeRace.trim(),
      'age_sexe': ageSexe.trim(),
      'prix_demande': prixDemande,
      'etat_sanitaire': etatSanitaire.trim(),
      'observations': observations.trim(),
    });
    return FicheVenteAnimal.fromJson(
      _objetJson(resultat, 'Le serveur n’a pas renvoyé la fiche créée.'),
    );
  }

  Future<void> partagerFiche(String ficheId, String destinataireId) async {
    await _post('/ventes-animaux/${Uri.encodeComponent(ficheId)}/partages', {
      'destinataire_id': destinataireId,
    });
  }

  Future<void> retirerPartage(String ficheId, String destinataireId) async {
    await _delete(
      '/ventes-animaux/${Uri.encodeComponent(ficheId)}'
      '/partages/${Uri.encodeComponent(destinataireId)}',
    );
  }

  Future<dynamic> _get(String path) => _authService.requeteApi(
    () => http.get(
      _authService.uriApi(path),
      headers: _authService.entetesAutorisation,
    ),
  );

  Future<dynamic> _post(String path, Map<String, Object?> body) =>
      _authService.requeteApi(
        () => http.post(
          _authService.uriApi(path),
          headers: {
            ..._authService.entetesAutorisation,
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        ),
      );

  Future<dynamic> _patch(String path, Map<String, Object?> body) =>
      _authService.requeteApi(
        () => http.patch(
          _authService.uriApi(path),
          headers: {
            ..._authService.entetesAutorisation,
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        ),
      );

  Future<dynamic> _delete(String path) => _authService.requeteApi(
    () => http.delete(
      _authService.uriApi(path),
      headers: _authService.entetesAutorisation,
    ),
  );
}
