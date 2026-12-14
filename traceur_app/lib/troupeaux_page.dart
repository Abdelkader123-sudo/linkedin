import 'package:flutter/material.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'app_theme.dart';
import 'ws_service.dart';

Color get _encre => FermeTheme.adapte(
  clair: const Color(0xFF172B24),
  sombre: FermePalette.sombre.textPrimary,
);
Color get _vert => FermeTheme.adapte(
  clair: const Color(0xFF087443),
  sombre: FermePalette.sombre.primary,
);
Color get _vertFonce => FermeTheme.adapte(
  clair: const Color(0xFF064D32),
  sombre: FermePalette.sombre.primaryDark,
);
Color get _vertClair => FermeTheme.adapte(
  clair: const Color(0xFFE8F5EC),
  sombre: FermePalette.sombre.surfaceSecondary,
);
Color get _texteSecondaire => FermeTheme.adapte(
  clair: const Color(0xFF758078),
  sombre: FermePalette.sombre.textSecondary,
);
Color get _rouge => FermeTheme.adapte(
  clair: const Color(0xFFD92D32),
  sombre: FermePalette.sombre.error,
);
Color get _rougeClair => FermeTheme.adapte(
  clair: const Color(0xFFFDEBEC),
  sombre: FermePalette.sombre.error.withValues(alpha: 0.14),
);
Color get _orange => FermeTheme.adapte(
  clair: const Color(0xFFA65E00),
  sombre: FermePalette.sombre.warning,
);
Color get _orangeClair => FermeTheme.adapte(
  clair: const Color(0xFFFFF2D8),
  sombre: FermePalette.sombre.warning.withValues(alpha: 0.14),
);
Color get _surfaceCarte => FermeTheme.adapte(
  clair: const Color(0xFFF8F7F2),
  sombre: FermePalette.sombre.surface,
);
Color get _bordureCarte => FermeTheme.adapte(
  clair: const Color(0xFFE4ECE6),
  sombre: FermePalette.sombre.border,
);

Map<String, dynamic>? _asMap(dynamic valeur) {
  if (valeur is Map) {
    return Map<String, dynamic>.from(valeur);
  }
  return null;
}

List<dynamic> _asList(dynamic valeur) {
  return valeur is List ? valeur : const <dynamic>[];
}

int _asInt(dynamic valeur) {
  if (valeur is num) return valeur.toInt();
  return int.tryParse(valeur?.toString() ?? '') ?? 0;
}

double? _asDouble(dynamic valeur) {
  if (valeur is num) return valeur.toDouble();
  return double.tryParse(valeur?.toString() ?? '');
}

String _nombreLisible(dynamic valeur) {
  if (valeur == null) return '—';
  if (valeur is num && valeur == valeur.roundToDouble()) {
    return valeur.toInt().toString();
  }
  return valeur.toString();
}

List<String> _identifiantsAnimaux(dynamic valeur) {
  return _asList(valeur)
      .where((animal) => animal != null)
      .map((animal) => animal.toString())
      .toList();
}

class TroupeauxPage extends StatelessWidget {
  final WsService service;
  final VoidCallback? onNotifications;
  final VoidCallback? onChangerLangue;
  final VoidCallback? onVoirDetails;

  const TroupeauxPage({
    super.key,
    required this.service,
    this.onNotifications,
    this.onChangerLangue,
    this.onVoirDetails,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) => _construirePage(context, service.troupeau),
    );
  }

  Widget _construirePage(BuildContext context, dynamic donnees) {
    final loc = AppLocalizations.of(context)!;
    final troupeau = _asMap(donnees);
    final statutOk = troupeau?['statut'] == 'ok';
    final grandTroupeau = statutOk ? _asMap(troupeau?['grand_troupeau']) : null;

    final autresGroupes = _asList(troupeau?['autres_groupes'])
        .map(_asMap)
        .whereType<Map<String, dynamic>>()
        .toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _construireBarreHaut(loc),
              Expanded(
                child: grandTroupeau == null
                    ? _construireEtatVide(troupeau, statutOk, loc)
                    : _construireContenu(grandTroupeau, autresGroupes, loc),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Titre et changement de langue ----------

  Widget _construireBarreHaut(AppLocalizations loc) {
    return Container(
      margin: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 8),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 10, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: [_vertFonce, _vert],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A064D32),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: const Icon(
              Icons.groups_2_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.herdsTab,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  loc.herdManagementSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFFE2F2E7),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 7,
                      color: service.connecte
                          ? const Color(0xFF9FE3B3)
                          : const Color(0xFFE7C77E),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        service.connecte
                            ? loc.herdConnectionActive
                            : loc.herdConnectionOffline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFFE2F2E7),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onChangerLangue != null)
            IconButton(
              tooltip: loc.settingsLanguage,
              onPressed: onChangerLangue,
              color: Colors.white,
              icon: const Icon(Icons.language_rounded, size: 25),
            ),
        ],
      ),
    );
  }

  // ---------- États ----------

  Widget _construireEtatVide(
    Map<String, dynamic>? troupeau,
    bool statutOk,
    AppLocalizations loc,
  ) {
    final bool enAttente = troupeau == null;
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
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: _carte(
          padding: const EdgeInsets.all(24),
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
                style: TextStyle(
                  color: _encre,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(color: _texteSecondaire, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Contenu ----------

  Widget _carte({
    required Widget child,
    EdgeInsets? padding,
    Color? fond,
    Color? bordure,
  }) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: fond ?? _surfaceCarte,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: bordure ?? _bordureCarte),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10172B24),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _construireContenu(
    Map<String, dynamic> grandTroupeau,
    List<Map<String, dynamic>> autresGroupes,
    AppLocalizations loc,
  ) {
    final animauxGrand = _nombreAnimaux(grandTroupeau);
    final animauxActifs = _asInt(
      _asMap(service.troupeau)?['animaux_actifs'] ??
          animauxGrand +
              autresGroupes.fold<int>(
                0,
                (total, groupe) =>
                    total + _nombreAnimaux(_asMap(groupe['zone']) ?? {}),
              ),
    );
    final groupesASurveiller =
        autresGroupes
            .where((groupe) => groupe['depasse_seuil'] == true)
            .toList()
          ..sort(
            (a, b) => (_asDouble(b['ecart_m']) ?? -1).compareTo(
              _asDouble(a['ecart_m']) ?? -1,
            ),
          );
    final autresGroupesNormaux = autresGroupes
        .where((groupe) => groupe['depasse_seuil'] != true)
        .toList();

    final elements = <WidgetBuilder>[
      (_) => _construireIndicateurs(
        loc: loc,
        animauxActifs: animauxActifs,
        groupesASurveiller: groupesASurveiller.length,
      ),
      (_) => const SizedBox(height: 20),
      (_) => _construireTitreGroupes(
        groupesASurveiller.length,
        loc,
        titre: loc.herdGroupsToWatch,
        icone: Icons.warning_amber_rounded,
      ),
      (_) => const SizedBox(height: 10),
    ];

    if (groupesASurveiller.isEmpty) {
      elements.add((_) => _construireAucunGroupeASurveiller(loc));
    } else {
      for (final groupe in groupesASurveiller) {
        elements.add(
          (_) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _construireCarteGroupe(groupe, loc),
          ),
        );
      }
    }

    elements
      ..add((_) => const SizedBox(height: 16))
      ..add((_) => _construireCarteGrandTroupeau(grandTroupeau, loc));

    if (autresGroupesNormaux.isNotEmpty) {
      elements
        ..add((_) => const SizedBox(height: 20))
        ..add(
          (_) => _construireTitreGroupes(
            autresGroupesNormaux.length,
            loc,
            titre: loc.otherGroups,
          ),
        )
        ..add((_) => const SizedBox(height: 10));
      for (final groupe in autresGroupesNormaux) {
        elements.add(
          (_) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _construireCarteGroupe(groupe, loc),
          ),
        );
      }
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView.builder(
          padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 18, 110),
          itemCount: elements.length,
          itemBuilder: (context, index) => elements[index](context),
        ),
      ),
    );
  }

  int _nombreAnimaux(Map<String, dynamic> groupe) {
    final animaux = _identifiantsAnimaux(groupe['animaux']);
    return _asInt(groupe['nb_animaux'] ?? animaux.length);
  }

  // ---------- Résumé opérationnel ----------

  Widget _construireIndicateurs({
    required AppLocalizations loc,
    required int animauxActifs,
    required int groupesASurveiller,
  }) {
    return Row(
      children: [
        Expanded(
          child: _construireCarteStatistique(
            valeur: groupesASurveiller.toString(),
            libelle: loc.herdGroupsToWatch,
            icone: Icons.warning_amber_rounded,
            couleur: _rouge,
            fond: _rougeClair,
            onTap: onNotifications,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _construireCarteStatistique(
            valeur: animauxActifs.toString(),
            libelle: loc.herdActiveAnimals,
            icone: Icons.pets_outlined,
            couleur: _vertFonce,
            fond: _vertClair,
            onTap: onVoirDetails,
          ),
        ),
      ],
    );
  }

  Widget _construireCarteStatistique({
    required String valeur,
    required String libelle,
    required IconData icone,
    required Color couleur,
    required Color fond,
    VoidCallback? onTap,
  }) {
    return Material(
      color: fond,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(minHeight: 92),
          padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: couleur.withValues(alpha: 0.16)),
          ),
          child: Row(
            children: [
              Icon(icone, color: couleur, size: 23),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      valeur,
                      style: TextStyle(
                        color: couleur,
                        fontSize: 24,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      libelle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _texteSecondaire,
                        fontSize: 11,
                        height: 1.15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.chevron_right_rounded,
                  color: couleur.withValues(alpha: 0.8),
                  size: 18,
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Grand troupeau ----------

  Widget _construireCarteGrandTroupeau(
    Map<String, dynamic> grandTroupeau,
    AppLocalizations loc,
  ) {
    final nombreAnimaux = _nombreAnimaux(grandTroupeau);
    final identifiants = _identifiantsAnimaux(grandTroupeau['animaux']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          loc.largestGroupTitle,
          style: TextStyle(
            color: _vertFonce,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        _carte(
          fond: _surfaceCarte,
          bordure: _bordureCarte,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: _surfaceCarte,
                    child: Icon(Icons.groups_2_rounded, color: _vertFonce),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loc.herdGroupLabel,
                          style: TextStyle(
                            color: _vertFonce,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          loc.animalsInGroup(nombreAnimaux),
                          style: TextStyle(
                            color: _texteSecondaire,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _ListeIdentifiants(identifiants: identifiants),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- Autres groupes ----------

  Widget _construireTitreGroupes(
    int nombre,
    AppLocalizations loc, {
    String? titre,
    IconData icone = Icons.pets_outlined,
  }) {
    return Row(
      children: [
        Icon(icone, color: _vertFonce, size: 24),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            titre ?? loc.otherGroups,
            style: TextStyle(
              color: _vertFonce,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: _vertClair,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _bordureCarte),
          ),
          child: Text(
            '$nombre',
            style: TextStyle(
              color: _vertFonce,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _construireAucunGroupeASurveiller(AppLocalizations loc) {
    return _carte(
      fond: _vertClair,
      bordure: _bordureCarte,
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: _vert, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              loc.herdNoGroupsToWatch,
              style: TextStyle(color: _texteSecondaire, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _construireCarteGroupe(
    Map<String, dynamic> groupe,
    AppLocalizations loc,
  ) {
    final estIndividuel = groupe['type'] == 'individuel';
    final depasseSeuil = groupe['depasse_seuil'] == true;
    final zone = _asMap(groupe['zone']) ?? <String, dynamic>{};
    final nombreAnimaux = _nombreAnimaux(zone);
    final identifiants = _identifiantsAnimaux(zone['animaux']);
    final ecart = groupe['ecart_m'];

    final Color couleur = depasseSeuil ? _rouge : _orange;
    final Color fond = _surfaceCarte;
    final Color couleurBordure = _bordureCarte;
    final String titre = estIndividuel ? loc.isolatedAnimal : loc.smallHerd;
    final String distance = ecart == null
        ? loc.distanceUnavailable
        : loc.distanceFromMainHerd(_nombreLisible(ecart));

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: couleurBordure),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10172B24),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: 6,
            child: ColoredBox(color: couleur),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: depasseSeuil
                          ? Colors.white
                          : _orangeClair,
                      child: Icon(
                        estIndividuel ? Icons.pets : Icons.groups_2_outlined,
                        color: couleur,
                        size: 27,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titre,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _encre,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            loc.animalsInGroup(nombreAnimaux),
                            style: TextStyle(
                              color: _texteSecondaire,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (depasseSeuil) ...[
                  const SizedBox(height: 8),
                  _construireBadge(
                    loc.herdAtRisk,
                    couleur: _rouge,
                    fond: FermeTheme.adapte(
                      clair: const Color(0xFFF9DCDD),
                      sombre: FermePalette.sombre.error.withValues(alpha: 0.14),
                    ),
                    icone: Icons.error_outline_rounded,
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.straighten_rounded, color: couleur, size: 21),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        distance,
                        style: TextStyle(
                          color: _encre,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _ListeIdentifiants(identifiants: identifiants),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construireBadge(
    String texte, {
    required Color couleur,
    required Color fond,
    required IconData icone,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, color: couleur, size: 16),
          const SizedBox(width: 7),
          Text(
            texte,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: couleur,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ListeIdentifiants extends StatefulWidget {
  const _ListeIdentifiants({required this.identifiants});

  final List<String> identifiants;

  @override
  State<_ListeIdentifiants> createState() => _ListeIdentifiantsState();
}

class _ListeIdentifiantsState extends State<_ListeIdentifiants> {
  static const int _nombreInitial = 6;
  bool _afficherTout = false;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final identifiants = widget.identifiants;
    final visibles = _afficherTout
        ? identifiants
        : identifiants.take(_nombreInitial);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (identifiants.isEmpty)
          Text(
            loc.animalIdsUnavailable,
            style: TextStyle(
              color: _texteSecondaire,
              fontSize: 12,
              fontStyle: FontStyle.italic,
            ),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final identifiant in visibles)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: FermeTheme.adapte(
                        clair: Colors.white.withValues(alpha: 0.8),
                        sombre: FermePalette.sombre.surfaceSecondary.withValues(
                          alpha: 0.8,
                        ),
                      ),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: _bordureCarte),
                    ),
                    child: Text(
                      identifiant,
                      softWrap: true,
                      style: TextStyle(
                        color: _encre,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        if (identifiants.length > _nombreInitial)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => setState(() => _afficherTout = !_afficherTout),
              style: TextButton.styleFrom(
                foregroundColor: _vertFonce,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: const Size(44, 40),
              ),
              icon: Icon(
                _afficherTout
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: 20,
              ),
              label: Text(
                _afficherTout ? loc.showLess : loc.showAll(identifiants.length),
              ),
            ),
          ),
      ],
    );
  }
}
