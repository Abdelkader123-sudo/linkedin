import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'animaux_api.dart';
import 'ble_identification_page.dart';
import 'locale_controller.dart';
import 'ws_service.dart';

class AnimauxPage extends StatefulWidget {
  final WsService service;

  const AnimauxPage({super.key, required this.service});

  @override
  State<AnimauxPage> createState() => _AnimauxPageState();
}

class _AnimauxPageState extends State<AnimauxPage> {
  final _recherche = TextEditingController();
  final Set<String> _photosEnCours = {};
  Map<String, InfoAnimal> _infos = {};
  bool _infosDepuisCache = false;
  String? _filtreEspece;

  static const _vert = Color(0xFF16845A);
  static const _vertFonce = Color(0xFF145A3A);
  static const _vertClair = Color(0xFFE0F2E8);
  static const _vertLumineux = Color(0xFF29B98A);
  static const _orange = Color(0xFFE08A1E);
  static const _rouge = Color(0xFFD94B50);
  static const _bleu = Color(0xFF145A3A);
  static const _violet = Color(0xFF8B5AC7);
  static const _cyan = _vertLumineux;
  static const _rose = _violet;
  static const _fond = Color(0xFFF2F7F4);
  static const _texte = Color(0xFF244536);
  static const _texteSecondaire = Color(0xFF718096);
  static const _bordure = Color(0xFFE0EAE3);
  static const _filtreTous = '__all__';

  /// Largeur maximale du contenu (utile sur grand écran / web).
  static const double _largeurMax = 720;

  static const _couleursGroupes = <Color>[
    _bleu,
    _orange,
    _violet,
    _cyan,
    _vert,
    _rose,
  ];

  // Mots-clés de recherche par espèce : chercher « mouton » ou « cheval »
  // retrouve les animaux dont la race appartient à cette espèce.
  static const _motsCles = {
    'Vaches': 'vache bovin',
    'Moutons': 'mouton ovin',
    'Chevaux': 'cheval équin',
  };

  String _espece(String? type) {
    if (type == null) return '';
    for (final e in _FormulaireAnimalState._especes.entries) {
      if (e.value.contains(type)) return _motsCles[e.key] ?? '';
    }
    return '';
  }

  String? _categorieEspece(String? type) {
    if (type == null) return null;
    for (final e in _FormulaireAnimalState._especes.entries) {
      if (e.value.contains(type)) return e.key;
    }
    return null;
  }

  void _reinitialiserFiltres() {
    setState(() {
      _recherche.clear();
      _filtreEspece = null;
    });
  }

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    try {
      final resultat = await AnimauxApi.charger();
      if (!mounted) return;
      setState(() {
        _infos = resultat.fiches;
        _infosDepuisCache = resultat.depuisCache;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${AppLocalizations.of(context)!.animalInfoUnavailable} $e',
          ),
        ),
      );
    }
  }

  Future<void> _modifier(String id) async {
    final res = await showModalBottomSheet<InfoAnimal>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      // Fiche de saisie centrée et limitée en largeur sur grand écran
      constraints: const BoxConstraints(maxWidth: _largeurMax),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) =>
          _FormulaireAnimal(id: id, initial: _infos[id] ?? const InfoAnimal()),
    );
    if (res != null && mounted) {
      setState(() => _infos[id] = res);
      final enAttente = await AnimauxApi.modificationEnAttente(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enAttente
                ? AppLocalizations.of(context)!.offlineSaveQueued
                : AppLocalizations.of(context)!.animalInfoSaved(id),
          ),
        ),
      );
    }
  }

  Future<void> _modifierPhoto(String id) async {
    if (_photosEnCours.contains(id)) return;
    final loc = AppLocalizations.of(context)!;
    try {
      final photo = await AnimauxApi.choisirPhoto(source: ImageSource.gallery);
      if (photo == null || !mounted) return;
      setState(() => _photosEnCours.add(id));
      final resultat = await AnimauxApi.enregistrerPhoto(
        id,
        photo,
        infoActuelle: _infos[id] ?? const InfoAnimal(),
      );
      final enAttente = await AnimauxApi.photoEnAttente(id);
      if (!mounted) return;
      setState(() {
        _infos[id] = resultat;
        _photosEnCours.remove(id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enAttente
                ? loc.animalPhotoSavedOffline
                : loc.animalPhotoUpdated(id),
          ),
        ),
      );
    } catch (erreur) {
      if (!mounted) return;
      setState(() => _photosEnCours.remove(id));
      final message = erreur is RoutePhotoAnimalAbsente
          ? loc.animalPhotoBackendNeedsUpdate
          : '${loc.animalPhotoUpdateFailed} $erreur';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _identifierCollier() async {
    final animalId = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => IdentifierCollierPage(
          animalIds: widget.service.positions.keys.toList()..sort(),
          animalInfos: _infos,
        ),
      ),
    );
    if (animalId == null || !mounted) return;
    await _charger();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.identifyCollarAssociated(animalId),
          ),
        ),
      );
  }

  List<String> _lireIds(dynamic animaux) {
    if (animaux is! List) return const [];
    return animaux
        .map((animal) {
          if (animal is Map) {
            return (animal['animal_id'] ?? animal['id'] ?? animal['tag'])
                ?.toString();
          }
          return animal?.toString();
        })
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
  }

  /// animal_id -> libellé et couleur, identiques à ceux de la carte.
  Map<String, _GroupeAnimal> _groupes(AppLocalizations loc) {
    final res = <String, _GroupeAnimal>{};
    final t = widget.service.troupeau;
    if (t == null || t['statut'] != 'ok') return res;

    final idsAffectes = <String>{};
    final grand = t['grand_troupeau'];
    if (grand is Map) {
      for (final id in _lireIds(grand['animaux'])) {
        if (!idsAffectes.add(id)) continue;
        res[id] = _GroupeAnimal(nom: loc.herdGroupLabel, couleur: _bleu);
      }
    }

    final groupes = t['autres_groupes'];
    if (groupes is List) {
      var numeroPetitGroupe = 0;
      var indexCouleur = 1;
      for (final groupe in groupes) {
        if (groupe is! Map) continue;
        final zone = groupe['zone'] is Map ? groupe['zone'] as Map : groupe;
        final ids = _lireIds(zone['animaux'] ?? groupe['animaux'])
            .where(idsAffectes.add)
            .toList();
        if (ids.isEmpty) continue;
        final individuel = ids.length == 1;
        if (!individuel) numeroPetitGroupe++;

        final nom = individuel
            ? loc.isolatedAnimal
            : loc.smallHerdLabel(numeroPetitGroupe);
        final couleur = groupe['depasse_seuil'] == true
            ? _rouge
            : _couleursGroupes[indexCouleur % _couleursGroupes.length];
        indexCouleur++;

        for (final id in ids) {
          res[id] = _GroupeAnimal(
            nom: nom,
            couleur: couleur,
            individuel: individuel,
          );
        }
      }
    }
    return res;
  }

  static String? _ageAnimal(double? age, AppLocalizations loc) {
    if (age == null) return null;
    return loc.ageMonths((age * 12).round());
  }

  static String? _poidsAnimal(double? poids) {
    if (poids == null) return null;
    return '${poids.toStringAsFixed(poids == poids.roundToDouble() ? 0 : 1)} kg';
  }

  static String? _localiserType(String? type, AppLocalizations loc) {
    if (type == null) return null;
    return switch (type) {
      'Prim’Holstein (Pie-noire)' => loc.breedHolstein,
      'Brune des Alpes (Brune)' => loc.breedBrownSwiss,
      'Tarentaise (Tarasconnaise)' => loc.breedTarentaise,
      'Montbéliarde' => loc.breedMontbeliarde,
      'Normande' => loc.breedNormande,
      'Pie Rouge' => loc.breedRedPied,
      'Jersiaise' => loc.breedJersey,
      "Brune de l'Atlas (vache locale / « Arbi »)" => loc.breedAtlasBrown,
      'Blonde du Cap-Bon' => loc.breedCapBonBlonde,
      'Races croisées' => loc.breedCrossbred,
      'Barbarine (« Arbi »)' => loc.breedBarbarine,
      "Queue Fine de l'Ouest (« Gharbi »)" => loc.breedFineTail,
      'Noire de Thibar' => loc.breedThibar,
      'Sicilo-Sarde' => loc.breedSiciloSarde,
      'Cherki (hybride)' => loc.breedCherki,
      'Barbe (Barbe tunisien)' => loc.breedBarb,
      'Pur-Sang Arabe' => loc.breedArabian,
      'Arabe-Barbe' => loc.breedArabBarb,
      'Poney des Mogods' => loc.breedMogodsPony,
      'Pur-Sang (Anglais)' => loc.breedThoroughbred,
      _ => type,
    };
  }

  static String _localiserEspece(String espece, AppLocalizations loc) =>
      switch (espece) {
        'Vaches' => loc.speciesCattle,
        'Moutons' => loc.speciesSheep,
        'Chevaux' => loc.speciesHorses,
        _ => espece,
      };

  // ---- En-tête -------------------------------------------------------------
  Widget _boutonLangue(AppLocalizations loc) {
    final estArabe = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: _vertClair,
        borderRadius: BorderRadius.circular(15),
      ),
      child: IconButton(
        tooltip: loc.languageSelection,
        onPressed: () => appLocaleController.changer(estArabe ? 'fr' : 'ar'),
        color: _vert,
        iconSize: 23,
        icon: const Icon(Icons.language_rounded),
      ),
    );
  }

  Widget _entete(AppLocalizations loc) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  loc.animalTrackingPageTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 21,
                    color: _vertFonce,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  loc.animalTrackingPageSubtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: _texteSecondaire,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _boutonLangue(loc),
          const SizedBox(width: 8),
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _vertClair,
              borderRadius: BorderRadius.circular(15),
            ),
            child: IconButton(
              tooltip: loc.identifyCollarTitle,
              onPressed: _identifierCollier,
              color: _vert,
              iconSize: 23,
              icon: const Icon(Icons.bluetooth_searching_rounded),
            ),
          ),
        ],
      ),
    );
  }

  // ---- Barre de recherche en pastille --------------------------------------
  Widget _barreRecherche(AppLocalizations loc, String requete) {
    OutlineInputBorder bord(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c, width: w),
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10145A3A),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _recherche,
        onChanged: (_) => setState(() {}),
        textInputAction: TextInputAction.search,
        style: const TextStyle(
          color: _texte,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: loc.searchAnimalsGroupsTypes,
          hintStyle: const TextStyle(color: _texteSecondaire, fontSize: 13),
          prefixIcon: const Icon(Icons.search_rounded, color: _vert, size: 23),
          filled: true,
          fillColor: Colors.white,
          border: bord(Colors.transparent),
          enabledBorder: bord(_bordure),
          focusedBorder: bord(_vert, 1.5),
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          suffixIcon: requete.isEmpty
              ? null
              : IconButton(
                  tooltip: loc.clearSearch,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => setState(() => _recherche.clear()),
                ),
        ),
      ),
    );
  }

  Widget _boutonFiltre(AppLocalizations loc) {
    return PopupMenuButton<String>(
      tooltip: loc.filterAnimals,
      padding: EdgeInsets.zero,
      onSelected: (valeur) {
        setState(() {
          _filtreEspece = valeur == _filtreTous ? null : valeur;
        });
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: _filtreTous, child: Text(loc.allAnimals)),
        for (final espece in _FormulaireAnimalState._especes.keys)
          PopupMenuItem(
            value: espece,
            child: Text(_localiserEspece(espece, loc)),
          ),
      ],
      child: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          color: _filtreEspece == null ? Colors.white : _vertClair,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _filtreEspece == null ? _bordure : _vert),
          boxShadow: const [
            BoxShadow(
              color: Color(0x10145A3A),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.tune_rounded, color: _vert, size: 22),
            if (_filtreEspece != null)
              Positioned(
                top: 9,
                right: 9,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: _vertLumineux,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.service,
      builder: (context, _) {
        final loc = AppLocalizations.of(context)!;
        final groupes = _groupes(loc);
        final requete = _recherche.text.trim().toLowerCase();
        final positions = widget.service.positions;
        final total = positions.length;

        var ids = positions.keys.toList();
        ids.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
        ids = ids.where((id) {
          final groupe = groupes[id]?.nom.toLowerCase() ?? '';
          final type = '${_infos[id]?.type ?? ''} ${_espece(_infos[id]?.type)}'
              .toLowerCase();
          final correspondAuTexte =
              requete.isEmpty ||
              id.toLowerCase().contains(requete) ||
              groupe.contains(requete) ||
              type.contains(requete);
          final correspondALEspece =
              _filtreEspece == null ||
              _categorieEspece(_infos[id]?.type) == _filtreEspece;
          return correspondAuTexte && correspondALEspece;
        }).toList();

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            bottom: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _largeurMax),
                child: Column(
                  children: [
                    _entete(loc),
                    if (_infosDepuisCache && !widget.service.connecte)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Chip(
                            avatar: const Icon(Icons.cloud_off_outlined),
                            label: Text(loc.offlineCacheBanner),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 2, 18, 18),
                      child: Row(
                        children: [
                          Expanded(child: _barreRecherche(loc, requete)),
                          const SizedBox(width: 10),
                          _boutonFiltre(loc),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: _vertClair,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(
                              Icons.pets_rounded,
                              color: _vert,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              loc.animalListTitle,
                              style: const TextStyle(
                                color: _texte,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _vertClair,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${ids.length}',
                              style: const TextStyle(
                                color: _vertFonce,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ids.isEmpty
                          ? _EtatVide(
                              sansPosition: total == 0,
                              connecte: widget.service.connecte,
                              recherche:
                                  requete.isNotEmpty || _filtreEspece != null,
                              loc: loc,
                              onReset: _reinitialiserFiltres,
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                              itemCount: ids.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, i) {
                                final id = ids[i];
                                final groupe = groupes[id];
                                return _CarteAnimal(
                                  id: id,
                                  groupe: groupe,
                                  couleur: groupe?.couleur ?? _vert,
                                  info: _infos[id] ?? const InfoAnimal(),
                                  photoEnCours: _photosEnCours.contains(id),
                                  loc: loc,
                                  onModifier: () => _modifier(id),
                                  onModifierPhoto: () => _modifierPhoto(id),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PhotoAnimal extends StatefulWidget {
  const _PhotoAnimal({
    required this.id,
    required this.version,
    required this.couleur,
    required this.width,
    required this.height,
  });

  final String id;
  final String? version;
  final Color couleur;
  final double width;
  final double height;

  @override
  State<_PhotoAnimal> createState() => _PhotoAnimalState();
}

class _PhotoAnimalState extends State<_PhotoAnimal> {
  late Future<Uint8List?> _photo;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void didUpdateWidget(covariant _PhotoAnimal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id || oldWidget.version != widget.version) {
      _charger();
    }
  }

  void _charger() {
    _photo = AnimauxApi.chargerPhoto(widget.id, version: widget.version);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _photo,
    builder: (context, snapshot) {
      final contenu = snapshot.data;
      final tailleIcone = widget.width * 0.45;
      if (contenu == null) {
        return Icon(
          Icons.pets_rounded,
          color: widget.couleur,
          size: tailleIcone,
        );
      }
      return Image.memory(
        contenu,
        width: widget.width,
        height: widget.height,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            Icon(Icons.pets_rounded, color: widget.couleur, size: tailleIcone),
      );
    },
  );
}

class _GroupeAnimal {
  const _GroupeAnimal({
    required this.nom,
    required this.couleur,
    this.individuel = false,
  });

  final String nom;
  final Color couleur;
  final bool individuel;
}

// ---------------------------------------------------------------------------
// Fiche de saisie
// ---------------------------------------------------------------------------
class _FormulaireAnimal extends StatefulWidget {
  const _FormulaireAnimal({required this.id, required this.initial});

  final String id;
  final InfoAnimal initial;

  @override
  State<_FormulaireAnimal> createState() => _FormulaireAnimalState();
}

class _FormulaireAnimalState extends State<_FormulaireAnimal> {
  /// Espèces et races proposées (l'ordre est conservé à l'affichage).
  static const _especes = <String, List<String>>{
    'Vaches': [
      'Prim’Holstein (Pie-noire)',
      'Brune des Alpes (Brune)',
      'Tarentaise (Tarasconnaise)',
      'Montbéliarde',
      'Normande',
      'Pie Rouge',
      'Jersiaise',
      "Brune de l'Atlas (vache locale / « Arbi »)",
      'Blonde du Cap-Bon',
      'Races croisées',
    ],
    'Moutons': [
      'Barbarine (« Arbi »)',
      "Queue Fine de l'Ouest (« Gharbi »)",
      'Noire de Thibar',
      'Sicilo-Sarde',
      'Cherki (hybride)',
    ],
    'Chevaux': [
      'Barbe (Barbe tunisien)',
      'Pur-Sang Arabe',
      'Arabe-Barbe',
      'Poney des Mogods',
      'Pur-Sang (Anglais)',
    ],
  };

  final _cle = GlobalKey<FormState>();
  late final TextEditingController _age;
  late final TextEditingController _poids;
  late final TextEditingController _ferme;
  String? _type;
  String? _sexe;
  bool _envoi = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _type = widget.initial.type;
    _sexe = widget.initial.sexe;
    _age = TextEditingController(
      text: _texteNombre(
        widget.initial.age == null ? null : widget.initial.age! * 12,
      ),
    );
    _poids = TextEditingController(text: _texteNombre(widget.initial.poids));
    _ferme = TextEditingController(text: widget.initial.ferme);
  }

  @override
  void dispose() {
    _age.dispose();
    _poids.dispose();
    _ferme.dispose();
    super.dispose();
  }

  /// Éléments du menu : un titre non sélectionnable par espèce, puis ses races.
  List<DropdownMenuItem<String>> _itemsTypes(AppLocalizations loc) {
    DropdownMenuItem<String> titre(String t) => DropdownMenuItem<String>(
      value: '#$t', // valeur factice : titre non sélectionnable
      enabled: false,
      child: Text(
        _AnimauxPageState._localiserEspece(t, loc).toUpperCase(),
        style: const TextStyle(
          color: Color(0xFF758178),
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.6,
        ),
      ),
    );
    DropdownMenuItem<String> race(String r) => DropdownMenuItem<String>(
      value: r,
      child: Text(
        _AnimauxPageState._localiserType(r, loc) ?? r,
        overflow: TextOverflow.ellipsis,
      ),
    );

    return [
      for (final e in _especes.entries) ...[titre(e.key), ...e.value.map(race)],
      // Ancienne valeur déjà enregistrée (ex. « Vache laitière ») : on la garde visible.
      if (_type != null && !_especes.values.any((l) => l.contains(_type))) ...[
        titre(loc.currentValue),
        race(_type!),
      ],
    ];
  }

  String _texteNombre(double? v) {
    if (v == null) return '';
    return v == v.roundToDouble() ? v.round().toString() : v.toString();
  }

  double? _nombre(String s) {
    final t = s.trim().replaceAll(',', '.');
    return t.isEmpty ? null : double.tryParse(t);
  }

  String? _validerAge(String? s, AppLocalizations loc) {
    if (s == null || s.trim().isEmpty) return null;
    final v = _nombre(s);
    if (v == null) return loc.invalidNumber;
    if (v < 0 || v > 480) return loc.ageRangeError;
    return null;
  }

  String? _validerPoids(String? s, AppLocalizations loc) {
    if (s == null || s.trim().isEmpty) return null;
    final v = _nombre(s);
    if (v == null) return loc.invalidNumber;
    if (v <= 0 || v > 1500) return loc.weightRangeError;
    return null;
  }

  Future<void> _enregistrer() async {
    final loc = AppLocalizations.of(context)!;
    if (!_cle.currentState!.validate()) return;
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      final ageMois = _nombre(_age.text);
      final info = InfoAnimal(
        type: _type,
        sexe: _sexe,
        age: ageMois == null ? null : ageMois / 12,
        poids: _nombre(_poids.text),
        ferme: _ferme.text.trim(),
      );
      final res = await AnimauxApi.enregistrer(widget.id, info);
      if (!mounted) return;
      Navigator.of(context).pop(res);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _envoi = false;
        _erreur = '${loc.saveFailed} $e';
      });
    }
  }

  InputDecoration _deco(String label, IconData icone, {String? suffixe}) {
    OutlineInputBorder bord(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );
    return InputDecoration(
      labelText: label,
      suffixText: suffixe,
      prefixIcon: Icon(icone, color: _AnimauxPageState._vert, size: 20),
      filled: true,
      fillColor: _AnimauxPageState._fond,
      border: bord(const Color(0xFFE5ECE6)),
      enabledBorder: bord(const Color(0xFFE5ECE6)),
      focusedBorder: bord(_AnimauxPageState._vert, 1.5),
      isDense: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _cle,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.id,
                style: const TextStyle(
                  color: _AnimauxPageState._texte,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                loc.animalFeatures,
                style: const TextStyle(color: Color(0xFF758178), fontSize: 12),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _ferme,
                decoration: _deco('Ferme', Icons.agriculture_outlined),
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? 'Le nom de la ferme est obligatoire.'
                    : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _type,
                isExpanded: true,
                menuMaxHeight: 380,
                decoration: _deco(loc.typeAndBreed, Icons.category_outlined),
                items: _itemsTypes(loc),
                onChanged: (v) => setState(() => _type = v),
              ),
              const SizedBox(height: 14),
              Text(
                loc.sex,
                style: const TextStyle(
                  color: Color(0xFF758178),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  emptySelectionAllowed: true,
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: 'femelle',
                      label: Text(loc.female),
                      icon: const Icon(Icons.female_rounded),
                    ),
                    ButtonSegment(
                      value: 'male',
                      label: Text(loc.male),
                      icon: const Icon(Icons.male_rounded),
                    ),
                  ],
                  selected: _sexe == null ? <String>{} : {_sexe!},
                  onSelectionChanged: (s) =>
                      setState(() => _sexe = s.isEmpty ? null : s.first),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _age,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _deco(
                        loc.age,
                        Icons.cake_outlined,
                        suffixe: loc.monthsUnit,
                      ),
                      validator: (value) => _validerAge(value, loc),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _poids,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _deco(
                        loc.weight,
                        Icons.monitor_weight_outlined,
                        suffixe: 'kg',
                      ),
                      validator: (value) => _validerPoids(value, loc),
                    ),
                  ),
                ],
              ),
              if (_erreur != null) ...[
                const SizedBox(height: 12),
                Text(
                  _erreur!,
                  style: const TextStyle(
                    color: _AnimauxPageState._rouge,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _envoi
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: Text(loc.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: _envoi ? null : _enregistrer,
                      style: FilledButton.styleFrom(
                        backgroundColor: _AnimauxPageState._vert,
                      ),
                      child: _envoi
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(loc.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets d'affichage
// ---------------------------------------------------------------------------

class _EtatVide extends StatelessWidget {
  const _EtatVide({
    required this.sansPosition,
    required this.connecte,
    required this.recherche,
    required this.onReset,
    required this.loc,
  });

  final bool sansPosition;
  final bool connecte;
  final bool recherche;
  final VoidCallback onReset;
  final AppLocalizations loc;

  @override
  Widget build(BuildContext context) {
    final title = sansPosition
        ? (connecte ? loc.waitingPositions : loc.trackingOffline)
        : loc.noAnimalFound;
    final subtitle = sansPosition
        ? (connecte ? loc.animalsAppearOnGps : loc.connectionInterruptedAnimals)
        : loc.tryDifferentSearch;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F4EC),
                borderRadius: BorderRadius.circular(21),
              ),
              child: Icon(
                sansPosition
                    ? (connecte
                          ? Icons.sensors_rounded
                          : Icons.wifi_off_rounded)
                    : Icons.search_off_rounded,
                color: sansPosition && !connecte
                    ? _AnimauxPageState._orange
                    : _AnimauxPageState._vert,
                size: 29,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _AnimauxPageState._texte,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF4E5F55),
                fontSize: 12,
                height: 1.4,
              ),
            ),
            if (!sansPosition && recherche) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: onReset,
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: Text(loc.resetSearch),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CarteAnimal extends StatelessWidget {
  const _CarteAnimal({
    required this.id,
    required this.groupe,
    required this.couleur,
    required this.info,
    required this.photoEnCours,
    required this.onModifier,
    required this.onModifierPhoto,
    required this.loc,
  });

  final String id;
  final _GroupeAnimal? groupe;
  final Color couleur;
  final InfoAnimal info;
  final bool photoEnCours;
  final VoidCallback onModifier;
  final VoidCallback onModifierPhoto;
  final AppLocalizations loc;

  @override
  Widget build(BuildContext context) {
    const double diametre = 62;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _AnimauxPageState._bordure),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F145A3A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  button: true,
                  label: loc.editAnimalPhoto,
                  child: GestureDetector(
                    onTap: photoEnCours ? null : onModifierPhoto,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: diametre,
                          height: diametre,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _AnimauxPageState._vertClair,
                            border: Border.all(
                              color: _AnimauxPageState._vert,
                              width: 2,
                            ),
                          ),
                          child: ClipOval(
                            child: info.photoDisponible
                                ? _PhotoAnimal(
                                    id: id,
                                    version: info.photoVersion,
                                    couleur: couleur,
                                    width: diametre,
                                    height: diametre,
                                  )
                                : Center(
                                    child: Icon(
                                      Icons.pets_rounded,
                                      color: couleur,
                                      size: 27,
                                    ),
                                  ),
                          ),
                        ),
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            width: 23,
                            height: 23,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _AnimauxPageState._bordure,
                              ),
                            ),
                            child: Center(
                              child: photoEnCours
                                  ? const SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.camera_alt_rounded,
                                      color: _AnimauxPageState._vert,
                                      size: 13,
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              id,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _AnimauxPageState._vertFonce,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Tooltip(
                            message: loc.editInformation,
                            child: Material(
                              color: _AnimauxPageState._vertClair,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: onModifier,
                                child: const SizedBox(
                                  width: 36,
                                  height: 36,
                                  child: Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: _AnimauxPageState._vertFonce,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      _InfoPill(
                        icon: (groupe?.individuel ?? false)
                            ? Icons.home_outlined
                            : Icons.groups_rounded,
                        label: groupe?.nom ?? loc.unknownGroup,
                        color: groupe?.couleur ?? _AnimauxPageState._vert,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.agriculture_outlined,
                            color: _AnimauxPageState._vert,
                            size: 16,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              info.ferme,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _AnimauxPageState._texteSecondaire,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (info.type != null || info.sexeTexte != null) ...[
                        const SizedBox(height: 7),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (info.type != null)
                              _InfoPill(
                                icon: Icons.category_outlined,
                                label: _AnimauxPageState._localiserType(
                                  info.type,
                                  loc,
                                )!,
                                color: _AnimauxPageState._violet,
                              ),
                            if (info.sexeTexte != null)
                              _InfoPill(
                                icon: info.sexe == 'male'
                                    ? Icons.male_rounded
                                    : Icons.female_rounded,
                                label: info.sexe == 'male'
                                    ? loc.male
                                    : loc.female,
                                color: info.sexe == 'male'
                                    ? _AnimauxPageState._bleu
                                    : _AnimauxPageState._rose,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (info.vide) ...[
              const SizedBox(height: 12),
              Material(
                color: _AnimauxPageState._vertClair.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: onModifier,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.add_circle_outline_rounded,
                          size: 20,
                          color: _AnimauxPageState._vert,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            loc.addAnimalDetails,
                            style: const TextStyle(
                              color: _AnimauxPageState._vertFonce,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 14,
                          color: _AnimauxPageState._vert,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ] else if (info.age != null || info.poids != null) ...[
              const SizedBox(height: 11),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  if (info.age != null)
                    _DetailAnimal(
                      icon: Icons.cake_outlined,
                      text: _AnimauxPageState._ageAnimal(info.age, loc)!,
                    ),
                  if (info.poids != null)
                    _DetailAnimal(
                      icon: Icons.monitor_weight_outlined,
                      text: _AnimauxPageState._poidsAnimal(info.poids)!,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 15),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailAnimal extends StatelessWidget {
  const _DetailAnimal({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _AnimauxPageState._texteSecondaire, size: 16),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: _AnimauxPageState._texte,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
