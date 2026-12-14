import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'auth_service.dart';
import 'offline_storage.dart';
import 'offline_photo_storage.dart';

/// À adapter : même hôte que ton WebSocket, en http(s) au lieu de ws(s).
/// Exemple : ws://localhost:8000/ws  ->  http://localhost:8000
const String apiBase = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://traceur-backend.onrender.com',
);

class InfoAnimal {
  const InfoAnimal({
    this.type,
    this.sexe,
    this.age,
    this.poids,
    this.ferme = 'Ferme principale',
    this.photoDisponible = false,
    this.photoVersion,
  });

  final String? type; // ex. « Vache laitière »
  final String? sexe; // 'femelle' | 'male'
  final double? age; // en années
  final double? poids; // en kg
  final String ferme;
  final bool photoDisponible;
  final String? photoVersion;

  bool get vide => type == null && sexe == null && age == null && poids == null;

  String? get sexeTexte => switch (sexe) {
    'femelle' => 'Femelle',
    'male' => 'Mâle',
    _ => null,
  };

  String? get ageTexte {
    final a = age;
    if (a == null) return null;
    return '${(a * 12).round()} mois';
  }

  String? get poidsTexte {
    final p = poids;
    if (p == null) return null;
    return '${p.toStringAsFixed(p == p.roundToDouble() ? 0 : 1)} kg';
  }

  Map<String, dynamic> toCacheJson() => {
    ...toJson(),
    'photo_disponible': photoDisponible,
    'photo_version': photoVersion,
  };

  factory InfoAnimal.fromJson(Map<String, dynamic> j) => InfoAnimal(
    type: j['type']?.toString(),
    sexe: j['sexe']?.toString(),
    age: (j['age_ans'] as num?)?.toDouble(),
    poids: (j['poids_kg'] as num?)?.toDouble(),
    ferme: '${j['ferme'] ?? 'Ferme principale'}',
    photoDisponible: j['photo_disponible'] == true,
    photoVersion: j['photo_version'] as String?,
  );

  InfoAnimal copyWith({bool? photoDisponible, String? photoVersion}) =>
      InfoAnimal(
        type: type,
        sexe: sexe,
        age: age,
        poids: poids,
        ferme: ferme,
        photoDisponible: photoDisponible ?? this.photoDisponible,
        photoVersion: photoVersion ?? this.photoVersion,
      );

  Map<String, dynamic> toJson() => {
    'type': type,
    'sexe': sexe,
    'age_ans': age,
    'poids_kg': poids,
    'ferme': ferme,
  };
}

class AnimauxApi {
  static Future<int>? _synchronisationPhotosEnCours;

  static Future<XFile?> choisirPhoto({required ImageSource source}) =>
      ImagePicker().pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 1200,
        maxHeight: 1200,
      );

  static Uri urlPhoto(String id, {String? version}) {
    final uri = AuthService.instance.uriApi(
      '/animaux/${Uri.encodeComponent(id)}/image',
    );
    return version == null ? uri : uri.replace(queryParameters: {'v': version});
  }

  static Map<String, String> get entetesImage =>
      AuthService.instance.entetesAutorisation;

  static Future<LectureAnimaux> charger() async {
    final service = AuthService.instance;
    try {
      final liste = await service.requeteApi(
        () => http
            .get(
              service.uriApi('/animaux'),
              headers: service.entetesAutorisation,
            )
            .timeout(const Duration(seconds: 10)),
      );
      if (liste is! List) {
        throw const FormatException('Le serveur a renvoyé une liste invalide.');
      }
      final fiches = _decoderFiches(liste);
      await OfflineStorage.instance.ecrireJson('animaux', {
        for (final entry in fiches.entries)
          entry.key: entry.value.toCacheJson(),
      });
      return LectureAnimaux(fiches: fiches, depuisCache: false);
    } on ErreurConnexionApi {
      final cache = await OfflineStorage.instance.lireJson('animaux');
      if (cache == null) rethrow;
      if (cache is! Map) {
        throw const FormatException('Le cache des animaux est invalide.');
      }
      return LectureAnimaux(
        fiches: _decoderFiches(
          cache.map((cle, valeur) => MapEntry(cle.toString(), valeur)),
        ),
        depuisCache: true,
      );
    }
  }

  static Future<Map<String, InfoAnimal>> lireTous() async {
    return (await charger()).fiches;
  }

  static Future<InfoAnimal> enregistrer(String id, InfoAnimal info) async {
    try {
      final resultat = await _enregistrerEnLigne(id, info);
      await _mettreEnCache(id, resultat);
      await OfflineStorage.instance.supprimer('animal_en_attente_${_cle(id)}');
      return resultat;
    } on ErreurConnexionApi {
      await OfflineStorage.instance.ecrireJson(
        'animal_en_attente_${_cle(id)}',
        {'animal_id': id, 'info': info.toJson()},
      );
      final infoLocale = await _infoAvecPhotoEnCache(id, info);
      await _mettreEnCache(id, infoLocale);
      return infoLocale;
    }
  }

  static Future<int> synchroniserEnAttente() async {
    final enAttente = await OfflineStorage.instance.lireJsonAvecPrefixe(
      'animal_en_attente_',
    );
    var synchronises = 0;
    for (final entry in enAttente.entries) {
      final valeur = entry.value;
      if (valeur is! Map ||
          valeur['animal_id'] is! String ||
          valeur['info'] is! Map) {
        throw const FormatException(
          'Une modification animale hors connexion est invalide.',
        );
      }
      final id = valeur['animal_id'] as String;
      final info = InfoAnimal.fromJson(
        Map<String, dynamic>.from(valeur['info'] as Map),
      );
      final enregistre = await _enregistrerEnLigne(id, info);
      await _mettreEnCache(id, enregistre);
      await OfflineStorage.instance.supprimer(entry.key);
      synchronises++;
    }
    return synchronises + await _synchroniserPhotosEnAttente();
  }

  static Future<bool> modificationEnAttente(String id) async =>
      await OfflineStorage.instance.lireJson('animal_en_attente_${_cle(id)}') !=
      null;

  static Future<bool> photoEnAttente(String id) async =>
      await OfflineStorage.instance.lireJson(
        'animal_photo_en_attente_${_cle(id)}',
      ) !=
      null;

  static Future<InfoAnimal> _enregistrerEnLigne(
    String id,
    InfoAnimal info,
  ) async {
    final service = AuthService.instance;
    final resultat = await service.requeteApi(
      () => http
          .put(
            service.uriApi('/animaux/${Uri.encodeComponent(id)}'),
            headers: service.entetesAutorisation,
            body: jsonEncode(info.toJson()),
          )
          .timeout(const Duration(seconds: 10)),
    );
    if (resultat is! Map<String, dynamic>) {
      throw const FormatException('La fiche animale renvoyée est invalide.');
    }
    return InfoAnimal.fromJson(resultat);
  }

  static Future<void> _mettreEnCache(String id, InfoAnimal info) async {
    final valeur = await OfflineStorage.instance.lireJson('animaux');
    if (valeur != null && valeur is! Map) {
      throw const FormatException('Le cache des animaux est invalide.');
    }
    final fiches = valeur == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(valeur as Map);
    fiches[id] = info.toCacheJson();
    await OfflineStorage.instance.ecrireJson('animaux', fiches);
  }

  static Future<InfoAnimal> _infoAvecPhotoEnCache(
    String id,
    InfoAnimal info,
  ) async {
    final cache = await OfflineStorage.instance.lireJson('animaux');
    if (cache == null) return info;
    if (cache is! Map) {
      throw const FormatException('Le cache des animaux est invalide.');
    }
    final fiche = cache[id];
    if (fiche is! Map) return info;
    final precedente = InfoAnimal.fromJson(Map<String, dynamic>.from(fiche));
    return info.copyWith(
      photoDisponible: precedente.photoDisponible,
      photoVersion: precedente.photoVersion,
    );
  }

  static Map<String, InfoAnimal> _decoderFiches(Object? brut) {
    if (brut is List) {
      final resultat = <String, InfoAnimal>{};
      for (final fiche in brut) {
        if (fiche is! Map || fiche['animal_id'] == null) continue;
        resultat[fiche['animal_id'].toString()] = InfoAnimal.fromJson(
          Map<String, dynamic>.from(fiche),
        );
      }
      return resultat;
    }
    if (brut is Map) {
      return brut.map(
        (id, fiche) => MapEntry(
          id.toString(),
          InfoAnimal.fromJson(Map<String, dynamic>.from(fiche as Map)),
        ),
      );
    }
    throw const FormatException('La liste des fiches animales est invalide.');
  }

  static String _cle(String valeur) =>
      base64Url.encode(utf8.encode(valeur)).replaceAll('=', '');

  static Future<Uint8List?> chargerPhoto(String id, {String? version}) async {
    final stockage = OfflineStorage.instance;
    final cle = _cle(id);
    final fichierLocal = await OfflinePhotoStorage.instance.lire(id);
    final enAttente =
        await stockage.lireJson('animal_photo_en_attente_$cle') != null;
    final versionLocale = await stockage.lireJson('animal_photo_version_$cle');
    if (fichierLocal != null && (enAttente || versionLocale == version)) {
      return fichierLocal;
    }

    try {
      final service = AuthService.instance;
      final reponse = await service.requeteApiBrute(
        () => http
            .get(urlPhoto(id, version: version), headers: entetesImage)
            .timeout(const Duration(seconds: 20)),
      );
      final contenu = reponse.bodyBytes;
      if (contenu.isEmpty || contenu.length > 4 * 1024 * 1024) {
        throw const FormatException('La photo reçue est invalide.');
      }
      _typeImage(contenu);
      await OfflinePhotoStorage.instance.ecrire(id, contenu);
      await stockage.ecrireJson('animal_photo_version_$cle', version);
      return Uint8List.fromList(contenu);
    } on ErreurConnexionApi {
      if (fichierLocal != null) return fichierLocal;
      rethrow;
    }
  }

  static Future<InfoAnimal> enregistrerPhoto(
    String id,
    XFile photo, {
    InfoAnimal infoActuelle = const InfoAnimal(),
  }) async {
    final contenu = await photo.readAsBytes();
    if (contenu.isEmpty || contenu.length > 4 * 1024 * 1024) {
      throw const FormatException('La photo doit peser moins de 4 Mo.');
    }

    final typeContenu = _typeImage(contenu);
    try {
      final version = await _envoyerPhotoEnLigne(id, contenu, typeContenu);
      await OfflinePhotoStorage.instance.ecrire(id, contenu);
      await OfflineStorage.instance.ecrireJson(
        'animal_photo_version_${_cle(id)}',
        version,
      );
      await OfflineStorage.instance.supprimer(
        'animal_photo_en_attente_${_cle(id)}',
      );
      final resultat = _avecPhoto(infoActuelle, version);
      await _mettreEnCache(id, resultat);
      return resultat;
    } on ErreurConnexionApi {
      await OfflinePhotoStorage.instance.ecrire(id, contenu);
      await OfflineStorage.instance.ecrireJson(
        'animal_photo_en_attente_${_cle(id)}',
        {'animal_id': id, 'type_contenu': typeContenu},
      );
      final resultat = _avecPhoto(infoActuelle, infoActuelle.photoVersion);
      await _mettreEnCache(id, resultat);
      return resultat;
    }
  }

  static Future<String?> _envoyerPhotoEnLigne(
    String id,
    List<int> contenu,
    String typeContenu,
  ) async {
    final service = AuthService.instance;
    dynamic resultat;
    try {
      resultat = await service.requeteApi(
        () => http
            .put(
              service.uriApi('/animaux/${Uri.encodeComponent(id)}/image'),
              headers: {
                ...service.entetesAutorisation,
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'type_contenu': typeContenu,
                'contenu_base64': base64Encode(contenu),
              }),
            )
            .timeout(const Duration(seconds: 30)),
      );
    } on ErreurApi catch (erreur) {
      if (erreur.message.toLowerCase().contains('not found')) {
        throw const RoutePhotoAnimalAbsente();
      }
      rethrow;
    }
    if (resultat is! Map ||
        resultat['photo_disponible'] != true ||
        (resultat['photo_version'] != null &&
            resultat['photo_version'] is! String)) {
      throw const FormatException(
        'Le serveur n’a pas confirmé l’enregistrement de la photo.',
      );
    }
    return resultat['photo_version'] as String?;
  }

  static Future<int> _synchroniserPhotosEnAttente() async {
    final enCours = _synchronisationPhotosEnCours;
    if (enCours != null) return enCours;

    final synchronisation = _executerSynchronisationPhotos();
    _synchronisationPhotosEnCours = synchronisation;
    try {
      return await synchronisation;
    } finally {
      if (identical(_synchronisationPhotosEnCours, synchronisation)) {
        _synchronisationPhotosEnCours = null;
      }
    }
  }

  static Future<int> _executerSynchronisationPhotos() async {
    final enAttente = await OfflineStorage.instance.lireJsonAvecPrefixe(
      'animal_photo_en_attente_',
    );
    var synchronisees = 0;
    for (final entry in enAttente.entries) {
      final valeur = entry.value;
      if (valeur is! Map ||
          valeur['animal_id'] is! String ||
          valeur['type_contenu'] is! String) {
        throw const FormatException(
          'Une photo animale en attente est invalide.',
        );
      }
      final id = valeur['animal_id'] as String;
      final contenu = await OfflinePhotoStorage.instance.lire(id);
      if (contenu == null || _typeImage(contenu) != valeur['type_contenu']) {
        throw const FormatException(
          'Une photo animale en attente est absente ou invalide.',
        );
      }
      final version = await _envoyerPhotoEnLigne(
        id,
        contenu,
        valeur['type_contenu'] as String,
      );
      final infoExistante = await _infoAvecPhotoEnCache(id, const InfoAnimal());
      await _mettreEnCache(id, _avecPhoto(infoExistante, version));
      await OfflineStorage.instance.ecrireJson(
        'animal_photo_version_${_cle(id)}',
        version,
      );
      await OfflineStorage.instance.supprimer(entry.key);
      synchronisees++;
    }
    return synchronisees;
  }

  static InfoAnimal _avecPhoto(InfoAnimal info, String? version) => InfoAnimal(
    type: info.type,
    sexe: info.sexe,
    age: info.age,
    poids: info.poids,
    ferme: info.ferme,
    photoDisponible: true,
    photoVersion: version,
  );

  static String _typeImage(List<int> contenu) {
    if (contenu.length >= 3 &&
        contenu[0] == 0xFF &&
        contenu[1] == 0xD8 &&
        contenu[2] == 0xFF) {
      return 'image/jpeg';
    }
    if (contenu.length >= 8 &&
        contenu[0] == 0x89 &&
        contenu[1] == 0x50 &&
        contenu[2] == 0x4E &&
        contenu[3] == 0x47 &&
        contenu[4] == 0x0D &&
        contenu[5] == 0x0A &&
        contenu[6] == 0x1A &&
        contenu[7] == 0x0A) {
      return 'image/png';
    }
    if (contenu.length >= 12 &&
        String.fromCharCodes(contenu.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(contenu.sublist(8, 12)) == 'WEBP') {
      return 'image/webp';
    }
    throw const FormatException(
      'Le format de cette image n’est pas pris en charge.',
    );
  }
}

class RoutePhotoAnimalAbsente implements Exception {
  const RoutePhotoAnimalAbsente();
}

class LectureAnimaux {
  const LectureAnimaux({required this.fiches, required this.depuisCache});

  final Map<String, InfoAnimal> fiches;
  final bool depuisCache;
}
