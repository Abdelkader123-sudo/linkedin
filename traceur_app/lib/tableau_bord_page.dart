import 'package:flutter/material.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'fond_page.dart';
import 'ws_service.dart';

// ---------------------------------------------------------------------------
// Palette (contrastes vérifiés pour lecture en plein soleil)
// ---------------------------------------------------------------------------
const Color _encre = Color(0xFF1F3629);
const Color _vert = Color(0xFF548D5D);
const Color _vertFonce = Color(0xFF2F6B3B);
const Color _texteSecondaire = Color(0xFF55665B);
const Color _rouge = Color(0xFFB3261E);
const Color _orange = Color(0xFFC25E00);
const Color _surface = Color(0xFFFEFFFC);

// ---------------------------------------------------------------------------
// Helpers de lecture défensive des données
// ---------------------------------------------------------------------------
Map<String, dynamic>? _asMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;

List<dynamic> _asList(dynamic v) => v is List ? v : const <dynamic>[];

int _asInt(dynamic v) {
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '') ?? 0;
}

double _asDouble(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse(v?.toString() ?? '') ?? 0;
}

String _nombreLisible(dynamic v) {
  if (v == null) return '—';
  if (v is num && v == v.roundToDouble()) return v.toInt().toString();
  return v.toString();
}

List<String> _identifiantsAnimaux(dynamic v) => _asList(v)
    .where((a) => a != null)
    .map((a) => a.toString())
    .toList();

String _emojiEspece(String cle) {
  final c = cle.toLowerCase();
  if (c.contains('mouton') || c.contains('sheep') || c.contains('brebis')) {
    return '🐑';
  }
  if (c.contains('ch\u00e8vre') || c.contains('chevre') || c.contains('goat')) {
    return '🐐';
  }
  if (c.contains('bovin') || c.contains('vache') || c.contains('cow')) {
    return '🐄';
  }
  if (c.contains('cheval') || c.contains('horse')) return '🐎';
  return '🐾';
}

// ---------------------------------------------------------------------------
// Textes qui n'existent pas encore dans les fichiers .arb
// (à migrer ensuite dans l10n : fr / en / ar)
// ---------------------------------------------------------------------------
class _Txt {
  _Txt(BuildContext context)
      : _lc = Localizations.localeOf(context).languageCode;

  final String _lc;

  String _p(String fr, String en, String ar) =>
      _lc == 'en' ? en : (_lc == 'ar' ? ar : fr);

  String get tagline => _p(
        'Surveiller • Protéger • Agir',
        'Monitor • Protect • Act',
        'راقب • احمِ • تصرّف',
      );
  String get notifications =>
      _p('Notifications', 'Notifications', 'الإشعارات');
  String get greeting => _p('Bonjour !', 'Hello!', 'مرحبًا!');
  String get allGoodTitle =>
      _p('Tout est en ordre', 'All is well', 'كل شيء على ما يرام');
  String get allGoodSub => _p(
        'Aucun animal éloigné du troupeau.',
        'No animal is away from the herd.',
        'لا يوجد أي حيوان بعيد عن القطيع.',
      );
  String get watchTitle =>
      _p('À surveiller', 'Keep an eye on it', 'تحتاج إلى مراقبة');
  String get watchSub => _p(
        'Des animaux sont séparés du troupeau, sans dépasser le seuil.',
        'Some animals are apart from the herd, within the threshold.',
        'بعض الحيوانات منفصلة عن القطيع دون تجاوز الحد.',
      );
  String alertTitle(int n) => _lc == 'en'
      ? (n == 1 ? '1 alert to check' : '$n alerts to check')
      : _lc == 'ar'
          ? '$n تنبيه للمراجعة'
          : (n == 1 ? '1 alerte à vérifier' : '$n alertes à vérifier');
  String get alertSub => _p(
        'Des animaux sont trop éloignés du troupeau principal.',
        'Some animals are too far from the main herd.',
        'بعض الحيوانات بعيدة جدًا عن القطيع الرئيسي.',
      );
  String get seeDetails => _p('Voir détails', 'Details', 'التفاصيل');
  String get seeMap =>
      _p('Voir sur la carte', 'View on map', 'عرض على الخريطة');
  String get mapTooltip => _p('Carte', 'Map', 'الخريطة');
  String get animalIds =>
      _p('Animaux concernés', 'Animals involved', 'الحيوانات المعنية');
  String more(int n) => _p('+$n autres', '+$n more', '+$n أخرى');
}

// ---------------------------------------------------------------------------
// Page
// ---------------------------------------------------------------------------
class TableauDeBordPage extends StatelessWidget {
  final WsService service;
  final Set<String> pagesDisponibles;
  final ValueChanged<String> onNavigate;

  const TableauDeBordPage({
    super.key,
    required this.service,
    required this.pagesDisponibles,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final troupeau = _asMap(service.troupeau);
        final statutOk = troupeau?['statut'] == 'ok';
        final grand = statutOk ? _asMap(troupeau?['grand_troupeau']) : null;

        final groupes = _asList(troupeau?['autres_groupes'])
            .map(_asMap)
            .whereType<Map<String, dynamic>>()
            .toList()
          ..sort(_comparerGravite);
        final idsGrand = _identifiantsAnimaux(grand?['animaux']);

        return FondPage(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: DecoratedBox(
              // Semi-transparent : la photo de fond reste visible.
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFFF0F6ED).withValues(alpha: 0.94),
                    const Color(0xFFF8FAF6).withValues(alpha: 0.96),
                    const Color(0xFFF3F7F1).withValues(alpha: 0.97),
                  ],
                ),
              ),
              child: SafeArea(
                bottom: false,
                // Évite que les gros réglages de police cassent la mise en page.
                child: MediaQuery.withClampedTextScaling(
                  minScaleFactor: 1,
                  maxScaleFactor: 1.3,
                  child: Column(
                    children: [
                      _BarreHaut(
                        alertes: groupes
                            .where((g) => g['depasse_seuil'] == true)
                            .length,
                        onNotifications: pagesDisponibles.contains('alerts')
                            ? () => onNavigate('alerts')
                            : null,
                      ),
                      Expanded(
                        child: grand == null
                            ? _EtatVide(troupeau: troupeau, statutOk: statutOk)
                            : _Contenu(
                                grand: grand,
                                idsGrand: idsGrand,
                                groupes: groupes,
                              onVoirDetails:
                                  pagesDisponibles.contains('herds')
                                      ? () => onNavigate('herds')
                                      : null,
                              onVoirCarte: pagesDisponibles.contains('map')
                                  ? (_) => onNavigate('map')
                                  : null,
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Les groupes les plus urgents d'abord : seuil dépassé, puis écart décroissant.
  static int _comparerGravite(Map<String, dynamic> a, Map<String, dynamic> b) {
    final sa = a['depasse_seuil'] == true ? 0 : 1;
    final sb = b['depasse_seuil'] == true ? 0 : 1;
    if (sa != sb) return sa - sb;
    return _asDouble(b['ecart_m']).compareTo(_asDouble(a['ecart_m']));
  }
}

// ---------------------------------------------------------------------------
// Barre du haut
// ---------------------------------------------------------------------------
class _BarreHaut extends StatelessWidget {
  const _BarreHaut({required this.alertes, this.onNotifications});

  final int alertes;
  final VoidCallback? onNotifications;

  @override
  Widget build(BuildContext context) {
    final t = _Txt(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 18, 6),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.pets, color: _vert, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Smart Livestock',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _encre,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  t.tagline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _vertFonce,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: t.notifications,
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              elevation: 2,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onNotifications,
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: Center(
                    // Pastille uniquement s'il y a vraiment des alertes.
                    child: Badge(
                      isLabelVisible: alertes > 0,
                      label: Text('$alertes'),
                      backgroundColor: _rouge,
                      child: const Icon(Icons.notifications,
                          color: _encre, size: 28),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// États vides
// ---------------------------------------------------------------------------
class _EtatVide extends StatelessWidget {
  const _EtatVide({required this.troupeau, required this.statutOk});

  final Map<String, dynamic>? troupeau;
  final bool statutOk;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final enAttente = troupeau == null;
    final String titre;
    final String description;

    if (enAttente) {
      titre = loc.waitingForData;
      description = loc.groupsWillAppearHere;
    } else if (statutOk) {
      titre = loc.herdDataIncomplete;
      description = loc.grandHerdNotYetDisplayed;
    } else {
      titre = loc.noHerdDetected;
      description = loc.groupAppearsWhenEnoughAnimals;
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: _Carte(
          padding: const EdgeInsets.all(24),
          child: Semantics(
            liveRegion: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE3F0E3),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    enAttente
                        ? Icons.hourglass_top_rounded
                        : Icons.groups_2_outlined,
                    size: 36,
                    color: _vertFonce,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  titre,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _encre,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _texteSecondaire,
                    fontSize: 15,
                    height: 1.5,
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
// Contenu principal
// ---------------------------------------------------------------------------
class _Contenu extends StatelessWidget {
  const _Contenu({
    required this.grand,
    required this.idsGrand,
    required this.groupes,
    this.onVoirDetails,
    this.onVoirCarte,
  });

  final Map<String, dynamic> grand;
  final List<String> idsGrand;
  final List<Map<String, dynamic>> groupes;
  final VoidCallback? onVoirDetails;
  final ValueChanged<Map<String, dynamic>>? onVoirCarte;

  @override
  Widget build(BuildContext context) {
    final salutation = _Txt(context).greeting;
    final animauxGrand = _asInt(
      grand['nb_animaux'] ?? _identifiantsAnimaux(grand['animaux']).length,
    );
    final alertes = groupes.where((g) => g['depasse_seuil'] == true).length;
    final isoles = groupes.where((g) => g['type'] == 'individuel').length;
    // Espace pour la barre de navigation basse (adaptatif, plus de "110" figé).
    final bas = MediaQuery.paddingOf(context).bottom + 96;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Text(
                    salutation,
                    style: const TextStyle(
                      color: _vertFonce,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _BandeauEtat(
                    alertes: alertes,
                    nbGroupes: groupes.length,
                    animauxGrand: animauxGrand,
                    isoles: isoles,
                  ),
                  const SizedBox(height: 16),
                  _CarteGrandTroupeau(
                    nombre: animauxGrand,
                    especes: _asMap(grand['especes']),
                    animaux: idsGrand,
                    onVoirDetails: onVoirDetails,
                  ),
                  const SizedBox(height: 22),
                  _TitreGroupes(nombre: groupes.length),
                  const SizedBox(height: 12),
                ]),
              ),
            ),
            if (groupes.isEmpty)
              const SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: 18),
                sliver: SliverToBoxAdapter(child: _AucunGroupe()),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                // Construction paresseuse : reste fluide avec beaucoup de groupes.
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _CarteGroupe(
                        groupe: groupes[i],
                        onVoirCarte: onVoirCarte,
                      ),
                    ),
                    childCount: groupes.length,
                  ),
                ),
              ),
            SliverToBoxAdapter(child: SizedBox(height: bas)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bandeau d'état : la réponse à « est-ce que tout va bien ? »
// ---------------------------------------------------------------------------
class _BandeauEtat extends StatelessWidget {
  const _BandeauEtat({
    required this.alertes,
    required this.nbGroupes,
    required this.animauxGrand,
    required this.isoles,
  });

  final int alertes;
  final int nbGroupes;
  final int animauxGrand;
  final int isoles;

  @override
  Widget build(BuildContext context) {
    final t = _Txt(context);
    final loc = AppLocalizations.of(context)!;

    final Color fond;
    final IconData icone;
    final String titre;
    final String sous;

    if (alertes > 0) {
      fond = _rouge;
      icone = Icons.warning_amber_rounded;
      titre = t.alertTitle(alertes);
      sous = t.alertSub;
    } else if (nbGroupes > 0) {
      fond = _orange;
      icone = Icons.visibility_outlined;
      titre = t.watchTitle;
      sous = t.watchSub;
    } else {
      fond = _vertFonce;
      icone = Icons.check_circle_outline_rounded;
      titre = t.allGoodTitle;
      sous = t.allGoodSub;
    }

    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: fond,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: fond.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icone, color: fond, size: 34),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titre,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        sous,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Chiffre(
                    valeur: animauxGrand,
                    libelle: loc.herdGroupLabel,
                    icone: Icons.groups,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Chiffre(
                    valeur: nbGroupes,
                    libelle: loc.isolatedGroups,
                    icone: Icons.group_work_outlined,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Chiffre(
                    valeur: isoles,
                    libelle: loc.animalsAlone,
                    icone: Icons.person_pin_circle_outlined,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Chiffre extends StatelessWidget {
  const _Chiffre({
    required this.valeur,
    required this.libelle,
    required this.icone,
  });

  final int valeur;
  final String libelle;
  final IconData icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, color: Colors.white, size: 24),
          const SizedBox(height: 4),
          Text(
            '$valeur',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              height: 1.1,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            libelle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              height: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Grand troupeau
// ---------------------------------------------------------------------------
class _CarteGrandTroupeau extends StatelessWidget {
  const _CarteGrandTroupeau({
    required this.nombre,
    required this.especes,
    required this.animaux,
    this.onVoirDetails,
  });

  final int nombre;

  /// Optionnel : { "Moutons": 40, "Chèvres": 12, ... }. Rien d'inventé si absent.
  final Map<String, dynamic>? especes;
  final List<String> animaux;
  final VoidCallback? onVoirDetails;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final t = _Txt(context);
    final lignes = especes?.entries
            .where((e) => _asInt(e.value) > 0)
            .toList() ??
        const <MapEntry<String, dynamic>>[];

    return _Carte(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups, color: _vertFonce, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loc.herdGroupLabel,
                      style: const TextStyle(
                        color: _vertFonce,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      loc.animalsInGroup(nombre),
                      style: const TextStyle(
                        color: _texteSecondaire,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (lignes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in lignes)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF4E8),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      '${_emojiEspece(e.key)}  ${e.key} · ${_asInt(e.value)}',
                      style: const TextStyle(
                        color: _encre,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (animaux.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              t.animalIds,
              style: const TextStyle(
                color: _texteSecondaire,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final id in animaux.take(6)) _PuceId(texte: id),
                if (animaux.length > 6)
                  _PuceId(texte: t.more(animaux.length - 6), discret: true),
              ],
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.tonalIcon(
              onPressed: onVoirDetails,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD8F0D8),
                foregroundColor: _vertFonce,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_forward, size: 20),
              label: Text(
                t.seeDetails,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Autres groupes
// ---------------------------------------------------------------------------
class _TitreGroupes extends StatelessWidget {
  const _TitreGroupes({required this.nombre});

  final int nombre;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Row(
      children: [
        const Icon(Icons.pets, color: _vertFonce, size: 30),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            loc.otherGroups,
            style: const TextStyle(
              color: _vertFonce,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF4E8),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _vert.withValues(alpha: 0.5)),
          ),
          child: Text(
            '$nombre',
            style: const TextStyle(
              color: _vertFonce,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _AucunGroupe extends StatelessWidget {
  const _AucunGroupe();

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return _Carte(
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: _vertFonce),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              loc.noOtherGroups,
              style: const TextStyle(
                color: _texteSecondaire,
                fontSize: 15,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CarteGroupe extends StatelessWidget {
  const _CarteGroupe({required this.groupe, this.onVoirCarte});

  final Map<String, dynamic> groupe;
  final ValueChanged<Map<String, dynamic>>? onVoirCarte;

  static const int _maxIdentifiants = 6;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final t = _Txt(context);

    final estIndividuel = groupe['type'] == 'individuel';
    final depasseSeuil = groupe['depasse_seuil'] == true;
    final zone = _asMap(groupe['zone']) ?? <String, dynamic>{};
    final animaux = _identifiantsAnimaux(zone['animaux']);
    final nombre = _asInt(zone['nb_animaux'] ?? animaux.length);
    final ecart = groupe['ecart_m'];

    // Rouge = urgent, orange = à surveiller (texte foncé pour le contraste).
    final Color couleur = depasseSeuil ? _rouge : _orange;
    final String titre = estIndividuel ? loc.isolatedAnimal : loc.smallHerd;
    final String distance = ecart == null
        ? loc.distanceUnavailable
        : loc.distanceFromMainHerd(_nombreLisible(ecart));

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14294334),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Liseré de gravité (suit le sens de lecture : gauche en FR, droite en AR)
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: 8,
            child: ColoredBox(color: couleur),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(22, 16, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: couleur.withValues(alpha: 0.14),
                      child: Icon(
                        estIndividuel ? Icons.pets : Icons.groups_2,
                        color: couleur,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titre,
                            style: const TextStyle(
                              color: _encre,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            loc.animalsInGroup(nombre),
                            style: const TextStyle(
                              color: _texteSecondaire,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _Badge(
                  texte:
                      depasseSeuil ? loc.thresholdExceeded : loc.belowThreshold,
                  couleur: couleur,
                  icone: depasseSeuil
                      ? Icons.error_outline
                      : Icons.info_outline,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.straighten, color: _vertFonce, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        distance,
                        style: const TextStyle(
                          color: _encre,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (animaux.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    t.animalIds,
                    style: const TextStyle(
                      color: _texteSecondaire,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final id in animaux.take(_maxIdentifiants))
                        _PuceId(texte: id),
                      if (animaux.length > _maxIdentifiants)
                        _PuceId(
                          texte: t.more(animaux.length - _maxIdentifiants),
                          discret: true,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Tooltip(
                  message: t.mapTooltip,
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed:
                          onVoirCarte == null ? null : () => onVoirCarte!(groupe),
                      style: FilledButton.styleFrom(
                        backgroundColor: _vertFonce,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      icon: const Icon(Icons.map_outlined, size: 22),
                      label: Text(
                        t.seeMap,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.texte,
    required this.couleur,
    required this.icone,
  });

  final String texte;
  final Color couleur;
  final IconData icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, color: couleur, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              texte,
              style: TextStyle(
                color: couleur,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PuceId extends StatelessWidget {
  const _PuceId({required this.texte, this.discret = false});

  final String texte;
  final bool discret;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: discret ? Colors.transparent : const Color(0xFFEAF4E8),
        borderRadius: BorderRadius.circular(14),
        border: discret ? Border.all(color: _vert.withValues(alpha: 0.5)) : null,
      ),
      child: Text(
        texte,
        style: const TextStyle(
          color: _encre,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Carte générique
// ---------------------------------------------------------------------------
class _Carte extends StatelessWidget {
  const _Carte({required this.child, this.padding});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14294334),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}