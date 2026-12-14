import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/services/historique_activite_page_integrated.dart';

import 'app_theme.dart';
import 'locale_controller.dart';
import 'ws_service.dart';

/// Page de suivi des alertes pensée pour une utilisation quotidienne par
/// un éleveur : priorité aux urgences, recherche rapide et actions explicites.
///
/// Compatibilité conservée avec l'API visible dans le fichier d'origine :
/// WsService.alertes, WsService.positions, WsService.pature, WsService.connecte.
String _tr(BuildContext c, String fr, String ar) =>
    Localizations.localeOf(c).languageCode == 'ar' ? ar : fr;

enum _Level { urgent, attention }

class _AlertItem {
  const _AlertItem({
    required this.raw,
    required this.id,
    required this.type,
    required this.level,
    required this.date,
    required this.synthetic,
  });

  final Map<String, dynamic> raw;
  final String id;
  final String type;
  final _Level level;
  final DateTime? date;
  final bool synthetic;

  String get key =>
      '${raw['_id'] ?? raw['id'] ?? ''}|$type|$id|${raw['timestamp'] ?? ''}';

  factory _AlertItem.fromMap(Map<String, dynamic> raw) {
    final type = (raw['type'] ?? 'alerte').toString();
    final id = (raw['animal_id'] ?? '').toString();
    final severity = (raw['severite'] ?? raw['severity'] ?? raw['niveau'] ?? '')
        .toString()
        .toLowerCase();

    // Ne pas transformer automatiquement toutes les alertes en urgences.
    // Le serveur reste la source de vérité pour la criticité.
    final explicitUrgent =
        raw['critique'] == true ||
        {'critique', 'critical', 'haute', 'high', 'urgent'}.contains(severity);
    final level = explicitUrgent || type == 'hors_pature'
        ? _Level.urgent
        : _Level.attention;

    final dateValue = raw['timestamp'] ?? raw['last_seen'];
    DateTime? date;
    if (dateValue is DateTime) {
      date = dateValue.toLocal();
    } else if (dateValue != null) {
      date = DateTime.tryParse(dateValue.toString())?.toLocal();
    }

    return _AlertItem(
      raw: raw,
      id: id,
      type: type,
      level: level,
      date: date,
      synthetic: raw['synthetique'] == true,
    );
  }
}

class AlertesPage extends StatefulWidget {
  const AlertesPage({
    super.key,
    required this.service,
    this.onVoirCarte,
    this.onMarquerTraitee,
    this.onRefresh,
  });

  final WsService service;
  final void Function(String animalId)? onVoirCarte;
  final Future<void> Function(Map<String, dynamic> alerte)? onMarquerTraitee;
  final Future<void> Function()? onRefresh;

  @override
  State<AlertesPage> createState() => _AlertesPageState();
}

class _AlertesPageState extends State<AlertesPage> {
  FermePalette get _palette => FermePalette.of(context);
  bool get _modeSombre => Theme.of(context).brightness == Brightness.dark;
  Color get _surface =>
      _modeSombre ? _palette.surface : const Color(0xFFFFFFFF);
  Color get _softSurface =>
      _modeSombre ? _palette.surfaceSecondary : const Color(0xFFEEF4F0);
  Color get _ink =>
      _modeSombre ? _palette.textPrimary : const Color(0xFF244536);
  Color get _muted =>
      _modeSombre ? _palette.textSecondary : const Color(0xFF718096);
  Color get _line => _modeSombre ? _palette.border : const Color(0xFFE2ECE6);
  Color get _forest =>
      _modeSombre ? _palette.primaryDark : const Color(0xFF145A3A);
  Color get _green => _modeSombre ? _palette.primary : const Color(0xFF16845A);
  Color get _brightGreen =>
      _modeSombre ? _palette.primary : const Color(0xFF29B98A);
  Color get _mint =>
      _modeSombre ? _palette.surfaceSecondary : const Color(0xFFD9F3EB);
  Color get _red => _modeSombre ? _palette.error : const Color(0xFFD94B50);
  Color get _redBg => _modeSombre
      ? _palette.error.withValues(alpha: 0.14)
      : const Color(0xFFFCE9ED);
  Color get _amber => _modeSombre ? _palette.warning : const Color(0xFFA8792E);
  Color get _amberBg => _modeSombre
      ? _palette.warning.withValues(alpha: 0.14)
      : const Color(0xFFF8F0DF);

  final TextEditingController _searchController = TextEditingController();
  final Map<String, DateTime> _hiddenSynthetic = {};
  _Level? _filter;
  Timer? _clock;
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    widget.service.demarrer();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  bool _isResolved(Map<String, dynamic> a) => a['resolue'] == true;

  bool _isFresh(Map<String, dynamic> position) {
    final value = position['timestamp'] ?? position['last_seen'];
    if (value == null) return false;
    DateTime? date;
    if (value is DateTime) {
      date = value;
    } else {
      date = DateTime.tryParse(value.toString());
    }
    if (date == null) return false;
    final age = DateTime.now().difference(date.toLocal());
    // Une position future ou plus ancienne que 15 minutes n'est pas fiable
    // pour générer automatiquement une alerte de sortie de pâture.
    return !age.isNegative && age <= const Duration(minutes: 15);
  }

  bool _insidePolygon(LatLng point, List<LatLng> polygon) {
    if (polygon.length < 3) return false;
    var inside = false;
    for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final a = polygon[i];
      final b = polygon[j];
      final crosses =
          ((a.longitude > point.longitude) !=
              (b.longitude > point.longitude)) &&
          (point.latitude <
              (b.latitude - a.latitude) *
                      (point.longitude - a.longitude) /
                      (b.longitude - a.longitude) +
                  a.latitude);
      if (crosses) inside = !inside;
    }
    return inside;
  }

  List<Map<String, dynamic>> _syntheticAlerts() {
    final pasture = widget.service.pature;
    if (pasture == null || pasture.length < 3) return [];

    final polygon = <LatLng>[];
    for (final p in pasture) {
      final lat = p['latitude'] ?? p['lat'];
      final lon = p['longitude'] ?? p['lon'] ?? p['lng'];
      if (lat is num &&
          lon is num &&
          lat >= -90 &&
          lat <= 90 &&
          lon >= -180 &&
          lon <= 180) {
        polygon.add(LatLng(lat.toDouble(), lon.toDouble()));
      }
    }
    if (polygon.length < 3) return [];

    final active = widget.service.alertes
        .where(
          (a) =>
              a['resolue'] != true &&
              a['type'] == 'hors_pature' &&
              a['animal_id'] != null,
        )
        .map((a) => a['animal_id'].toString())
        .toSet();

    final result = <Map<String, dynamic>>[];
    for (final entry in widget.service.positions.entries) {
      final animalId = entry.key.toString();
      if (active.contains(animalId)) continue;

      final raw = Map<String, dynamic>.from(entry.value as Map);
      if (!_isFresh(raw)) continue;

      final lat = raw['latitude'] ?? raw['lat'];
      final lon = raw['longitude'] ?? raw['lon'] ?? raw['lng'];
      if (lat is! num ||
          lon is! num ||
          lat < -90 ||
          lat > 90 ||
          lon < -180 ||
          lon > 180) {
        continue;
      }

      final point = LatLng(lat.toDouble(), lon.toDouble());
      if (_insidePolygon(point, polygon)) continue;

      result.add({
        'animal_id': animalId,
        'type': 'hors_pature',
        'timestamp': raw['timestamp'] ?? raw['last_seen'],
        'resolue': false,
        'synthetique': true,
        'message': 'Position GPS récente détectée hors de la pâture',
      });
    }
    return result;
  }

  List<_AlertItem> _allItems() {
    final raw = <Map<String, dynamic>>[
      ...widget.service.alertes
          .where((a) => !_isResolved(a))
          .map((a) => Map<String, dynamic>.from(a)),
      ..._syntheticAlerts(),
    ];

    final now = DateTime.now();
    return raw.map(_AlertItem.fromMap).where((item) {
      final until = _hiddenSynthetic[item.key];
      return until == null || until.isBefore(now);
    }).toList()..sort((a, b) {
      final level = a.level.index.compareTo(b.level.index);
      if (level != 0) return level;
      if (a.date == null && b.date == null) return 0;
      if (a.date == null) return 1;
      if (b.date == null) return -1;
      return b.date!.compareTo(a.date!);
    });
  }

  String _animalName(_AlertItem item) {
    final raw = item.raw;
    final name =
        raw['animal_nom'] ??
        raw['nom_animal'] ??
        raw['animal_name'] ??
        raw['nom'];
    if (name != null && name.toString().trim().isNotEmpty) {
      return name.toString();
    }
    return item.id.isEmpty ? 'Animal non identifié' : item.id;
  }

  String _typeLabel(BuildContext context, _AlertItem item) {
    final loc = AppLocalizations.of(context)!;
    switch (item.type) {
      case 'sortie_zone':
        return loc.alertTypeOutOfZone;
      case 'hors_pature':
        return loc.alertTypeOutsidePasture;
      case 'immobilite':
        return loc.alertTypeInactive;
      case 'deplacement_inhabituel':
        return loc.alertTypeUnusualMovement;
      case 'collier_silencieux':
        return loc.alertTypeCollarSilent;
      case 'comportement_inhabituel':
        return loc.alertTypeUnusualBehavior;
      default:
        return item.type.replaceAll('_', ' ');
    }
  }

  String _message(BuildContext context, _AlertItem item) {
    final loc = AppLocalizations.of(context)!;
    final raw = (item.raw['message'] ?? '').toString();
    switch (item.type) {
      case 'sortie_zone':
        return loc.animalLeftHerd;
      case 'hors_pature':
        return loc.animalOutsidePasture;
      case 'immobilite':
        return loc.animalInactive;
      case 'deplacement_inhabituel':
        return loc.abnormalMovement;
      case 'collier_silencieux':
        return loc.collarSilent;
      case 'comportement_inhabituel':
        return loc.abnormalBehavior;
      default:
        return raw.isEmpty ? loc.noDetailProvided : raw;
    }
  }

  String? _advice(BuildContext context, _AlertItem item) {
    switch (item.type) {
      case 'sortie_zone':
        return _tr(
          context,
          "Vérifiez où se trouve l'animal et observez son état.",
          'تحقق من مكان الحيوان وراقب حالته.',
        );
      case 'hors_pature':
        return _tr(
          context,
          'Vérifiez la clôture et confirmez la position sur la carte.',
          'تحقق من السياج وأكد موقع الحيوان على الخريطة.',
        );
      case 'immobilite':
        return _tr(
          context,
          'Allez observer l’animal : blessure ou problème de santé possible.',
          'تفقد الحيوان فقد تكون هناك إصابة أو مشكلة صحية.',
        );
      case 'deplacement_inhabituel':
        return _tr(
          context,
          'Vérifiez la zone et recherchez une cause inhabituelle.',
          'تحقق من المنطقة وابحث عن سبب غير معتاد.',
        );
      case 'collier_silencieux':
        return _tr(
          context,
          'Contrôlez le collier, sa batterie et sa fixation.',
          'تحقق من الطوق والبطارية وطريقة تثبيته.',
        );
      case 'comportement_inhabituel':
        return _tr(
          context,
          'Observez l’animal et comparez son comportement habituel.',
          'راقب الحيوان وقارن سلوكه بسلوكه المعتاد.',
        );
      default:
        return null;
    }
  }

  Color _levelColor(_Level level) => switch (level) {
    _Level.urgent => _red,
    _Level.attention => _amber,
  };

  Color _levelBg(_Level level) => switch (level) {
    _Level.urgent => _redBg,
    _Level.attention => _amberBg,
  };

  String _levelLabel(BuildContext context, _Level level) => switch (level) {
    _Level.urgent => _tr(context, 'Urgent', 'عاجل'),
    _Level.attention => _tr(context, 'À surveiller', 'للمتابعة'),
  };

  IconData _typeIcon(String type) => switch (type) {
    'sortie_zone' => Icons.social_distance_rounded,
    'hors_pature' => Icons.fence_rounded,
    'immobilite' => Icons.hotel_rounded,
    'deplacement_inhabituel' => Icons.directions_run_rounded,
    'collier_silencieux' => Icons.sensors_off_rounded,
    'comportement_inhabituel' => Icons.pets_rounded,
    _ => Icons.notifications_active_rounded,
  };

  String _timeAgo(BuildContext context, DateTime? date) {
    if (date == null) return _tr(context, 'Date inconnue', 'تاريخ غير معروف');
    final diff = DateTime.now().difference(date);
    if (diff.isNegative) return _tr(context, 'À l’instant', 'الآن');
    if (diff.inMinutes < 1) return _tr(context, 'À l’instant', 'الآن');
    if (diff.inMinutes < 60) {
      return _tr(
        context,
        'Il y a ${diff.inMinutes} min',
        'منذ ${diff.inMinutes} دقيقة',
      );
    }
    if (diff.inHours < 24) {
      return _tr(
        context,
        'Il y a ${diff.inHours} h',
        'منذ ${diff.inHours} ساعة',
      );
    }
    return _tr(context, 'Il y a ${diff.inDays} j', 'منذ ${diff.inDays} يوم');
  }

  Future<void> _markHandled(_AlertItem item) async {
    if (item.synthetic) {
      setState(() {
        _hiddenSynthetic[item.key] = DateTime.now().add(
          const Duration(hours: 1),
        );
      });
      return;
    }
    final callback = widget.onMarquerTraitee;
    if (callback == null) return;
    await callback(item.raw);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.service,
      builder: (context, _) {
        final items = _allItems();
        final grouped = <String, List<_AlertItem>>{};
        for (final item in items) {
          grouped.putIfAbsent(item.id, () => []).add(item);
        }

        final groups = grouped.entries.toList()
          ..sort((a, b) {
            final aa = a.value.first;
            final bb = b.value.first;
            final priority = aa.level.index.compareTo(bb.level.index);
            if (priority != 0) return priority;
            return (bb.date ?? DateTime(2000)).compareTo(
              aa.date ?? DateTime(2000),
            );
          });

        final counts = <_Level, int>{
          for (final level in _Level.values)
            level: groups
                .where((g) => g.value.any((a) => a.level == level))
                .length,
        };

        final query = _searchController.text.trim().toLowerCase();
        final visible = groups.where((group) {
          final first = group.value.first;
          final matchesLevel =
              _filter == null || group.value.any((a) => a.level == _filter);
          final matchesSearch =
              query.isEmpty ||
              group.key.toLowerCase().contains(query) ||
              _animalName(first).toLowerCase().contains(query) ||
              group.value.any(
                (a) => _typeLabel(context, a).toLowerCase().contains(query),
              );
          return matchesLevel && matchesSearch;
        }).toList();

        final urgent = counts[_Level.urgent] ?? 0;
        final attention = counts[_Level.attention] ?? 0;

        final content = CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _header(context)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _summary(
                  context,
                  urgent: urgent,
                  attention: attention,
                  connected: widget.service.connecte,
                ),
              ),
            ),
            if (!widget.service.connecte)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: _connectionBanner(context),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: _searchAndFilters(context, counts, groups.length),
              ),
            ),
            if (visible.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _emptyState(context, items.isEmpty),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _animalCard(context, visible[index].value),
                    ),
                    childCount: visible.length,
                  ),
                ),
              ),
          ],
        );

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: widget.onRefresh == null
                    ? content
                    : RefreshIndicator(
                        color: _green,
                        backgroundColor: _surface,
                        onRefresh: widget.onRefresh!,
                        child: content,
                      ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_forest, _green],
        ),
        border: Border(bottom: BorderSide(color: _brightGreen, width: 2)),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 20),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .14),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: .22)),
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/logo.png',
                width: 48,
                height: 48,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _tr(context, 'GESTION D’ÉLEVAGE', 'إدارة تربية الماشية'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .82),
                    fontSize: 10,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _tr(context, 'Surveillance du troupeau', 'مراقبة القطيع'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _tr(
                    context,
                    'Centre de suivi et d’intervention',
                    'مركز المتابعة والتدخل',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .86),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _headerButton(
            Icons.language_rounded,
            _tr(context, 'Changer la langue', 'تغيير اللغة'),
            () {
              final langue = Localizations.localeOf(context).languageCode;
              appLocaleController.changer(langue == 'ar' ? 'fr' : 'ar');
            },
          ),
        ],
      ),
    );
  }

  Widget _headerButton(IconData icon, String tooltip, VoidCallback? onTap) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: _brightGreen,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, color: _forest, size: 21),
          ),
        ),
      ),
    );
  }

  Widget _summary(
    BuildContext context, {
    required int urgent,
    required int attention,
    required bool connected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _tr(context, 'ÉTAT DU TROUPEAU', 'حالة القطيع'),
                style: TextStyle(
                  color: _forest,
                  fontSize: 11,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: connected ? _mint : _amberBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.circle,
                    size: 7,
                    color: connected ? _green : _amber,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    connected
                        ? _tr(context, 'Actif', 'نشط')
                        : _tr(context, 'Interrompu', 'متوقف'),
                    style: TextStyle(
                      color: connected ? _forest : _amber,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: _metricTile(
                context,
                value: urgent,
                label: _tr(context, 'Urgentes', 'عاجلة'),
                color: _red,
                icon: Icons.priority_high_rounded,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _metricTile(
                context,
                value: attention,
                label: _tr(context, 'À surveiller', 'للمتابعة'),
                color: _amber,
                icon: Icons.visibility_outlined,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _metricTile(
    BuildContext context, {
    required int value,
    required String label,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 96),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: _surface,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C145A3A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: color),
              const Spacer(),
              Text(
                '$value',
                style: TextStyle(
                  color: color,
                  fontSize: 25,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _muted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _connectionBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _amberBg,
        border: Border.all(color: _amber.withValues(alpha: .18)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.sync_problem_rounded, color: _amber, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _tr(
                context,
                'Le flux temps réel est interrompu : les positions et alertes peuvent ne pas être à jour.',
                'تدفق البيانات المباشر متوقف: قد لا تكون المواقع والتنبيهات محدثة.',
              ),
              style: TextStyle(
                color: _amber,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchAndFilters(
    BuildContext context,
    Map<_Level, int> counts,
    int total,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _tr(context, 'Animaux à vérifier', 'حيوانات تحتاج إلى التحقق'),
                style: TextStyle(
                  color: _forest,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            IconButton(
              tooltip: _tr(context, 'Rechercher', 'بحث'),
              onPressed: () => setState(() => _showSearch = !_showSearch),
              icon: Icon(
                _showSearch ? Icons.close_rounded : Icons.search_rounded,
              ),
              style: IconButton.styleFrom(
                foregroundColor: _green,
                backgroundColor: _mint,
                minimumSize: const Size(42, 42),
                shape: const CircleBorder(),
              ),
            ),
          ],
        ),
        if (_showSearch) ...[
          const SizedBox(height: 4),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            cursorColor: _green,
            decoration: InputDecoration(
              hintText: _tr(
                context,
                'Nom ou numéro de l’animal',
                'اسم الحيوان أو رقمه',
              ),
              prefixIcon: Icon(Icons.search_rounded, color: _green),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear_rounded),
                    ),
              filled: true,
              fillColor: _surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: _line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: _line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: _green, width: 1.5),
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 7,
          children: [
            _filterChip(context, _tr(context, 'Tous', 'الكل'), total, null),
            _filterChip(
              context,
              _tr(context, 'Urgents', 'عاجل'),
              counts[_Level.urgent] ?? 0,
              _Level.urgent,
            ),
            _filterChip(
              context,
              _tr(context, 'À surveiller', 'للمتابعة'),
              counts[_Level.attention] ?? 0,
              _Level.attention,
            ),
          ],
        ),
      ],
    );
  }

  Widget _filterChip(
    BuildContext context,
    String label,
    int count,
    _Level? level,
  ) {
    final selected = _filter == level;
    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => setState(() => _filter = selected ? null : level),
      backgroundColor: _surface,
      selectedColor: _forest,
      side: BorderSide(color: selected ? _forest : _line),
      label: Text('$label · $count'),
      labelStyle: TextStyle(
        color: selected ? Colors.white : _ink,
        fontWeight: FontWeight.w800,
        fontSize: 13,
      ),
      shape: const StadiumBorder(),
    );
  }

  Widget _animalCard(BuildContext context, List<_AlertItem> alerts) {
    final first = alerts.first;
    final color = _levelColor(first.level);
    final name = _animalName(first);
    final advice = _advice(context, first);

    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D145A3A),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 15, 15, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: _mint,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              _typeIcon(first.type),
                              color: _green,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _ink,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _typeLabel(context, first),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _muted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _levelBadge(context, first.level),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(height: 1, color: _line),
                      const SizedBox(height: 11),
                      Text(
                        _message(context, first),
                        style: TextStyle(
                          color: _ink,
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                      if (advice != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: _softSurface,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.assignment_outlined,
                                color: _green,
                                size: 17,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  advice,
                                  style: TextStyle(
                                    color: _muted,
                                    fontSize: 12,
                                    height: 1.4,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_outlined,
                            size: 15,
                            color: _muted,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              _timeAgo(context, first.date),
                              style: TextStyle(
                                color: _muted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (alerts.length > 1)
                            Text(
                              '+${alerts.length - 1} ${_tr(context, 'alerte(s)', 'تنبيهات')}',
                              style: TextStyle(
                                color: _muted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                      if (alerts.length > 1) ...[
                        const SizedBox(height: 10),
                        Container(height: 1, color: _line),
                        const SizedBox(height: 9),
                        for (final extra in alerts.skip(1))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 7),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  _typeIcon(extra.type),
                                  color: _levelColor(extra.level),
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${_typeLabel(context, extra)} — ${_message(context, extra)}',
                                    style: TextStyle(
                                      color: _ink,
                                      fontSize: 12,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 7,
                        children: [
                          if (first.id.isNotEmpty && widget.onVoirCarte != null)
                            FilledButton.icon(
                              onPressed: () => widget.onVoirCarte!(first.id),
                              icon: const Icon(
                                Icons.location_on_outlined,
                                size: 17,
                              ),
                              label: Text(
                                _tr(context, 'Localiser', 'تحديد الموقع'),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: _green,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 10,
                                ),
                                minimumSize: const Size(0, 39),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          if (widget.onMarquerTraitee != null ||
                              first.synthetic)
                            OutlinedButton.icon(
                              onPressed: () => _confirmHandle(context, first),
                              icon: const Icon(Icons.check_rounded, size: 17),
                              label: Text(
                                _tr(
                                  context,
                                  'Vérification effectuée',
                                  'تم التحقق',
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _green,
                                side: BorderSide(color: _green),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                minimumSize: const Size(0, 39),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          if (first.id.isNotEmpty &&
                              {
                                'immobilite',
                                'deplacement_inhabituel',
                                'comportement_inhabituel',
                              }.contains(first.type))
                            OutlinedButton.icon(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => HistoriqueActivitePage(
                                    animalId: first.id,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.history_rounded, size: 17),
                              label: Text(_tr(context, 'Historique', 'السجل')),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _forest,
                                side: BorderSide(color: _line),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                minimumSize: const Size(0, 39),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                        ],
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

  Future<void> _confirmHandle(BuildContext context, _AlertItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_tr(context, 'Confirmer la vérification', 'تأكيد التحقق')),
        content: Text(
          _tr(
            context,
            'Confirmez-vous avoir vérifié cet animal ? Cette action ne remplace pas une intervention si le problème persiste.',
            'هل تؤكد أنك تحققت من هذا الحيوان؟ هذا الإجراء لا يعوض التدخل إذا استمرت المشكلة.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_tr(context, 'Annuler', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_tr(context, 'Confirmer', 'تأكيد')),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    try {
      await _markHandled(item);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _tr(
              context,
              'Impossible de traiter cette alerte.',
              'تعذر التعامل مع هذا التنبيه.',
            ),
          ),
        ),
      );
    }
  }

  Widget _levelBadge(BuildContext context, _Level level) {
    final color = _levelColor(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: _levelBg(level),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: .18)),
      ),
      child: Text(
        _levelLabel(context, level).toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          letterSpacing: .35,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, bool noAlertsAtAll) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: _surface,
            border: Border.all(color: _line),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                noAlertsAtAll
                    ? Icons.verified_user_outlined
                    : Icons.search_off_rounded,
                color: _green,
                size: 34,
              ),
              const SizedBox(height: 12),
              Text(
                noAlertsAtAll
                    ? _tr(
                        context,
                        'Aucune alerte active',
                        'لا توجد تنبيهات نشطة',
                      )
                    : _tr(context, 'Aucun résultat', 'لا توجد نتائج'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                noAlertsAtAll
                    ? _tr(
                        context,
                        'Le suivi ne signale aucun événement nécessitant une intervention pour le moment.',
                        'لا يشير نظام المتابعة حالياً إلى أي حدث يتطلب التدخل.',
                      )
                    : _tr(
                        context,
                        'Modifiez les filtres ou vérifiez l’identifiant de l’animal.',
                        'غيّر عوامل التصفية أو تحقق من معرّف الحيوان.',
                      ),
                textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 12.5, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
