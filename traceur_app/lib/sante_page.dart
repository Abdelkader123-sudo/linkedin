import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'animaux_api.dart';
import 'auth_service.dart';
import 'sante_api.dart';
import 'ws_service.dart';

// ---------------------------------------------------------------------------
// Palette : papier chaud, vert forêt, laiton + une couleur par type de soin
// ---------------------------------------------------------------------------
const Color _surface = Color(0xFFFFFEFB);
const Color _surfaceDouce = Color(0xFFFAF7F0);
const Color _encre = Color(0xFF121E18);
const Color _secondaire = Color(0xFF49564D);
const Color _vert = Color(0xFF1B6849);
const Color _vertMoyen = Color(0xFF153E30);
const Color _laitonTexte = Color(0xFF7B5B1C);
const Color _bordure = Color(0xFFD9D6C9);
const Color _rouge = Color(0xFFA82A2A);
const Color _brique = Color(0xFFB4572B);
const Color _ardoise = Color(0xFF2F5F7A);

const double _rayon = 12;

// ---------------------------------------------------------------------------
// Helpers (langue, types, dates)
// ---------------------------------------------------------------------------
bool _estAr(BuildContext c) => Localizations.localeOf(c).languageCode == 'ar';
String _tr(BuildContext c, String fr, String ar) => _estAr(c) ? ar : fr;

String _normaliserType(String type) => type == 'pesee' ? 'poids' : type;

class _MetaType {
  const _MetaType(this.icone, this.couleur);
  final IconData icone;
  final Color couleur;
}

_MetaType _meta(String type) => switch (type) {
  'vaccination' => const _MetaType(Icons.vaccines_outlined, _vert),
  'traitement' => const _MetaType(Icons.medication_outlined, _brique),
  'consultation' => const _MetaType(Icons.medical_services_outlined, _ardoise),
  'poids' => const _MetaType(Icons.monitor_weight_outlined, _laitonTexte),
  _ => const _MetaType(Icons.sticky_note_2_outlined, _secondaire),
};

String _libelleType(AppLocalizations loc, String type) => switch (type) {
  'vaccination' => loc.healthTypeVaccination,
  'traitement' => loc.healthTypeTreatment,
  'consultation' => loc.healthTypeConsultation,
  'poids' => loc.healthTypeWeight,
  _ => loc.healthTypeNote,
};

/// Suggestions rapides de titres, pour éviter de taper sur le terrain.
List<(String, String)> _suggestions(String type) => switch (type) {
  'vaccination' => const [
    ('Fièvre aphteuse', 'الحمى القلاعية'),
    ('Entérotoxémie', 'التسمم المعوي'),
    ('Brucellose', 'البروسيلا'),
    ('Clavelée', 'جدري الغنم'),
  ],
  'traitement' => const [
    ('Vermifuge', 'مضاد الديدان'),
    ('Antibiotique', 'مضاد حيوي'),
    ('Anti-inflammatoire', 'مضاد التهاب'),
    ('Vitamines', 'فيتامينات'),
  ],
  'consultation' => const [
    ('Visite vétérinaire', 'زيارة بيطري'),
    ('Diagnostic de gestation', 'تشخيص الحمل'),
    ('Boiterie', 'عرج'),
  ],
  'poids' => const [('Pesée', 'وزن')],
  _ => const [('Mise bas', 'ولادة'), ('Saillie', 'تلقيح'), ('Sevrage', 'فطام')],
};

int? _joursRestants(EvenementSante e) {
  final echeance = e.prochaineEcheance;
  if (echeance == null) return null;
  final aujourdhui = DateUtils.dateOnly(DateTime.now());
  return DateUtils.dateOnly(echeance.toLocal()).difference(aujourdhui).inDays;
}

// ---------------------------------------------------------------------------
// Analyse du carnet : rappels actifs, retards, poids
// ---------------------------------------------------------------------------
class _Analyse {
  _Analyse._(
    this.joursParId,
    this.aSurveiller,
    this.enRetard,
    this.bientot,
    this.pesees,
  );

  /// Jours restants avant l'échéance, uniquement pour les rappels « actifs ».
  final Map<String, int> joursParId;
  final List<EvenementSante> aSurveiller;
  final int enRetard;
  final int bientot;
  final List<EvenementSante> pesees;

  factory _Analyse.depuis(List<EvenementSante> evenements) {
    // Un rappel n'est actif que s'il vient du dernier soin de même nature :
    // si le vaccin a été refait depuis, l'ancienne échéance ne compte plus.
    final derniers = <String, EvenementSante>{};
    for (final e in evenements) {
      final cle = '${_normaliserType(e.type)}|${e.titre.trim().toLowerCase()}';
      final actuel = derniers[cle];
      if (actuel == null || e.date.isAfter(actuel.date)) derniers[cle] = e;
    }

    final jours = <String, int>{};
    final surveiller = <EvenementSante>[];
    var retard = 0;
    var bientot = 0;
    for (final e in derniers.values) {
      final j = _joursRestants(e);
      if (j == null) continue;
      jours[e.id.toString()] = j;
      surveiller.add(e);
      if (j < 0) {
        retard++;
      } else if (j <= 30) {
        bientot++;
      }
    }
    surveiller.sort(
      (a, b) => a.prochaineEcheance!.compareTo(b.prochaineEcheance!),
    );

    final pesees =
        evenements
            .where(
              (e) => _normaliserType(e.type) == 'poids' && e.poidsKg != null,
            )
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));

    return _Analyse._(jours, surveiller, retard, bientot, pesees);
  }
}

// ---------------------------------------------------------------------------
// Page
// ---------------------------------------------------------------------------
class SantePage extends StatefulWidget {
  const SantePage({super.key, required this.service});

  final WsService service;

  @override
  State<SantePage> createState() => _SantePageState();
}

class _SantePageState extends State<SantePage> {
  final _recherche = TextEditingController();
  String? _animalId;
  String _filtreType = 'tous';
  List<EvenementSante> _evenements = const [];
  bool _chargement = false;
  bool _depuisCache = false;
  bool _synchronisation = false;
  bool _connexionEtaitActive = false;
  String? _erreur;

  List<String> get _animaux {
    final ids = widget.service.positions.keys.toList()..sort();
    return ids;
  }

  @override
  void initState() {
    super.initState();
    _connexionEtaitActive = widget.service.connecte;
    widget.service.addListener(_surChangementPositions);
    _selectionnerPremierAnimal();
  }

  @override
  void dispose() {
    widget.service.removeListener(_surChangementPositions);
    _recherche.dispose();
    super.dispose();
  }

  void _surChangementPositions() {
    final animalAvant = _animalId;
    final reconnecte = widget.service.connecte && !_connexionEtaitActive;
    _connexionEtaitActive = widget.service.connecte;

    if (_animalId == null && _animaux.isNotEmpty) {
      _selectionnerPremierAnimal();
    } else if (_animalId != null && !_animaux.contains(_animalId)) {
      setState(() {
        _animalId = _animaux.isEmpty ? null : _animaux.first;
        _evenements = const [];
      });
      if (_animalId != null) _charger();
    }

    if (reconnecte && animalAvant != null && _animalId == animalAvant) {
      _charger();
    }
  }

  void _selectionnerPremierAnimal() {
    final animaux = _animaux;
    if (animaux.isEmpty) return;
    _animalId = animaux.first;
    _charger();
  }

  // ----------------------------- Données ------------------------------------
  Future<void> _charger() async {
    final animalId = _animalId;
    if (animalId == null) return;
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final resultat = await SanteApi.charger(animalId);
      if (!mounted || _animalId != animalId) return;
      setState(() {
        _evenements = resultat.evenements;
        _depuisCache = resultat.depuisCache;
      });
    } catch (erreur) {
      if (!mounted || _animalId != animalId) return;
      setState(() {
        _depuisCache = erreur is ErreurConnexionApi;
        _erreur = erreur is ErreurConnexionApi ? null : '$erreur';
      });
    } finally {
      if (mounted && _animalId == animalId) {
        setState(() => _chargement = false);
      }
    }
  }

  void _message(String texte, {bool erreur = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: erreur ? _rouge : _vert,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_rayon),
          ),
          content: Text(texte),
        ),
      );
  }

  Future<void> _choisirAnimal() async {
    HapticFeedback.selectionClick();
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _SelecteurAnimal(animaux: _animaux, actuel: _animalId),
    );
    if (id == null || id == _animalId || !mounted) return;
    setState(() {
      _animalId = id;
      _evenements = const [];
      _depuisCache = false;
      _filtreType = 'tous';
      _recherche.clear();
    });
    _charger();
  }

  Future<void> _ajouter() async {
    final animalId = _animalId;
    if (animalId == null) return;
    HapticFeedback.selectionClick();
    final evenement = await showModalBottomSheet<EvenementSante>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FormulaireSante(animalId: animalId),
    );
    if (evenement == null || !mounted) return;
    try {
      final enregistre = await SanteApi.ajouter(evenement);
      if (!mounted || _animalId != animalId) return;
      HapticFeedback.lightImpact();
      setState(() {
        _evenements = [
          enregistre,
          ..._evenements.where((e) => e.id != enregistre.id),
        ]..sort((a, b) => b.date.compareTo(a.date));
        _depuisCache = false;
      });
      final loc = AppLocalizations.of(context)!;
      _message(enregistre.enAttente ? loc.healthSavedOffline : loc.healthSaved);
    } catch (erreur) {
      if (!mounted) return;
      await _charger();
      if (!mounted) return;
      _message(
        '${AppLocalizations.of(context)!.healthSaveError} $erreur',
        erreur: true,
      );
    }
  }

  Future<void> _synchroniser() async {
    if (_synchronisation) return;
    setState(() => _synchronisation = true);
    try {
      final modificationsAnimaux = await AnimauxApi.synchroniserEnAttente();
      final evenementsSante = await SanteApi.synchroniserEnAttente();
      if (!mounted) return;
      await _charger();
      if (!mounted) return;
      _message(
        AppLocalizations.of(context)!
            .healthSyncComplete(modificationsAnimaux + evenementsSante),
      );
    } catch (erreur) {
      if (!mounted) return;
      _message(
        '${AppLocalizations.of(context)!.healthSyncError} $erreur',
        erreur: true,
      );
    } finally {
      if (mounted) setState(() => _synchronisation = false);
    }
  }

  // ----------------------------- Filtrage -----------------------------------
  List<EvenementSante> _filtrer() {
    final q = _recherche.text.trim().toLowerCase();
    return _evenements.where((e) {
      if (_filtreType != 'tous' && _normaliserType(e.type) != _filtreType) {
        return false;
      }
      if (q.isEmpty) return true;
      return e.titre.toLowerCase().contains(q) ||
          e.note.toLowerCase().contains(q);
    }).toList();
  }

  /// Liste plate : en-têtes de mois (String) + événements.
  List<Object> _construireItems(List<EvenementSante> liste, String locale) {
    final tri = [...liste]..sort((a, b) => b.date.compareTo(a.date));
    final fmt = DateFormat('MMMM y', locale);
    final sortie = <Object>[];
    String? dernierMois;
    for (final e in tri) {
      final mois = fmt.format(e.date.toLocal());
      if (mois != dernierMois) {
        sortie.add(mois);
        dernierMois = mois;
      }
      sortie.add(e);
    }
    return sortie;
  }

  // ----------------------------- Widgets ------------------------------------
  Widget _carteAnimal(AppLocalizations loc) {
    final id = _animalId ?? '';
    return Material(
      color: _surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _bordure),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _choisirAnimal,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _vert.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.pets_rounded, color: _vert),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loc.healthChooseAnimal,
                      style: const TextStyle(
                        color: _laitonTexte,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      id,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _encre,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              if (_animaux.length > 1)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _surfaceDouce,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _bordure),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _tr(context, 'Changer', 'تغيير'),
                        style: const TextStyle(
                          color: _vert,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.unfold_more_rounded,
                        color: _vert,
                        size: 18,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resume(_Analyse a) {
    final dernierPoids = a.pesees.isEmpty ? null : a.pesees.last.poidsKg;
    return Row(
      children: [
        Expanded(
          child: _TuileStat(
            icone: Icons.warning_amber_rounded,
            valeur: '${a.enRetard}',
            libelle: _tr(context, 'En retard', 'متأخرة'),
            couleur: a.enRetard > 0 ? _rouge : _secondaire,
            accentue: a.enRetard > 0,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _TuileStat(
            icone: Icons.event_available_outlined,
            valeur: '${a.bientot}',
            libelle: _tr(context, 'À venir (30 j)', 'قادمة (30 يوم)'),
            couleur: _laitonTexte,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _TuileStat(
            icone: Icons.monitor_weight_outlined,
            valeur: dernierPoids == null
                ? '—'
                : '${dernierPoids.toStringAsFixed(dernierPoids >= 100 ? 0 : 1)} kg',
            libelle: _tr(context, 'Dernier poids', 'آخر وزن'),
            couleur: _vert,
          ),
        ),
      ],
    );
  }

  Widget _aSurveiller(_Analyse a, AppLocalizations loc) {
    final urgentes = a.aSurveiller
        .where((e) => (a.joursParId[e.id.toString()] ?? 999) <= 30)
        .take(4)
        .toList();

    if (urgentes.isEmpty) {
      return _BanniereSante(
        icone: Icons.check_circle_outline_rounded,
        texte: _tr(
          context,
          'Aucun rappel urgent : le carnet est à jour.',
          'لا توجد تذكيرات عاجلة: السجل محدّث.',
        ),
        couleur: _vert,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _bordure),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Row(
              children: [
                const Icon(
                  Icons.notifications_active_outlined,
                  size: 19,
                  color: _laitonTexte,
                ),
                const SizedBox(width: 8),
                Text(
                  _tr(context, 'À surveiller', 'للمتابعة'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _encre,
                  ),
                ),
              ],
            ),
          ),
          for (final e in urgentes)
            InkWell(
              onTap: () => _afficherDetailsSante(
                context,
                e,
                a.joursParId[e.id.toString()],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      _meta(_normaliserType(e.type)).icone,
                      size: 20,
                      color: _meta(_normaliserType(e.type)).couleur,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        e.titre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _encre,
                        ),
                      ),
                    ),
                    _PastilleEcheance(jours: a.joursParId[e.id.toString()]!),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _carteEvolutionPoids(_Analyse a) {
    if (a.pesees.length < 2) return const SizedBox.shrink();
    final recentes = a.pesees.length > 8
        ? a.pesees.sublist(a.pesees.length - 8)
        : a.pesees;
    final dernier = a.pesees.last;
    final precedent = a.pesees[a.pesees.length - 2];
    final delta = dernier.poidsKg! - precedent.poidsKg!;
    final jours = dernier.date.difference(precedent.date).inDays;
    final gmq = jours > 0 ? (delta * 1000 / jours).round() : null;
    final positif = delta >= 0;
    final couleurDelta = positif ? _vert : _rouge;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _bordure),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _tr(context, 'Évolution du poids', 'تطور الوزن'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _encre,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${positif ? '+' : ''}${delta.toStringAsFixed(1)} kg',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: couleurDelta,
                  ),
                ),
                if (gmq != null)
                  Text(
                    _tr(
                      context,
                      '$gmq g/jour sur $jours j',
                      '$gmq غ/يوم خلال $jours يوم',
                    ),
                    style: const TextStyle(color: _secondaire, fontSize: 13),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 130,
            height: 56,
            child: Directionality(
              textDirection: ui.TextDirection.ltr,
              child: CustomPaint(
                painter: _CourbePainter(
                  recentes.map((e) => e.poidsKg!).toList(),
                  _laitonTexte,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _barreFiltres(AppLocalizations loc) {
    final comptes = <String, int>{};
    for (final e in _evenements) {
      final t = _normaliserType(e.type);
      comptes[t] = (comptes[t] ?? 0) + 1;
    }
    final filtres = <(String, String, int)>[
      ('tous', _tr(context, 'Tous', 'الكل'), _evenements.length),
      ('vaccination', loc.healthTypeVaccination, comptes['vaccination'] ?? 0),
      ('traitement', loc.healthTypeTreatment, comptes['traitement'] ?? 0),
      ('poids', loc.healthTypeWeight, comptes['poids'] ?? 0),
      (
        'consultation',
        loc.healthTypeConsultation,
        comptes['consultation'] ?? 0,
      ),
      ('note', loc.healthTypeNote, comptes['note'] ?? 0),
    ];

    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: filtres.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (cle, libelle, nombre) = filtres[index];
          final actif = _filtreType == cle;
          return ChoiceChip(
            label: Text(
              nombre > 0 && cle != 'tous' ? '$libelle · $nombre' : libelle,
            ),
            selected: actif,
            showCheckmark: false,
            onSelected: (_) {
              HapticFeedback.selectionClick();
              setState(() => _filtreType = cle);
            },
            selectedColor: _vert,
            backgroundColor: _surface,
            labelStyle: TextStyle(
              color: actif ? Colors.white : _encre,
              fontSize: 14,
              fontWeight: actif ? FontWeight.w700 : FontWeight.w500,
            ),
            side: BorderSide(color: actif ? _vert : _bordure),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
          );
        },
      ),
    );
  }

  Widget _champRecherche() => TextField(
    controller: _recherche,
    onChanged: (_) => setState(() {}),
    textInputAction: TextInputAction.search,
    decoration: InputDecoration(
      hintText: _tr(context, 'Rechercher un soin…', 'ابحث عن علاج…'),
      isDense: true,
      filled: true,
      fillColor: _surface,
      prefixIcon: const Icon(Icons.search_rounded, color: _secondaire),
      suffixIcon: _recherche.text.isEmpty
          ? null
          : IconButton(
              icon: const Icon(Icons.close_rounded, size: 20),
              onPressed: () => setState(_recherche.clear),
            ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(_rayon),
        borderSide: const BorderSide(color: _bordure),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(_rayon),
        borderSide: const BorderSide(color: _bordure),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(_rayon),
        borderSide: const BorderSide(color: _vert, width: 1.8),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final ar = _estAr(context);
    final animaux = _animaux;
    final locale = Localizations.localeOf(context).toString();
    final analyse = _Analyse.depuis(_evenements);
    final enAttente = _evenements.where((e) => e.enAttente).length;
    final liste = _filtrer();
    final items = _construireItems(liste, locale);
    final aDesEvenements = _evenements.isNotEmpty;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: _vertMoyen,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: Icon(
            ar ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              loc.healthTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              _tr(context, 'Carnet sanitaire & soins', 'السجل الصحي والعلاجات'),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: animaux.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: _ajouter,
              backgroundColor: _vert,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                loc.healthAdd,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
      body: SafeArea(
        child: animaux.isEmpty
            ? _EtatSante(
                icone: Icons.pets_outlined,
                message: loc.healthNoAnimals,
              )
            : RefreshIndicator(
                color: _vert,
                onRefresh: _charger,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _carteAnimal(loc),
                            if (_chargement && aDesEvenements) ...[
                              const SizedBox(height: 8),
                              const ClipRRect(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(4),
                                ),
                                child: LinearProgressIndicator(
                                  minHeight: 3,
                                  color: _vert,
                                  backgroundColor: _bordure,
                                ),
                              ),
                            ],
                            if (_depuisCache) ...[
                              const SizedBox(height: 10),
                              _BanniereSante(
                                icone: Icons.cloud_off_rounded,
                                texte: loc.healthOfflineBanner,
                                couleur: _laitonTexte,
                              ),
                            ],
                            if (enAttente > 0) ...[
                              const SizedBox(height: 10),
                              _BanniereSante(
                                icone: Icons.sync_problem_rounded,
                                texte: loc.healthPendingCount(enAttente),
                                couleur: _laitonTexte,
                                action: _synchronisation ? null : _synchroniser,
                                libelleAction: loc.healthSync,
                              ),
                            ],
                            if (_erreur != null) ...[
                              const SizedBox(height: 10),
                              _BanniereSante(
                                icone: Icons.error_outline_rounded,
                                texte: _tr(
                                  context,
                                  'Impossible de charger le carnet.',
                                  'تعذر تحميل السجل.',
                                ),
                                couleur: _rouge,
                                action: _chargement ? null : _charger,
                                libelleAction: _tr(
                                  context,
                                  'Réessayer',
                                  'إعادة المحاولة',
                                ),
                              ),
                            ],
                            if (aDesEvenements) ...[
                              const SizedBox(height: 12),
                              _resume(analyse),
                              const SizedBox(height: 12),
                              _aSurveiller(analyse, loc),
                              if (analyse.pesees.length >= 2) ...[
                                const SizedBox(height: 12),
                                _carteEvolutionPoids(analyse),
                              ],
                            ],
                            const SizedBox(height: 18),
                            Text(
                              loc.healthHistory,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: _encre,
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ),
                      ),
                    ),
                    if (aDesEvenements)
                      SliverToBoxAdapter(child: _barreFiltres(loc)),
                    if (_evenements.length >= 8)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                          child: _champRecherche(),
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 8)),
                    if (_chargement && !aDesEvenements)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: CircularProgressIndicator(color: _vert),
                        ),
                      )
                    else if (liste.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _EtatSante(
                          icone: Icons.medical_services_outlined,
                          message: aDesEvenements
                              ? _tr(
                                  context,
                                  'Aucun résultat pour ce filtre.',
                                  'لا توجد نتائج لهذا التصفية.',
                                )
                              : loc.healthEmpty,
                          libelleAction: aDesEvenements ? null : loc.healthAdd,
                          action: aDesEvenements ? null : _ajouter,
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverList.builder(
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            if (item is String) {
                              return Padding(
                                padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
                                child: Text(
                                  item.toUpperCase(),
                                  style: TextStyle(
                                    color: _laitonTexte,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: ar ? 0 : 0.8,
                                  ),
                                ),
                              );
                            }
                            final e = item as EvenementSante;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _CarteSante(
                                evenement: e,
                                typeNormalise: _normaliserType(e.type),
                                jours: analyse.joursParId[e.id.toString()],
                              ),
                            );
                          },
                        ),
                      ),
                    // Espace pour que le bouton flottant ne cache pas le dernier item
                    const SliverToBoxAdapter(child: SizedBox(height: 96)),
                  ],
                ),
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sélecteur d'animal (avec recherche pour les grands troupeaux)
// ---------------------------------------------------------------------------
class _SelecteurAnimal extends StatefulWidget {
  const _SelecteurAnimal({required this.animaux, required this.actuel});

  final List<String> animaux;
  final String? actuel;

  @override
  State<_SelecteurAnimal> createState() => _SelecteurAnimalState();
}

class _SelecteurAnimalState extends State<_SelecteurAnimal> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final liste = widget.animaux
        .where((id) => id.toLowerCase().contains(_q.toLowerCase()))
        .toList();
    final hauteurMax = MediaQuery.sizeOf(context).height * 0.7;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: hauteurMax),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: Text(
                  AppLocalizations.of(context)!.healthChooseAnimal,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _encre,
                  ),
                ),
              ),
              if (widget.animaux.length > 6)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: TextField(
                    autofocus: false,
                    onChanged: (v) => setState(() => _q = v),
                    decoration: InputDecoration(
                      hintText: _tr(context, 'Rechercher…', 'بحث…'),
                      isDense: true,
                      filled: true,
                      fillColor: _surfaceDouce,
                      prefixIcon: const Icon(Icons.search_rounded),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(_rayon),
                        borderSide: const BorderSide(color: _bordure),
                      ),
                    ),
                  ),
                ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: liste.length,
                  itemBuilder: (context, i) {
                    final id = liste[i];
                    final actif = id == widget.actuel;
                    return ListTile(
                      minTileHeight: 56,
                      leading: Icon(
                        Icons.pets_outlined,
                        color: actif ? _vert : _secondaire,
                      ),
                      title: Text(
                        id,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: actif ? FontWeight.w800 : FontWeight.w500,
                          color: _encre,
                        ),
                      ),
                      trailing: actif
                          ? const Icon(Icons.check_circle_rounded, color: _vert)
                          : null,
                      onTap: () => Navigator.of(context).pop(id),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Formulaire d'ajout
// ---------------------------------------------------------------------------
class _FormulaireSante extends StatefulWidget {
  const _FormulaireSante({required this.animalId});

  final String animalId;

  @override
  State<_FormulaireSante> createState() => _FormulaireSanteState();
}

class _FormulaireSanteState extends State<_FormulaireSante> {
  final _formKey = GlobalKey<FormState>();
  final _titre = TextEditingController();
  final _note = TextEditingController();
  final _poids = TextEditingController();
  String _type = 'vaccination';
  DateTime _date = DateTime.now();
  DateTime? _echeance;
  bool _echeanceInvalide = false;

  @override
  void dispose() {
    _titre.dispose();
    _note.dispose();
    _poids.dispose();
    super.dispose();
  }

  ThemeData _themeDate(BuildContext context) => Theme.of(context).copyWith(
    colorScheme: Theme.of(context).colorScheme.copyWith(primary: _vert),
  );

  Future<void> _choisirDate({required bool echeance}) async {
    final maintenant = DateTime.now();
    final premiereEcheance = DateUtils.dateOnly(_date);
    var initiale = echeance
        ? (_echeance ?? _date.add(const Duration(days: 30)))
        : _date;
    if (echeance && initiale.isBefore(premiereEcheance)) {
      initiale = premiereEcheance;
    }
    final choisie = await showDatePicker(
      context: context,
      initialDate: initiale,
      firstDate: echeance ? premiereEcheance : DateTime(2000),
      lastDate: DateTime(maintenant.year + (echeance ? 20 : 1)),
      builder: (context, child) =>
          Theme(data: _themeDate(context), child: child!),
    );
    if (choisie == null || !mounted) return;
    setState(() {
      if (echeance) {
        _echeance = choisie;
        _echeanceInvalide = false;
      } else {
        _date = choisie;
        if (_echeance != null &&
            DateUtils.dateOnly(_echeance!)
                .isBefore(DateUtils.dateOnly(choisie))) {
          _echeance = null;
        }
      }
    });
  }

  void _enregistrer() {
    if (!_formKey.currentState!.validate()) return;
    if (_echeance != null &&
        DateUtils.dateOnly(_echeance!).isBefore(DateUtils.dateOnly(_date))) {
      setState(() => _echeanceInvalide = true);
      return;
    }
    final poids = _poids.text.trim().isEmpty
        ? null
        : double.tryParse(_poids.text.trim().replaceAll(',', '.'));
    HapticFeedback.selectionClick();
    Navigator.of(context).pop(
      EvenementSante(
        id: EvenementSante.nouvelIdentifiant(),
        animalId: widget.animalId,
        type: _type,
        titre: _titre.text.trim(),
        date: _date,
        note: _note.text.trim(),
        prochaineEcheance: _type == 'poids' ? null : _echeance,
        poidsKg: _type == 'poids' ? poids : null,
      ),
    );
  }

  InputDecoration _decoChamp(String label) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: _surfaceDouce,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(_rayon),
      borderSide: const BorderSide(color: _bordure),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(_rayon),
      borderSide: const BorderSide(color: _bordure),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(_rayon),
      borderSide: const BorderSide(color: _vert, width: 1.8),
    ),
  );

  void _definirEcheance(int jours) => setState(() {
    _echeance = _date.add(Duration(days: jours));
    _echeanceInvalide = false;
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final fmt = MaterialLocalizations.of(context);
    final poidsRequis = _type == 'poids';
    final types = [
      'vaccination',
      'traitement',
      'consultation',
      'poids',
      'note',
    ];

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          6,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  loc.healthAddTitle,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _encre,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.animalId,
                  style: const TextStyle(color: _laitonTexte, fontSize: 14),
                ),
                const SizedBox(height: 14),
                // Type : chips visuels, un seul geste
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in types)
                      ChoiceChip(
                        avatar: Icon(
                          _meta(t).icone,
                          size: 18,
                          color: _type == t ? Colors.white : _meta(t).couleur,
                        ),
                        label: Text(_libelleType(loc, t)),
                        selected: _type == t,
                        showCheckmark: false,
                        selectedColor: _meta(t).couleur,
                        backgroundColor: _surfaceDouce,
                        labelStyle: TextStyle(
                          color: _type == t ? Colors.white : _encre,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide(
                          color: _type == t ? _meta(t).couleur : _bordure,
                        ),
                        onSelected: (_) => setState(() {
                          _type = t;
                          if (t == 'poids' && _titre.text.trim().isEmpty) {
                            _titre.text = _tr(context, 'Pesée', 'وزن');
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _titre,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _decoChamp(loc.healthTitleField),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? loc.healthRequired
                      : null,
                ),
                // Suggestions : évite de taper au champ
                Wrap(
                  spacing: 8,
                  runSpacing: 0,
                  children: [
                    for (final (fr, ar) in _suggestions(_type))
                      ActionChip(
                        label: Text(_tr(context, fr, ar)),
                        backgroundColor: _surface,
                        side: const BorderSide(color: _bordure),
                        labelStyle: const TextStyle(fontSize: 13),
                        onPressed: () =>
                            setState(() => _titre.text = _tr(context, fr, ar)),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (poidsRequis) ...[
                  TextFormField(
                    controller: _poids,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                    decoration: _decoChamp(loc.healthWeightKg)
                        .copyWith(suffixText: 'kg'),
                    validator: (value) {
                      final nombre = double.tryParse(
                        (value ?? '').trim().replaceAll(',', '.'),
                      );
                      return nombre == null ||
                              !nombre.isFinite ||
                              nombre <= 0 ||
                              nombre > 1500
                          ? loc.healthWeightInvalid
                          : null;
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                OutlinedButton.icon(
                  onPressed: () => _choisirDate(echeance: false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _encre,
                    side: const BorderSide(color: _bordure),
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(_rayon),
                    ),
                  ),
                  icon: const Icon(Icons.event_outlined, color: _vert),
                  label: Text(
                    '${loc.healthDate}: ${fmt.formatMediumDate(_date)}',
                  ),
                ),
                if (!poidsRequis) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _choisirDate(echeance: true),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _encre,
                            side: BorderSide(
                              color: _echeanceInvalide ? _rouge : _bordure,
                            ),
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(_rayon),
                            ),
                          ),
                          icon: const Icon(
                            Icons.notifications_active_outlined,
                            color: _laitonTexte,
                          ),
                          label: Text(
                            _echeance == null
                                ? loc.healthAddDueDate
                                : '${loc.healthDueDate}: ${fmt.formatMediumDate(_echeance!)}',
                          ),
                        ),
                      ),
                      if (_echeance != null)
                        IconButton(
                          tooltip: _tr(
                            context,
                            'Retirer le rappel',
                            'إزالة التذكير',
                          ),
                          onPressed: () => setState(() => _echeance = null),
                          icon: const Icon(Icons.close_rounded),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (jours, fr, ar) in const [
                        (30, '+1 mois', '+ شهر'),
                        (90, '+3 mois', '+ 3 أشهر'),
                        (180, '+6 mois', '+ 6 أشهر'),
                        (365, '+1 an', '+ سنة'),
                      ])
                        ActionChip(
                          label: Text(_tr(context, fr, ar)),
                          backgroundColor: _surface,
                          side: const BorderSide(color: _bordure),
                          labelStyle: const TextStyle(fontSize: 13),
                          onPressed: () => _definirEcheance(jours),
                        ),
                    ],
                  ),
                  if (_echeanceInvalide)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _tr(
                          context,
                          "Le rappel doit être après la date du soin.",
                          'يجب أن يكون التذكير بعد تاريخ العلاج.',
                        ),
                        style: const TextStyle(color: _rouge, fontSize: 13),
                      ),
                    ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _note,
                  maxLines: 3,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _decoChamp(loc.healthNote),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _enregistrer,
                    style: FilledButton.styleFrom(
                      backgroundColor: _vert,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(_rayon),
                      ),
                    ),
                    icon: const Icon(Icons.save_outlined),
                    label: Text(
                      loc.save,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Carte d'un événement
// ---------------------------------------------------------------------------
class _CarteSante extends StatelessWidget {
  const _CarteSante({
    required this.evenement,
    required this.typeNormalise,
    this.jours,
  });

  final EvenementSante evenement;
  final String typeNormalise;

  /// Jours avant l'échéance (null si pas de rappel actif).
  final int? jours;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();
    final date = DateFormat(
      'EEE d MMM',
      locale,
    ).format(evenement.date.toLocal());
    final meta = _meta(typeNormalise);
    final typeLibelle = _libelleType(loc, typeNormalise);

    return Material(
      color: _surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _bordure),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _afficherDetailsSante(context, evenement, jours),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: meta.couleur),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: meta.couleur.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(meta.icone, color: meta.couleur, size: 23),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              evenement.titre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: _encre,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$typeLibelle · $date'
                              '${evenement.poidsKg != null ? ' · ${evenement.poidsKg!.toStringAsFixed(1)} kg' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _secondaire,
                                fontSize: 13.5,
                              ),
                            ),
                            if (jours != null) ...[
                              const SizedBox(height: 6),
                              _PastilleEcheance(jours: jours!),
                            ],
                          ],
                        ),
                      ),
                      if (evenement.enAttente)
                        Tooltip(
                          message: loc.healthPendingSync,
                          child: const Padding(
                            padding: EdgeInsetsDirectional.only(end: 4),
                            child: Icon(
                              Icons.cloud_upload_outlined,
                              color: _laitonTexte,
                              size: 20,
                            ),
                          ),
                        ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: _secondaire,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _afficherDetailsSante(
  BuildContext context,
  EvenementSante evenement,
  int? jours,
) {
  final loc = AppLocalizations.of(context)!;
  final fmt = MaterialLocalizations.of(context);
  final type = _normaliserType(evenement.type);
  final meta = _meta(type);

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: _surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: meta.couleur.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(meta.icone, color: meta.couleur),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        evenement.titre,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: _encre,
                        ),
                      ),
                      Text(
                        '${_libelleType(loc, type)} · '
                        '${fmt.formatMediumDate(evenement.date.toLocal())}',
                        style: const TextStyle(
                          color: _secondaire,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (evenement.poidsKg != null) ...[
              const SizedBox(height: 14),
              Text(
                '${loc.healthWeightKg}: ${evenement.poidsKg!.toStringAsFixed(1)} kg',
                style: const TextStyle(
                  fontSize: 16,
                  color: _encre,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (evenement.prochaineEcheance != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${loc.healthDueDate}: '
                      '${fmt.formatMediumDate(evenement.prochaineEcheance!.toLocal())}',
                      style: const TextStyle(
                        color: _laitonTexte,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (jours != null) _PastilleEcheance(jours: jours),
                ],
              ),
            ],
            if (evenement.note.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _surfaceDouce,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _bordure),
                ),
                child: Text(
                  evenement.note,
                  style: const TextStyle(color: _encre, height: 1.4),
                ),
              ),
            ],
            if (evenement.enAttente) ...[
              const SizedBox(height: 14),
              _BanniereSante(
                icone: Icons.cloud_upload_outlined,
                texte: loc.healthPendingSync,
                couleur: _laitonTexte,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Petits composants
// ---------------------------------------------------------------------------
class _PastilleEcheance extends StatelessWidget {
  const _PastilleEcheance({required this.jours});

  final int jours;

  @override
  Widget build(BuildContext context) {
    final Color couleur;
    final String texte;
    if (jours < 0) {
      couleur = _rouge;
      texte = _tr(context, 'En retard · ${-jours} j', 'متأخر · ${-jours} يوم');
    } else if (jours == 0) {
      couleur = _rouge;
      texte = _tr(context, "Aujourd'hui", 'اليوم');
    } else if (jours <= 7) {
      couleur = _laitonTexte;
      texte = _tr(context, 'Dans $jours j', 'بعد $jours يوم');
    } else {
      couleur = _vert;
      texte = _tr(context, 'Dans $jours j', 'بعد $jours يوم');
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: couleur.withValues(alpha: 0.3)),
      ),
      child: Text(
        texte,
        style: TextStyle(
          color: couleur,
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TuileStat extends StatelessWidget {
  const _TuileStat({
    required this.icone,
    required this.valeur,
    required this.libelle,
    required this.couleur,
    this.accentue = false,
  });

  final IconData icone;
  final String valeur;
  final String libelle;
  final Color couleur;
  final bool accentue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accentue ? couleur.withValues(alpha: 0.08) : _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accentue ? couleur.withValues(alpha: 0.35) : _bordure,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, size: 20, color: couleur),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              valeur,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: couleur,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            libelle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _secondaire, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

class _CourbePainter extends CustomPainter {
  _CourbePainter(this.valeurs, this.couleur);

  final List<double> valeurs;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    if (valeurs.length < 2) return;
    final min = valeurs.reduce((a, b) => a < b ? a : b);
    final max = valeurs.reduce((a, b) => a > b ? a : b);
    final plage = (max - min) == 0 ? 1.0 : (max - min);
    const marge = 6.0;

    Offset point(int i) => Offset(
      marge + i / (valeurs.length - 1) * (size.width - 2 * marge),
      size.height -
          marge -
          (valeurs[i] - min) / plage * (size.height - 2 * marge),
    );

    final chemin = Path()..moveTo(point(0).dx, point(0).dy);
    for (var i = 1; i < valeurs.length; i++) {
      chemin.lineTo(point(i).dx, point(i).dy);
    }
    canvas.drawPath(
      chemin,
      Paint()
        ..color = couleur
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (var i = 0; i < valeurs.length; i++) {
      final dernier = i == valeurs.length - 1;
      canvas.drawCircle(
        point(i),
        dernier ? 4.5 : 3,
        Paint()..color = dernier ? couleur : couleur.withValues(alpha: 0.5),
      );
    }
  }

  @override
  bool shouldRepaint(_CourbePainter old) =>
      old.valeurs != valeurs || old.couleur != couleur;
}

class _BanniereSante extends StatelessWidget {
  const _BanniereSante({
    required this.icone,
    required this.texte,
    required this.couleur,
    this.action,
    this.libelleAction,
  });

  final IconData icone;
  final String texte;
  final Color couleur;
  final VoidCallback? action;
  final String? libelleAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(_rayon),
        border: Border.all(color: couleur.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icone, color: couleur, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texte,
              style: TextStyle(
                color: couleur,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (libelleAction != null)
            TextButton(onPressed: action, child: Text(libelleAction!)),
        ],
      ),
    );
  }
}

class _EtatSante extends StatelessWidget {
  const _EtatSante({
    required this.icone,
    required this.message,
    this.action,
    this.libelleAction,
  });

  final IconData icone;
  final String message;
  final VoidCallback? action;
  final String? libelleAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _bordure),
            ),
            child: Icon(icone, size: 32, color: _vert),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _secondaire, fontSize: 15),
          ),
          if (action != null && libelleAction != null) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: action,
              style: FilledButton.styleFrom(
                backgroundColor: _vert,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(_rayon),
                ),
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(libelleAction!),
            ),
          ],
        ],
      ),
    ),
  );
}
