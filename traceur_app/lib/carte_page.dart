import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'locale_controller.dart';
import 'native/offline_tile_provider.dart';
import 'ws_service.dart';

// ---------------------------------------------------------------------------
// Jetons de design — mêmes teintes que la page de connexion
// ---------------------------------------------------------------------------
const Color _fond = Color(0xFFF4F2EB); // papier chaud
const Color _surface = Color(0xFFFFFEFB);
const Color _encre = Color(0xFF14211B);
const Color _secondaire = Color(0xFF566259);
const Color _vert = Color(0xFF1E6A4B);
const Color _vertSombre = Color(0xFF0E2A20);
const Color _bordure = Color(0xFFDCDACF);
const Color _alerte = Color(0xFFC62F2F);

BoxDecoration _decoCarte({double rayon = 16, double alpha = 0.96}) {
  return BoxDecoration(
    color: _surface.withValues(alpha: alpha),
    borderRadius: BorderRadius.circular(rayon),
    border: Border.all(color: _bordure),
    boxShadow: [
      BoxShadow(
        color: _vertSombre.withValues(alpha: 0.14),
        blurRadius: 16,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

String _formatDistance(double meters) {
  if (meters >= 1000) {
    final km = (meters / 1000).toStringAsFixed(1);
    return '${km.endsWith('.0') ? km.substring(0, km.length - 2) : km} km';
  }
  return '${meters.round()} m';
}

/// Écran de suivi des troupeaux (lecture seule, mise à jour en direct).
class CartePage extends StatefulWidget {
  const CartePage({
    super.key,
    required this.service,
    this.apiUrl = 'https://traceur-backend.onrender.com/pastures',
  });

  final WsService service;
  final String apiUrl;

  @override
  State<CartePage> createState() => _CartePageState();
}

class _CartePageState extends State<CartePage> {
  /// Types d'alerte traités à part sur la carte.
  static const _typeDistanceTroupeau = 'sortie_zone';
  static const _typeCollier = 'collier_silencieux';

  /// Palette des groupes, contrastée sur le fond de carte.
  static const _herdPalette = <Color>[
    Color(0xFF2876D2), // bleu (grand troupeau)
    Color(0xFFE08A1E), // orange
    Color(0xFF9655D8), // violet
    Color(0xFF00A8C8), // cyan
    Color(0xFFE34B8C), // rose
    Color(0xFFE6C229), // jaune
  ];
  static const _bleu = Color(0xFF2876D2);

  /// Zoom à partir duquel les noms des animaux sont affichés.
  static const _zoomNoms = 16.5;

  /// Marges de cadrage : barre du haut et panneau du bas.
  static const _margeHaut = 176.0;
  static const _margeBas = 240.0;

  double _echellePourZoom(double zoom) =>
      (0.78 + (zoom - 14) * 0.07).clamp(0.65, 1.1).toDouble();

  final _mapController = MapController();
  final _searchController = TextEditingController();

  /// Zoom arrondi au quart : seule la couche des marqueurs en dépend.
  final _zoomVue = ValueNotifier<double>(14);

  /// Alertes hors_pature déjà vues (évite de les afficher deux fois).
  final Set<String> _seenPastureAlerts = {};
  bool _alertsInitialized = false;

  bool _hasAutoCentered = false;
  bool _zoneCentree = false;
  LatLng? _searchedPoint;
  String? _selectedAnimalId;

  /// Panneau « Groupes détectés » déplié ou replié.
  bool _panneauOuvert = false;
  Map<String, dynamic>? _dernierResumeTroupeauTrace;

  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String fr, String ar) => _ar ? ar : fr;

  Color get _couleurZone => _vert;

  @override
  void initState() {
    super.initState();
    widget.service.addListener(_onServiceChanged);
    _onServiceChanged();
  }

  @override
  void dispose() {
    widget.service.removeListener(_onServiceChanged);
    _searchController.dispose();
    _zoomVue.dispose();
    _mapController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // Alertes
  // ---------------------------------------------------------------------
  void _onServiceChanged() {
    if (!widget.service.connecte) _alertsInitialized = false;

    final fresh = <Map<String, dynamic>>[];
    for (final alert in widget.service.alertes) {
      if (alert['type'] != 'hors_pature' || alert['resolue'] == true) continue;
      final key = '${alert['animal_id']}|${alert['timestamp']}';
      if (_seenPastureAlerts.add(key) && _alertsInitialized) fresh.add(alert);
    }
    if (widget.service.connecte) _alertsInitialized = true;
    if (fresh.isEmpty || !mounted) return;

    final loc = AppLocalizations.of(context)!;
    final labelVoir = _t('Voir', 'عرض');

    if (fresh.length == 1) {
      final id = fresh.first['animal_id']?.toString();
      _showMessage(
        '$id · ${loc.animalOutsidePasture}',
        isError: true,
        duration: const Duration(seconds: 10),
        actionLabel: id == null ? null : labelVoir,
        onAction: id == null ? null : () => _voirAnimal(id),
      );
    } else {
      final ids = fresh
          .map((a) => a['animal_id']?.toString())
          .whereType<String>()
          .toList();
      _showMessage(
        loc.animalsOutsideZone(fresh.length, ids.join(', ')),
        isError: true,
        duration: const Duration(seconds: 10),
        actionLabel: labelVoir,
        onAction: () => _focusAlerts(ids.toSet()),
      );
    }
  }

  /// Animaux avec une alerte active, SAUF la distance au grand troupeau
  /// (déjà visible par le cercle et le trait de mesure).
  Set<String> _animalsWithActiveAlerts() {
    return widget.service.alertes
        .where(
          (alert) =>
              alert['resolue'] != true &&
              alert['type'] != _typeDistanceTroupeau,
        )
        .map((alert) => alert['animal_id']?.toString())
        .whereType<String>()
        .toSet();
  }

  /// Animaux dont le collier n'envoie plus de signal.
  Set<String> _animalsWithSilentCollar() {
    return widget.service.alertes
        .where(
          (alert) => alert['resolue'] != true && alert['type'] == _typeCollier,
        )
        .map((alert) => alert['animal_id']?.toString())
        .whereType<String>()
        .toSet();
  }

  Map<String, List<String>> _activeAnomaliesByAnimal(AppLocalizations loc) {
    final result = <String, List<String>>{};
    for (final alert in widget.service.alertes) {
      if (alert['resolue'] == true || alert['type'] == _typeDistanceTroupeau) {
        continue;
      }
      final animalId = alert['animal_id']?.toString();
      if (animalId == null || animalId.isEmpty) continue;

      final type = (alert['type'] ?? 'alerte').toString();
      final label = switch (type) {
        'hors_pature' => loc.alertTypeOutsidePasture,
        'collier_silencieux' => loc.alertTypeCollarSilent,
        'immobilite' => loc.alertTypeInactive,
        'deplacement_inhabituel' => loc.alertTypeUnusualMovement,
        'comportement_inhabituel' => loc.alertTypeUnusualBehavior,
        _ => type.replaceAll('_', ' '),
      };
      final anomalies = result.putIfAbsent(animalId, () => []);
      if (!anomalies.contains(label)) anomalies.add(label);
    }
    return result;
  }

  // ---------------------------------------------------------------------
  // Données
  // ---------------------------------------------------------------------
  LatLng? _readPosition(dynamic value) {
    if (value is! Map) return null;
    final latitude = value['lat'];
    final longitude = value['lon'];
    if (latitude is! num || longitude is! num) return null;

    final lat = latitude.toDouble();
    final lon = longitude.toDouble();
    if (lat < -90 || lat > 90 || lon < -180 || lon > 180) return null;
    return LatLng(lat, lon);
  }

  Map<String, LatLng> _currentPositions() {
    final result = <String, LatLng>{};
    for (final entry in widget.service.positions.entries) {
      final point = _readPosition(entry.value);
      if (point != null) result[entry.key.toString()] = point;
    }
    return result;
  }

  List<LatLng> _savedPasturePoints() {
    dynamic raw = widget.service.pature;
    if (raw is Map) raw = raw['coordinates'];
    if (raw is! List) return const [];
    final points = <LatLng>[];
    for (final c in raw) {
      if (c is! Map) continue;
      final lat = c['latitude'] ?? c['lat'];
      final lon = c['longitude'] ?? c['lon'] ?? c['lng'];
      if (lat is num && lon is num) {
        points.add(LatLng(lat.toDouble(), lon.toDouble()));
      }
    }
    return points;
  }

  /// Troupeaux fournis par le backend (null si pas d'analyse disponible).
  Map<String, dynamic>? _troupeaux() {
    final t = widget.service.troupeau;
    if (t == null || t['statut'] != 'ok') return null;
    return t;
  }

  List<String> _readAnimalIds(dynamic value) {
    if (value is! List) return const [];
    return value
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

  double? _readNumber(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.replaceAll(',', '.'));
    return null;
  }

  LatLng? _readGroupCenter(
    Map zone,
    Map<String, LatLng> positions,
    List<String> animalIds, {
    bool prefererPositions = false,
  }) {
    final animalPoints = animalIds
        .map((id) => positions[id])
        .whereType<LatLng>()
        .toList();
    LatLng? centreAnimaux() {
      if (animalPoints.isEmpty) return null;
      final averageLatitude =
          animalPoints.map((point) => point.latitude).reduce((a, b) => a + b) /
          animalPoints.length;
      final averageLongitude =
          animalPoints.map((point) => point.longitude).reduce((a, b) => a + b) /
          animalPoints.length;
      return LatLng(averageLatitude, averageLongitude);
    }

    if (prefererPositions) {
      final centre = centreAnimaux();
      if (centre != null) return centre;
    }

    final nestedCenter = zone['centre'] ?? zone['center'];
    if (nestedCenter is Map) {
      final nested = _readPosition({
        'lat':
            nestedCenter['lat'] ??
            nestedCenter['latitude'] ??
            nestedCenter['centre_lat'] ??
            nestedCenter['center_lat'],
        'lon':
            nestedCenter['lon'] ??
            nestedCenter['lng'] ??
            nestedCenter['longitude'] ??
            nestedCenter['centre_lon'] ??
            nestedCenter['center_lon'],
      });
      if (nested != null) return nested;
    }

    final direct = _readPosition({
      'lat':
          zone['centre_lat'] ??
          zone['center_lat'] ??
          zone['latitude'] ??
          zone['lat'],
      'lon':
          zone['centre_lon'] ??
          zone['center_lon'] ??
          zone['longitude'] ??
          zone['lon'] ??
          zone['lng'],
    });
    if (direct != null) return direct;

    return centreAnimaux();
  }

  /// Prépare les groupes, leur centre, leur rayon et leur distance au grand
  /// troupeau. Si le backend n'envoie pas de centre, il est déduit des GPS.
  List<_HerdGroup> _herdGroups() {
    final data = _troupeaux();
    if (data != null) {
      final groupes = _construireGroupes(data);
      if (groupes.isNotEmpty) {
        _dernierResumeTroupeauTrace = data;
        return groupes;
      }
    }

    final dernierResume = _dernierResumeTroupeauTrace;
    if (dernierResume == null) return const [];
    return _construireGroupes(dernierResume, recalculerDepuisPositions: true);
  }

  List<_HerdGroup> _construireGroupes(
    Map<String, dynamic> data, {
    bool recalculerDepuisPositions = false,
  }) {
    final positions = _currentPositions();
    final groups = <_HerdGroup>[];

    _HerdGroup? createGroup({
      required Map raw,
      required String label,
      required Color color,
      required bool isMain,
      required bool isAlert,
    }) {
      final zone = raw['zone'] is Map ? raw['zone'] as Map : raw;
      final animals = _readAnimalIds(zone['animaux'] ?? raw['animaux']);
      final center =
          _readGroupCenter(
            zone,
            positions,
            animals,
            prefererPositions: recalculerDepuisPositions,
          ) ??
          _readGroupCenter(
            raw,
            positions,
            animals,
            prefererPositions: recalculerDepuisPositions,
          );
      if (center == null) return null;

      final rawRadius = _readNumber(
        zone['rayon_m'] ??
            zone['radius_m'] ??
            raw['rayon_m'] ??
            raw['radius_m'],
      );
      final distances = animals
          .map((id) => positions[id])
          .whereType<LatLng>()
          .map((point) => const Distance().as(LengthUnit.Meter, center, point))
          .toList();
      var radius = rawRadius;
      if (recalculerDepuisPositions && distances.isNotEmpty) {
        radius = distances.reduce((a, b) => a > b ? a : b) + 10.0;
      } else {
        radius ??= distances.isEmpty
            ? 25.0
            : distances.reduce((a, b) => a > b ? a : b) + 10.0;
      }

      return _HerdGroup(
        label: label,
        color: isAlert ? _alerte : color,
        center: center,
        radiusMeters: radius.clamp(15, 100000).toDouble(),
        animalIds: animals,
        isMain: isMain,
        isAlert: isAlert,
      );
    }

    final loc = AppLocalizations.of(context)!;
    final mainRaw = data['grand_troupeau'];
    if (mainRaw is Map) {
      final main = createGroup(
        raw: mainRaw,
        label: loc.herdGroupLabel,
        color: _herdPalette.first,
        isMain: true,
        isAlert: false,
      );
      if (main != null) groups.add(main);
    }

    final others = data['autres_groupes'];
    if (others is List) {
      var smallGroupNumber = 0;
      for (final value in others) {
        if (value is! Map) continue;
        final zone = value['zone'] is Map ? value['zone'] as Map : value;
        final animals = _readAnimalIds(zone['animaux'] ?? value['animaux']);
        final isIndividual = animals.length == 1;
        if (!isIndividual) smallGroupNumber++;
        final label = isIndividual
            ? loc.isolatedCow(animals.first)
            : loc.smallHerdLabel(smallGroupNumber);
        final existingSmallGroups = groups
            .where((group) => !group.isMain)
            .length;
        final color =
            _herdPalette[(existingSmallGroups + 1) % _herdPalette.length];
        final group = createGroup(
          raw: value,
          label: label,
          color: color,
          isMain: false,
          isAlert: value['depasse_seuil'] == true,
        );
        if (group != null) groups.add(group);
      }
    }

    final main = _mainGroup(groups);
    if (main == null) return groups;
    return groups
        .map(
          (group) => group.isMain
              ? group
              : group.withDistance(
                  const Distance().as(
                    LengthUnit.Meter,
                    main.center,
                    group.center,
                  ),
                ),
        )
        .toList();
  }

  /// Couleur de chaque animal selon le groupe détecté.
  Map<String, Color> _animalColors(List<_HerdGroup> groups) {
    final colors = <String, Color>{};
    for (final group in groups) {
      for (final id in group.animalIds) {
        colors[id] = group.color;
      }
    }
    return colors;
  }

  _HerdGroup? _mainGroup(List<_HerdGroup> groups) {
    for (final group in groups) {
      if (group.isMain) return group;
    }
    return null;
  }

  _HerdGroup? _groupOf(List<_HerdGroup> groups, String animalId) {
    for (final group in groups) {
      if (group.animalIds.contains(animalId)) return group;
    }
    return null;
  }

  /// Cercles colorés autour des troupeaux et petits groupes.
  List<CircleMarker> _groupCircles(List<_HerdGroup> groups) {
    return groups
        .map(
          (group) => CircleMarker(
            point: group.center,
            radius: group.radiusMeters,
            useRadiusInMeter: true,
            color: group.color.withValues(alpha: 0.10),
            borderColor: group.color,
            borderStrokeWidth: group.isAlert ? 3 : 2.5,
          ),
        )
        .toList();
  }

  List<CircleMarker> _pastureVertices(List<LatLng> points) {
    return points
        .map(
          (p) => CircleMarker(
            point: p,
            radius: 5,
            color: Colors.white,
            borderColor: _couleurZone,
            borderStrokeWidth: 2.5,
          ),
        )
        .toList();
  }

  /// Traits de mesure reliant chaque groupe secondaire au grand troupeau.
  List<Polyline> _distanceLines(List<_HerdGroup> groups) {
    final main = _mainGroup(groups);
    if (main == null) return const [];
    return groups
        .where((group) => !group.isMain && group.distanceFromMain != null)
        .map(
          (group) => Polyline(
            points: [main.center, group.center],
            color: group.color.withValues(alpha: 0.9),
            strokeWidth: 2.5,
            borderColor: Colors.white,
            borderStrokeWidth: 1.5,
          ),
        )
        .toList();
  }

  Widget _pastilleCarte(String texte, Color bordure, {IconData? icone}) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: bordure, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icone != null) ...[
            Icon(icone, size: 13, color: _secondaire),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              texte,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _encre,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Étiquettes de distance (milieu de chaque trait) et rayon du grand
  /// troupeau, posé sur le bord du cercle donc cohérent à tout zoom.
  List<Marker> _distanceLabels(List<_HerdGroup> groups) {
    final main = _mainGroup(groups);
    if (main == null) return const [];

    final bordEst = const Distance().offset(main.center, main.radiusMeters, 90);

    final markers = <Marker>[
      Marker(
        point: bordEst,
        width: 84,
        height: 28,
        child: IgnorePointer(
          child: _pastilleCarte(
            _formatDistance(main.radiusMeters),
            main.color,
            icone: Icons.straighten_rounded,
          ),
        ),
      ),
    ];

    for (final group in groups) {
      if (group.isMain || group.distanceFromMain == null) continue;
      final midpoint = LatLng(
        (main.center.latitude + group.center.latitude) / 2,
        (main.center.longitude + group.center.longitude) / 2,
      );

      markers.add(
        Marker(
          point: midpoint,
          width: 76,
          height: 28,
          child: IgnorePointer(
            child: _pastilleCarte(
              _formatDistance(group.distanceFromMain!),
              group.color,
            ),
          ),
        ),
      );
    }
    return markers;
  }

  // ---------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------
  void _showMessage(
    String message, {
    bool isError = false,
    Duration duration = const Duration(seconds: 4),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          action: actionLabel == null || onAction == null
              ? null
              : SnackBarAction(
                  label: actionLabel,
                  textColor: Colors.white,
                  onPressed: onAction,
                ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? const Color(0xFF9B2C2C) : _vertSombre,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        ),
      );
  }

  void _focusMap(LatLng point, {double zoom = 17}) {
    _mapController.move(point, zoom);
  }

  void _fitAnimals(Iterable<LatLng> points) {
    final coordinates = points.toList();
    if (coordinates.isEmpty) {
      _showMessage(AppLocalizations.of(context)!.noPositionsAvailable);
      return;
    }
    if (coordinates.length == 1) {
      _focusMap(coordinates.single, zoom: 16);
      return;
    }
    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: coordinates,
        padding: const EdgeInsets.fromLTRB(48, _margeHaut, 48, _margeBas),
        maxZoom: 16,
      ),
    );
  }

  void _fitPasture(List<LatLng> points) {
    if (points.length < 3) {
      _showMessage(AppLocalizations.of(context)!.noPastureRecorded);
      return;
    }
    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: points,
        padding: const EdgeInsets.fromLTRB(48, _margeHaut, 48, _margeBas),
        maxZoom: 18,
      ),
    );
  }

  /// Centre la carte sur un groupe de la liste.
  void _focusGroup(_HerdGroup group, Map<String, LatLng> positions) {
    final points = group.animalIds
        .map((id) => positions[id])
        .whereType<LatLng>()
        .toList();
    if (points.isEmpty) {
      _focusMap(group.center, zoom: 16);
      return;
    }
    _fitAnimals(points);
  }

  /// Sélectionne un animal et centre la carte dessus.
  void _voirAnimal(String id) {
    final point = _currentPositions()[id];
    if (point == null) return;
    setState(() {
      _selectedAnimalId = id;
      _searchedPoint = null;
    });
    _focusMap(point);
  }

  /// Cadre tous les animaux concernés par une alerte.
  void _focusAlerts(Set<String> ids) {
    final positions = _currentPositions();
    _fitAnimals(ids.map((id) => positions[id]).whereType<LatLng>());
  }

  void _zoom(double amount) {
    final camera = _mapController.camera;
    _mapController.move(
      camera.center,
      (camera.zoom + amount).clamp(3.0, 19.0).toDouble(),
    );
  }

  Future<void> _copierCoordonnees(LatLng point) async {
    await Clipboard.setData(
      ClipboardData(
        text:
            '${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}',
      ),
    );
    _showMessage(_t('Coordonnées copiées', 'تم نسخ الإحداثيات'));
  }

  bool _estCoordonnee(String texte) =>
      RegExp(r'^-?\d+(\.\d+)?\s*[,;\s]\s*-?\d+(\.\d+)?$')
          .hasMatch(texte.trim());

  /// Une seule barre de recherche : coordonnées ou identifiant d'animal.
  void _rechercher(String input) {
    final texte = input.trim();
    if (texte.isEmpty) return;
    if (_estCoordonnee(texte)) {
      _searchCoordinates(texte);
    } else {
      _searchAnimal(texte);
    }
  }

  /// Animaux dont l'identifiant contient la saisie (aide à la recherche).
  List<String> _suggestions(String saisie, Map<String, LatLng> positions) {
    final q = saisie.trim().toLowerCase();
    if (q.isEmpty || _estCoordonnee(q)) return const [];
    if (_selectedAnimalId?.toLowerCase() == q) return const [];
    return positions.keys
        .where((id) => id.toLowerCase().contains(q))
        .take(4)
        .toList();
  }

  void _choisirSuggestion(String id) {
    FocusScope.of(context).unfocus();
    _searchController.text = id;
    _voirAnimal(id);
  }

  void _searchAnimal(String input) {
    final query = input.trim().toLowerCase();
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();

    final positions = _currentPositions();
    String? match;
    for (final id in positions.keys) {
      if (id.toLowerCase().contains(query)) {
        match = id;
        break;
      }
    }
    if (match == null) {
      _showMessage(
        AppLocalizations.of(context)!.noAnimalMatches(input.trim()),
        isError: true,
      );
      return;
    }
    _voirAnimal(match);
  }

  void _searchCoordinates(String input) {
    final parts = input.trim().split(RegExp(r'[,;\s]+'));
    if (parts.length != 2) {
      _showMessage(
        AppLocalizations.of(context)!.enterCoordinatesFormat,
        isError: true,
      );
      return;
    }

    final latitude = double.tryParse(parts[0]);
    final longitude = double.tryParse(parts[1]);
    if (latitude == null ||
        longitude == null ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      _showMessage(
        AppLocalizations.of(context)!.invalidCoordinatesExample,
        isError: true,
      );
      return;
    }

    FocusScope.of(context).unfocus();
    final point = LatLng(latitude, longitude);
    setState(() {
      _searchedPoint = point;
      _selectedAnimalId = null;
    });
    _focusMap(point);
  }

  // ---------------------------------------------------------------------
  // Interface
  // ---------------------------------------------------------------------

  /// Couche de tuiles OpenStreetMap éclaircie.
  Widget _tileLayer() {
    return TileLayer(
      key: const ValueKey('tuiles-plan'),
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'com.example.traceur_app',
      tileProvider: NativeOfflineTileProvider(),
      tileBuilder: (context, tileWidget, tile) => ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.528, 0.429, 0.043, 0, 22, //
          0.128, 0.829, 0.043, 0, 22, //
          0.128, 0.429, 0.443, 0, 22, //
          0, 0, 0, 1, 0,
        ]),
        child: tileWidget,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.service,
      builder: (context, _) {
        final loc = AppLocalizations.of(context)!;
        final positions = _currentPositions();
        final alerts = _animalsWithActiveAlerts();
        final colliers = _animalsWithSilentCollar();
        final groups = _herdGroups();
        final couleurs = _animalColors(groups);
        final savedPasture = _savedPasturePoints();
        final aZone = savedPasture.length >= 3;

        // La caméra tient compte des animaux, des groupes et de la zone.
        final mapPoints = <LatLng>[
          ...positions.values,
          ...groups.map((group) => group.center),
          if (aZone) ...savedPasture,
        ];

        if (!aZone) _zoneCentree = false;
        if (mapPoints.isNotEmpty &&
            (!_hasAutoCentered || (aZone && !_zoneCentree))) {
          _hasAutoCentered = true;
          if (aZone) _zoneCentree = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _fitAnimals(mapPoints);
          });
        }

        final basSysteme = MediaQuery.paddingOf(context).bottom;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          resizeToAvoidBottomInset: false,
          body: LayoutBuilder(
            builder: (context, contraintes) {
              return Stack(
                children: [
                  Positioned.fill(
                    child: _buildCarte(
                      positions: positions,
                      alerts: alerts,
                      colliers: colliers,
                      groups: groups,
                      couleurs: couleurs,
                      savedPasture: savedPasture,
                      aZone: aZone,
                    ),
                  ),
                  PositionedDirectional(
                    top: 0,
                    start: 0,
                    end: 0,
                    child: _buildEntete(
                      loc: loc,
                      positions: positions,
                      alerts: alerts,
                      groups: groups,
                      savedPasture: savedPasture,
                      aZone: aZone,
                    ),
                  ),
                  // Contrôles + panneau empilés : aucune hauteur estimée.
                  PositionedDirectional(
                    start: 12,
                    end: 12,
                    bottom: basSysteme + 22,
                    child: _buildBas(
                      loc: loc,
                      positions: positions,
                      alerts: alerts,
                      colliers: colliers,
                      groups: groups,
                      aZone: aZone,
                      mapPoints: mapPoints,
                      hauteurMax: contraintes.maxHeight * 0.42,
                    ),
                  ),
                  PositionedDirectional(
                    start: 8,
                    bottom: basSysteme + 4,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          loc.openStreetMapAttribution,
                          style: const TextStyle(
                            color: _secondaire,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  // ----------------------------- Carte -------------------------------------

  Widget _buildCarte({
    required Map<String, LatLng> positions,
    required Set<String> alerts,
    required Set<String> colliers,
    required List<_HerdGroup> groups,
    required Map<String, Color> couleurs,
    required List<LatLng> savedPasture,
    required bool aZone,
  }) {
    final zone = _couleurZone;

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: const LatLng(36.8015, 10.182),
        initialZoom: 14,
        onTap: (_, _) {
          FocusScope.of(context).unfocus();
          if (_selectedAnimalId != null) {
            setState(() => _selectedAnimalId = null);
          }
        },
        onPositionChanged: (camera, hasGesture) {
          final palier = (camera.zoom * 4).round() / 4;
          if (mounted && palier != _zoomVue.value) _zoomVue.value = palier;
        },
      ),
      children: [
        _tileLayer(),
        if (aZone)
          PolygonLayer(
            polygons: [
              Polygon(
                points: savedPasture,
                color: zone.withValues(alpha: 0.16),
                borderColor: zone,
                borderStrokeWidth: 4,
              ),
            ],
          ),
        if (aZone) CircleLayer(circles: _pastureVertices(savedPasture)),
        // Mesures entre le grand troupeau et les autres.
        PolylineLayer(polylines: _distanceLines(groups)),
        // Périmètres des groupes.
        CircleLayer(circles: _groupCircles(groups)),
        // Distances et rayon.
        MarkerLayer(markers: _distanceLabels(groups)),
        // Animaux : seule cette couche réagit au zoom.
        ValueListenableBuilder<double>(
          valueListenable: _zoomVue,
          builder: (context, zoom, _) {
            final echelle = _echellePourZoom(zoom);
            final noms = zoom >= _zoomNoms;
            return MarkerLayer(
              markers: [
                for (final entry in positions.entries)
                  Marker(
                    point: entry.value,
                    width: 48,
                    height: 48,
                    child: _AnimalMarker(
                      id: entry.key,
                      color: alerts.contains(entry.key)
                          ? _alerte
                          : (couleurs[entry.key] ?? _vert),
                      hasAlert: alerts.contains(entry.key),
                      silentCollar: colliers.contains(entry.key),
                      isSelected: _selectedAnimalId == entry.key,
                      showName: noms,
                      scale: echelle,
                      onTap: () =>
                          setState(() => _selectedAnimalId = entry.key),
                    ),
                  ),
                if (_searchedPoint != null)
                  Marker(
                    point: _searchedPoint!,
                    width: 48,
                    height: 54,
                    alignment: Alignment.topCenter,
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: _bleu,
                      size: 46,
                      shadows: [Shadow(color: Colors.white, blurRadius: 8)],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  // ----------------------------- En-tête -----------------------------------

  Widget _buildEntete({
    required AppLocalizations loc,
    required Map<String, LatLng> positions,
    required Set<String> alerts,
    required List<_HerdGroup> groups,
    required List<LatLng> savedPasture,
    required bool aZone,
  }) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 0),
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Barre : marque, recherche, langue.
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: _decoCarte(),
                  child: Row(
                    children: [
                      const _MarqueTraceur(taille: 44),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _SearchField(
                          controller: _searchController,
                          hint: loc.searchAnimalsAndCoordinates,
                          clearTooltip: _t('Effacer', 'مسح'),
                          onSubmitted: _rechercher,
                          onClear: () => setState(() {
                            _selectedAnimalId = null;
                            _searchedPoint = null;
                          }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _boutonLangue(loc),
                    ],
                  ),
                ),
                // Suggestions pendant la saisie.
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (context, valeur, _) {
                    final liste = _suggestions(valeur.text, positions);
                    if (liste.isEmpty) return const SizedBox.shrink();
                    return Container(
                      margin: const EdgeInsets.only(top: 6),
                      decoration: _decoCarte(rayon: 14),
                      child: Column(
                        children: [
                          for (final id in liste)
                            InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => _choisirSuggestion(id),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      alerts.contains(id)
                                          ? Icons.warning_amber_rounded
                                          : Icons.pets_rounded,
                                      size: 18,
                                      color: alerts.contains(id)
                                          ? _alerte
                                          : _vert,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        id,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: _encre,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                // Chiffres clés.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _chip(
                        icone: Icons.pets_rounded,
                        texte: loc.countAnimals(positions.length),
                      ),
                      if (groups.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _chip(
                          icone: Icons.groups_outlined,
                          texte: loc.groupCount(groups.length),
                        ),
                      ],
                      if (alerts.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _chip(
                          icone: Icons.warning_amber_rounded,
                          texte: loc.countAlerts(alerts.length),
                          fond: _alerte,
                          texteCouleur: Colors.white,
                          iconeCouleur: Colors.white,
                          onTap: () => _focusAlerts(alerts),
                        ),
                      ],
                      if (aZone) ...[
                        const SizedBox(width: 8),
                        _chip(
                          icone: Icons.map_outlined,
                          texte: loc.zoneLabel(
                            _localizedPastureName(
                              widget.service.nomPature,
                              loc,
                            ),
                          ),
                          onTap: () => _fitPasture(savedPasture),
                          maxLargeur: 240,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip({
    required String texte,
    IconData? icone,
    Widget? repere,
    Color texteCouleur = _encre,
    Color fond = _surface,
    Color iconeCouleur = _vert,
    VoidCallback? onTap,
    double maxLargeur = 200,
  }) {
    return Material(
      color: fond.withValues(alpha: 0.96),
      shape: StadiumBorder(
        side: BorderSide(
          color: fond == _surface ? _bordure : Colors.transparent,
        ),
      ),
      elevation: 1.5,
      shadowColor: const Color(0x33183A2C),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: 36, maxWidth: maxLargeur),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              widthFactor: 1,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (repere != null) ...[
                    repere,
                    const SizedBox(width: 7),
                  ] else if (icone != null) ...[
                    Icon(icone, size: 16, color: iconeCouleur),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      texte,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: texteCouleur,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _boutonLangue(AppLocalizations loc) {
    final fr = Localizations.localeOf(context).languageCode == 'fr';
    return Tooltip(
      message: loc.settingsLanguageSection,
      child: Material(
        color: _fond,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: _bordure),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => appLocaleController.changer(fr ? 'ar' : 'fr'),
          child: const SizedBox(
            width: 44,
            height: 44,
            child: Icon(Icons.translate_rounded, color: _vert, size: 21),
          ),
        ),
      ),
    );
  }

  // ------------------------------ Bas --------------------------------------

  Widget _buildBas({
    required AppLocalizations loc,
    required Map<String, LatLng> positions,
    required Set<String> alerts,
    required Set<String> colliers,
    required List<_HerdGroup> groups,
    required bool aZone,
    required List<LatLng> mapPoints,
    required double hauteurMax,
  }) {
    final selection = _selectedAnimalId;
    final point = selection == null ? null : positions[selection];
    final animalAlerts = _activeAnomaliesByAnimal(
      AppLocalizations.of(context)!,
    );

    final Widget contenu;
    if (selection != null && point != null) {
      contenu = _buildSelectedAnimalCard(
        animalId: selection,
        point: point,
        hasAlert: alerts.contains(selection),
        silentCollar: colliers.contains(selection),
        group: _groupOf(groups, selection),
      );
    } else if (positions.isEmpty && animalAlerts.isEmpty) {
      contenu = _buildEmptyPositionsNotice();
    } else {
      contenu = _PanneauGroupes(
        groups: groups,
        animalCount: positions.length,
        animalAlerts: animalAlerts,
        hasAlerts: alerts.isNotEmpty,
        hasSilentCollar: colliers.isNotEmpty,
        hasZone: aZone,
        couleurZone: _couleurZone,
        ouvert: _panneauOuvert,
        hauteurMax: hauteurMax,
        onToggle: () => setState(() => _panneauOuvert = !_panneauOuvert),
        onGroupTap: (g) => _focusGroup(g, positions),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Spacer(),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _BoutonCarte(
                  icon: Icons.my_location_rounded,
                  tooltip: loc.centerAnimals,
                  onPressed: () => _fitAnimals(mapPoints),
                ),
                const SizedBox(height: 8),
                _ZoomPill(
                  zoomInTooltip: loc.zoomIn,
                  zoomOutTooltip: loc.zoomOut,
                  onZoomIn: () => _zoom(1),
                  onZoomOut: () => _zoom(-1),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: contenu,
          ),
        ),
      ],
    );
  }

  String _localizedPastureName(String? name, AppLocalizations loc) {
    final trimmedName = name?.trim();
    if (trimmedName == null || trimmedName.isEmpty) return loc.pastureName;
    switch (trimmedName.toLowerCase()) {
      case 'pâturage':
        return loc.pastureName;
      case 'pâturage principal':
        return loc.mainPastureName;
      default:
        return trimmedName;
    }
  }

  Widget _buildSelectedAnimalCard({
    required String animalId,
    required LatLng point,
    required bool hasAlert,
    required bool silentCollar,
    required _HerdGroup? group,
  }) {
    final loc = AppLocalizations.of(context)!;
    final statut = silentCollar
        ? loc.collarNoSignal
        : (hasAlert
              ? loc.alertActive
              : (group != null ? group.label : loc.positionLive));
    final urgent = hasAlert || silentCollar;
    final distance = group?.distanceFromMain;

    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 6, 12),
      decoration: _decoCarte(rayon: 18, alpha: 0.98),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: urgent ? const Color(0xFFFDECEA) : const Color(0xFFE9EFE9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              silentCollar
                  ? Icons.sensors_off_rounded
                  : (hasAlert
                        ? Icons.warning_amber_rounded
                        : Icons.pets_rounded),
              color: urgent ? _alerte : _vert,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  animalId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _encre,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: urgent ? _alerte : (group?.color ?? _vert),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        statut,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: urgent ? _alerte : _secondaire,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (distance != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    _t(
                      'À ${_formatDistance(distance)} du grand troupeau',
                      'يبعد ${_formatDistance(distance)} عن القطيع الرئيسي',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _secondaire, fontSize: 12.5),
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(color: _secondaire, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: loc.close,
                onPressed: () => setState(() => _selectedAnimalId = null),
                icon: const Icon(
                  Icons.close_rounded,
                  color: _secondaire,
                  size: 22,
                ),
              ),
              IconButton(
                tooltip: _t('Copier les coordonnées', 'نسخ الإحداثيات'),
                onPressed: () => _copierCoordonnees(point),
                icon: const Icon(
                  Icons.copy_rounded,
                  color: _secondaire,
                  size: 19,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyPositionsNotice() {
    final loc = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: _decoCarte(rayon: 14, alpha: 0.98),
      child: Row(
        children: [
          const Icon(Icons.location_searching_rounded, color: _vert, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              loc.waitingForFirstPositions,
              style: const TextStyle(
                color: _encre,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------------------
// Modèle
// -------------------------------------------------------------------------
class _HerdGroup {
  const _HerdGroup({
    required this.label,
    required this.color,
    required this.center,
    required this.radiusMeters,
    required this.animalIds,
    required this.isMain,
    required this.isAlert,
    this.distanceFromMain,
  });

  final String label;
  final Color color;
  final LatLng center;
  final double radiusMeters;
  final List<String> animalIds;
  final bool isMain;
  final bool isAlert;
  final double? distanceFromMain;

  _HerdGroup withDistance(double distance) => _HerdGroup(
    label: label,
    color: color,
    center: center,
    radiusMeters: radiusMeters,
    animalIds: animalIds,
    isMain: isMain,
    isAlert: isAlert,
    distanceFromMain: distance,
  );
}

// -------------------------------------------------------------------------
// Widgets
// -------------------------------------------------------------------------

/// Panneau du bas « Groupes détectés » : compact, repliable, une ligne par
/// groupe (couleur, effectif, distance au grand troupeau) + légende.
class _PanneauGroupes extends StatelessWidget {
  const _PanneauGroupes({
    required this.groups,
    required this.animalCount,
    required this.animalAlerts,
    required this.hasAlerts,
    required this.hasSilentCollar,
    required this.hasZone,
    required this.couleurZone,
    required this.ouvert,
    required this.hauteurMax,
    required this.onToggle,
    required this.onGroupTap,
  });

  final List<_HerdGroup> groups;
  final int animalCount;
  final Map<String, List<String>> animalAlerts;
  final bool hasAlerts;
  final bool hasSilentCollar;
  final bool hasZone;
  final Color couleurZone;
  final bool ouvert;
  final double hauteurMax;
  final VoidCallback onToggle;
  final ValueChanged<_HerdGroup> onGroupTap;

  Widget _ligne({
    required Color couleur,
    required String texte,
    Color texteCouleur = _encre,
    int? effectif,
    double? distance,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: couleur,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: couleur.withValues(alpha: 0.5),
                      blurRadius: 3,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  texte,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: texteCouleur,
                  ),
                ),
              ),
              if (distance != null) ...[
                const Icon(
                  Icons.straighten_rounded,
                  size: 14,
                  color: _secondaire,
                ),
                const SizedBox(width: 4),
                Text(
                  _formatDistance(distance),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: _secondaire,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              if (effectif != null) ...[
                const Icon(Icons.pets_rounded, size: 14, color: _secondaire),
                const SizedBox(width: 4),
                Text(
                  '$effectif',
                  style: const TextStyle(
                    fontSize: 13,
                    color: _secondaire,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (onTap != null)
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _secondaire,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _legende(Widget repere, String texte) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        repere,
        const SizedBox(width: 6),
        Text(texte, style: const TextStyle(fontSize: 12, color: _secondaire)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final nbGroupes = groups.length;
    final legende = <Widget>[
      if (hasAlerts)
        _legende(
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _alerte,
              border: Border.all(
                color: _alerte.withValues(alpha: 0.35),
                width: 3,
              ),
            ),
          ),
          loc.animalInAlert,
        ),
      if (hasSilentCollar)
        _legende(
          const Icon(Icons.sensors_off_rounded, size: 15, color: _alerte),
          loc.collarNoSignal,
        ),
      if (hasZone)
        _legende(
          Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: couleurZone, width: 2.5),
            ),
          ),
          loc.pastureZone,
        ),
    ];

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(maxHeight: math.max(160, hauteurMax)),
      decoration: _decoCarte(rayon: 20, alpha: 0.98),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onVerticalDragUpdate: (details) {
              if ((details.delta.dy < -1 && !ouvert) ||
                  (details.delta.dy > 1 && ouvert)) {
                onToggle();
              }
            },
            child: InkWell(
              onTap: onToggle,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _bordure,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.groups_outlined,
                          color: _vert,
                          size: 22,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            loc.detectedGroups,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _encre,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (nbGroupes > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE9EFE9),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              loc.groupCount(nbGroupes),
                              style: const TextStyle(
                                color: _vert,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        const SizedBox(width: 4),
                        Icon(
                          ouvert
                              ? Icons.keyboard_arrow_down_rounded
                              : Icons.keyboard_arrow_up_rounded,
                          color: _secondaire,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (ouvert) ...[
            const Divider(height: 1, color: _bordure),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
                children: [
                  if (groups.isEmpty)
                    _ligne(
                      couleur: _vert,
                      texte: loc.liveTrackedAnimals,
                      effectif: animalCount,
                    )
                  else
                    for (final group in groups)
                      _ligne(
                        couleur: group.color,
                        texte: group.isAlert
                            ? '${group.label} · ${loc.alertSuffix}'
                            : group.label,
                        texteCouleur: group.isAlert ? _alerte : _encre,
                        effectif: group.animalIds.isEmpty
                            ? null
                            : group.animalIds.length,
                        distance: group.distanceFromMain,
                        onTap: () => onGroupTap(group),
                      ),
                  if (animalAlerts.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        10,
                        12,
                        10,
                        4,
                      ),
                      child: Text(
                        Localizations.localeOf(context).languageCode == 'ar'
                            ? 'حيوانات بها تنبيه'
                            : 'ANIMAUX AVEC ANOMALIE',
                        style: const TextStyle(
                          color: _alerte,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    for (final entry in animalAlerts.entries)
                      ListTile(
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        leading: const Icon(
                          Icons.warning_amber_rounded,
                          color: _alerte,
                        ),
                        title: Text(
                          entry.key,
                          style: const TextStyle(
                            color: _alerte,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(entry.value.join(' · ')),
                      ),
                  ],
                  if (legende.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 10, 8, 2),
                      child: Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        children: legende,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Pastille d'un animal, centrée sur sa position GPS. Zone tactile de 48 px.
/// Une alerte ou une sélection ajoute un anneau visible de loin.
class _AnimalMarker extends StatelessWidget {
  const _AnimalMarker({
    required this.id,
    required this.color,
    required this.hasAlert,
    required this.silentCollar,
    required this.isSelected,
    required this.showName,
    required this.scale,
    required this.onTap,
  });

  final String id;
  final Color color;
  final bool hasAlert;
  final bool silentCollar; // collier sans signal
  final bool isSelected;
  final bool showName;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final taille = (isSelected ? 28.0 : 22.0) * scale;
    final anneau = hasAlert || silentCollar
        ? _alerte
        : (isSelected ? color : null);

    return Semantics(
      button: true,
      label: id,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: taille,
                height: taille,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
                    width: isSelected ? 3 : 2.5,
                  ),
                  boxShadow: [
                    if (anneau != null)
                      BoxShadow(
                        color: anneau.withValues(alpha: 0.38),
                        spreadRadius: 5 * scale,
                        blurRadius: 0,
                      ),
                    const BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 4,
                      offset: Offset(0, 1.5),
                    ),
                  ],
                ),
                child: Icon(
                  silentCollar
                      ? Icons.sensors_off_rounded
                      : (hasAlert
                            ? Icons.priority_high_rounded
                            : Icons.pets_rounded),
                  color: Colors.white,
                  size: (isSelected ? 16 : 13) * scale,
                ),
              ),
              if (showName || isSelected)
                Positioned(
                  top: 24 + taille / 2 + 4,
                  left: -22,
                  right: -22,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isSelected ? color : _bordure,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1F183A2C),
                            blurRadius: 4,
                            offset: Offset(0, 1.5),
                          ),
                        ],
                      ),
                      child: Text(
                        id,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: hasAlert ? _alerte : _encre,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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

/// Barre de recherche compacte (animal ou coordonnées).
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.clearTooltip,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final String clearTooltip;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      height: 44,
      padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
      decoration: BoxDecoration(
        color: _fond,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _bordure),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: _secondaire, size: 21),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: onSubmitted,
              style: const TextStyle(
                color: _encre,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
              cursorColor: _vert,
              decoration: InputDecoration(
                hintText: hint,
                hintMaxLines: 1,
                hintStyle: const TextStyle(color: _secondaire, fontSize: 13.5),
                isDense: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              if (value.text.isEmpty) return const SizedBox.shrink();
              return IconButton(
                tooltip: clearTooltip,
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  controller.clear();
                  onClear();
                },
                icon: const Icon(
                  Icons.close_rounded,
                  color: _secondaire,
                  size: 19,
                ),
              );
            },
          ),
          Material(
            color: _vert,
            borderRadius: BorderRadius.circular(9),
            child: InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () => onSubmitted(controller.text),
              child: SizedBox(
                width: 36,
                height: 36,
                child: Icon(
                  rtl ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Logo de l'application affiché dans l'en-tête de la carte.
class _MarqueTraceur extends StatelessWidget {
  const _MarqueTraceur({required this.taille});

  final double taille;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.asset(
        'assets/images/logo.png',
        width: taille,
        height: taille,
        fit: BoxFit.cover,
      ),
    );
  }
}

/// Bouton carré blanc (recentrer).
class _BoutonCarte extends StatelessWidget {
  const _BoutonCarte({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _decoCarte(rayon: 14),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: _encre, size: 22),
        style: IconButton.styleFrom(
          minimumSize: const Size(46, 46),
          maximumSize: const Size(46, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}

/// Boutons de zoom + / − dans une même pastille verticale.
class _ZoomPill extends StatelessWidget {
  const _ZoomPill({
    required this.zoomInTooltip,
    required this.zoomOutTooltip,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  final String zoomInTooltip;
  final String zoomOutTooltip;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  @override
  Widget build(BuildContext context) {
    final style = IconButton.styleFrom(
      minimumSize: const Size(46, 46),
      maximumSize: const Size(46, 46),
    );

    return Container(
      decoration: _decoCarte(rayon: 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: zoomInTooltip,
            onPressed: onZoomIn,
            icon: const Icon(Icons.add_rounded, color: _encre, size: 24),
            style: style,
          ),
          Container(width: 26, height: 1, color: _bordure),
          IconButton(
            tooltip: zoomOutTooltip,
            onPressed: onZoomOut,
            icon: const Icon(Icons.remove_rounded, color: _encre, size: 24),
            style: style,
          ),
        ],
      ),
    );
  }
}
