import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'auth_service.dart';
import 'native/canaux.dart';
import 'offline_storage.dart';

const String _apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://traceur-backend.onrender.com',
);

String get wsUrl {
  final uri = Uri.tryParse(_apiBaseUrl);
  if (uri == null || (!uri.scheme.startsWith('http'))) {
    return 'wss://traceur-backend.onrender.com/ws';
  }
  final scheme = uri.scheme == 'http' ? 'ws' : 'wss';
  return Uri(
    scheme: scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    path: '${uri.path.replaceAll(RegExp(r'/$'), '')}/ws',
  ).toString();
}

/// Connexion WebSocket avec reconnexion automatique.
/// Garde en mémoire : dernières positions, alertes actives, troupeau
/// et zone de pâturage (géorepérage).
class WsService extends ChangeNotifier {
  WsService({OfflineStorage? stockage})
    : _stockage = stockage ?? OfflineStorage.instance;

  @visibleForTesting
  static int compterAlertesActives(Iterable<Map<String, dynamic>> alertes) =>
      alertes
          .where((alerte) => alerte['resolue'] != true)
          .map((alerte) => (alerte['animal_id'] ?? '').toString())
          .toSet()
          .length;

  final OfflineStorage _stockage;
  WebSocketChannel? _canal;
  Timer? _ping;
  Timer? _attenteEtatInitial;
  Timer? _reconnexion;
  Timer? _cachePositionsTimer;
  bool _ferme = false;
  bool _suspendu = false;
  bool _connexionEnCours = false;
  bool _positionsChargees = false;
  bool _verificationSessionDemarree = false;
  Future<void>? _chargementCache;
  int _generationConnexion = 0;
  int _essais = 0;

  bool connecte = false;
  final Map<String, Map<String, dynamic>> positions = {};

  /// Alertes ACTIVES uniquement : une alerte résolue est retirée de la liste.
  List<Map<String, dynamic>> alertes = [];
  Map<String, dynamic>? troupeau;

  /// Sommets de la zone de pâturage active : [{latitude, longitude}, ...]
  /// null = aucune zone enregistrée.
  List<Map<String, dynamic>>? pature;

  /// Nom de la zone de pâturage active.
  String? nomPature;

  /// AJOUT : « auto » (suit le grand troupeau) ou « manuel » (fixe).
  String? modePature;

  /// AJOUT : marge autour du grand troupeau (mode auto), en mètres.
  double? margePature;

  void demarrer() {
    if (connecte || _canal != null || !AuthService.instance.connecte) return;
    _ferme = false;
    _suspendu = false;
    unawaited(_connecter());
  }

  void suspendre() {
    if (_suspendu) return;
    _suspendu = true;
    _generationConnexion++;
    _connexionEnCours = false;
    _reconnexion?.cancel();
    _reconnexion = null;
    _ping?.cancel();
    _ping = null;
    _attenteEtatInitial?.cancel();
    _attenteEtatInitial = null;
    final canal = _canal;
    _canal = null;
    canal?.sink.close();
    if (connecte) {
      connecte = false;
      notifyListeners();
    }
  }

  void reprendre() {
    if (_ferme) return;
    if (!_suspendu &&
        (connecte ||
            _canal != null ||
            _connexionEnCours ||
            _reconnexion != null)) {
      return;
    }
    if (!AuthService.instance.connecte) return;
    _suspendu = false;
    _generationConnexion++;
    _connexionEnCours = false;
    _reconnexion?.cancel();
    _reconnexion = null;
    _attenteEtatInitial?.cancel();
    _attenteEtatInitial = null;
    if (_canal != null) {
      final canal = _canal;
      _canal = null;
      canal?.sink.close();
    }
    if (connecte) {
      connecte = false;
      notifyListeners();
    }
    unawaited(_connecter());
  }

  void arreter() {
    _ferme = true;
    _suspendu = false;
    _generationConnexion++;
    _connexionEnCours = false;
    _reconnexion?.cancel();
    _reconnexion = null;
    _ping?.cancel();
    _ping = null;
    _attenteEtatInitial?.cancel();
    _attenteEtatInitial = null;
    _cachePositionsTimer?.cancel();
    _cachePositionsTimer = null;
    _verificationSessionDemarree = false;
    _canal?.sink.close();
    _canal = null;
    connecte = false;
    _positionsChargees = false;
    _chargementCache = null;
    positions.clear();
    alertes.clear();
    troupeau = null;
    _appliquerZone(null);
    notifyListeners();
  }

  /// Convertit la liste JSON des sommets en liste de Map.
  List<Map<String, dynamic>> _lireSommets(dynamic brut) {
    if (brut is! List) {
      throw const FormatException('Les sommets de la zone sont invalides.');
    }
    return brut.map((sommet) {
      if (sommet is! Map) {
        throw const FormatException('Un sommet de la zone est invalide.');
      }
      return Map<String, dynamic>.from(sommet);
    }).toList();
  }

  /// AJOUT : applique (ou efface) la zone reçue du serveur.
  void _appliquerZone(dynamic z) {
    if (z == null) {
      pature = null;
      nomPature = null;
      modePature = null;
      margePature = null;
    } else {
      if (z is! Map) {
        throw const FormatException('La zone de pâturage est invalide.');
      }
      final zone = Map<String, dynamic>.from(z);
      final nom = zone['name'];
      final mode = zone['mode'];
      final marge = zone['marge_m'];
      if ((nom != null && nom is! String) ||
          (mode != null && mode is! String) ||
          (marge != null && marge is! num)) {
        throw const FormatException('Les détails de la zone sont invalides.');
      }
      pature = _lireSommets(zone['coordinates']);
      nomPature = nom as String?;
      modePature = mode as String?;
      margePature = (marge as num?)?.toDouble();
    }
  }

  Future<void> _connecter() async {
    if (_ferme ||
        _suspendu ||
        _connexionEnCours ||
        _canal != null ||
        !AuthService.instance.connecte) {
      return;
    }
    _connexionEnCours = true;
    final generation = _generationConnexion;
    WebSocketChannel? canal;
    try {
      await _chargerCachePositions();
      if (generation != _generationConnexion || _suspendu || _ferme) return;
      await AuthService.instance
          .synchroniserAuthentificationWidgetDepuisNatif();
      if (generation != _generationConnexion ||
          _suspendu ||
          _ferme ||
          !AuthService.instance.connecte) {
        return;
      }
      _verifierSessionEnArrierePlan();

      final channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      canal = channel;
      _canal = channel;
      channel.stream.listen(
        _surMessage,
        onError: (Object erreur) {
          debugPrint('Connexion WebSocket interrompue : $erreur');
          _surFermeture(channel);
        },
        onDone: () => _surFermeture(channel),
        cancelOnError: true,
      );
      await channel.ready.timeout(const Duration(seconds: 20));
      if (generation != _generationConnexion ||
          _ferme ||
          _suspendu ||
          !identical(_canal, channel)) {
        return;
      }
      channel.sink.add(jsonEncode({'token': AuthService.instance.jeton}));
      _ping?.cancel();
      _ping = Timer.periodic(const Duration(seconds: 25), (_) {
        try {
          channel.sink.add('ping');
        } catch (_) {}
      });
      _attenteEtatInitial?.cancel();
      _attenteEtatInitial = Timer(const Duration(seconds: 30), () {
        if (connecte || !identical(_canal, channel)) return;
        debugPrint('Aucun état initial reçu sur le WebSocket.');
        _fermerCanalEnEchec(channel);
        _planifierReconnexion();
      });
    } on TimeoutException catch (erreur) {
      debugPrint('Délai de connexion WebSocket dépassé : $erreur');
      _fermerCanalEnEchec(canal);
    } on WebSocketChannelException catch (erreur) {
      debugPrint('Connexion WebSocket impossible : $erreur');
      _fermerCanalEnEchec(canal);
    } finally {
      if (generation == _generationConnexion) {
        _connexionEnCours = false;
      }
      if (generation == _generationConnexion &&
          !_ferme &&
          !_suspendu &&
          _canal == null &&
          _reconnexion == null &&
          AuthService.instance.connecte) {
        _planifierReconnexion();
      }
    }
  }

  void _verifierSessionEnArrierePlan() {
    if (_verificationSessionDemarree) return;
    _verificationSessionDemarree = true;
    unawaited(_verifierSession());
  }

  Future<void> _verifierSession() async {
    try {
      await AuthService.instance.verifierSessionActive();
    } on ErreurApi catch (erreur) {
      debugPrint('Vérification de session impossible : $erreur');
    }
  }

  void _fermerCanalEnEchec(WebSocketChannel? canal) {
    if (canal == null || !identical(_canal, canal)) return;
    _canal = null;
    _ping?.cancel();
    _ping = null;
    _attenteEtatInitial?.cancel();
    _attenteEtatInitial = null;
    canal.sink.close();
  }

  void _mettreAJourTroupeau(dynamic valeur) {
    final prochain = valeur is Map ? Map<String, dynamic>.from(valeur) : null;
    if (kDebugMode) {
      String decrire(dynamic valeur) {
        if (valeur is Map) return valeur.keys.join(',');
        return valeur?.runtimeType.toString() ?? 'null';
      }

      String decrireAnimauxActifs(dynamic valeur) {
        if (valeur is List) return valeur.length.toString();
        if (valeur is num) return valeur.toString();
        return valeur?.runtimeType.toString() ?? 'absent';
      }

      final principal = prochain?['grand_troupeau'];
      final autres = prochain?['autres_groupes'];
      final animauxActifs = prochain?['animaux_actifs'];
      final premierAutre = autres is List && autres.isNotEmpty
          ? autres.first
          : null;
      final zonePremierAutre = premierAutre is Map
          ? premierAutre['zone']
          : null;
      debugPrint(
        'Résumé troupeau reçu: type=${valeur?.runtimeType ?? 'null'}, '
        'statut=${prochain?['statut'] ?? 'absent'}, '
        'champs=${decrire(prochain)}, '
        'animaux_actifs=${decrireAnimauxActifs(animauxActifs)}, '
        'principal=${decrire(principal)}, '
        'autres=${autres is List ? autres.length : decrire(autres)}, '
        'premierAutre=${decrire(premierAutre)}, '
        'zonePremierAutre=${decrire(zonePremierAutre)}',
      );
    }
    if (prochain?['statut'] == 'ok' ||
        (prochain == null && positions.isEmpty)) {
      troupeau = prochain;
    }
    unawaited(_sauvegarderCacheTroupeau());
  }

  void _surMessage(dynamic brut) {
    final texte = brut as String;

    final msg = jsonDecode(texte) as Map<String, dynamic>;
    _attenteEtatInitial?.cancel();
    _attenteEtatInitial = null;
    connecte = true;
    _essais = 0;
    var widgetAlertesModifie = false;
    switch (msg['type']) {
      case 'etat':
        positions
          ..clear()
          ..addEntries(
            (msg['positions'] as List).map(
              (p) => MapEntry(
                p['animal_id'] as String,
                Map<String, dynamic>.from(p),
              ),
            ),
          );
        alertes = (msg['alertes_actives'] as List)
            .map((a) => Map<String, dynamic>.from(a))
            .toList();
        unawaited(_sauvegarderCacheAlertes());
        _mettreAJourTroupeau(msg['troupeau']);
        final zoneInitiale = msg['pature'];
        if (zoneInitiale != null) {
          _appliquerZone(zoneInitiale);
          unawaited(_sauvegarderCachePature());
        }
        widgetAlertesModifie = true;
        _planifierCachePositions();
        break;

      case 'troupeau':
        _mettreAJourTroupeau(msg['data']);
        break;

      case 'position':
        final p = Map<String, dynamic>.from(msg['data']);
        positions[p['animal_id']] = p;
        _planifierCachePositions();
        break;

      case 'alerte':
        alertes.insert(0, Map<String, dynamic>.from(msg['data']));
        if (alertes.length > 50) alertes = alertes.sublist(0, 50);
        unawaited(_sauvegarderCacheAlertes());
        widgetAlertesModifie = true;
        break;

      case 'alerte_resolue':
        final d = msg['data'];
        alertes.removeWhere(
          (a) => a['animal_id'] == d['animal_id'] && a['type'] == d['type'],
        );
        unawaited(_sauvegarderCacheAlertes());
        widgetAlertesModifie = true;
        break;

      case 'pature':
        // data == null : zone supprimée côté serveur
        _appliquerZone(msg['data']);
        unawaited(_sauvegarderCachePature());
        break;
    }

    notifyListeners();
    if (widgetAlertesModifie) unawaited(synchroniserWidgetAlertes());
  }

  @visibleForTesting
  Future<void> chargerCachePourTests() => _chargerCachePositions();

  @visibleForTesting
  void traiterMessagePourTests(Map<String, dynamic> message) {
    _surMessage(jsonEncode(message));
  }

  Future<void> _chargerCachePositions() {
    final chargement = _chargementCache;
    if (chargement != null) return chargement;
    if (_positionsChargees) return Future<void>.value();
    final nouveauChargement = _chargerCachePositionsUneFois();
    _chargementCache = nouveauChargement;
    return nouveauChargement;
  }

  Future<void> _chargerCachePositionsUneFois() async {
    _positionsChargees = true;
    try {
      final cache = await _stockage.lireJson('positions');
      if (cache != null && cache is! List) {
        throw const FormatException('Le cache des positions est invalide.');
      }
      if (cache is List) {
        positions
          ..clear()
          ..addEntries(
            cache.map((element) {
              if (element is! Map || element['animal_id'] is! String) {
                throw const FormatException(
                  'Une position enregistrée hors connexion est invalide.',
                );
              }
              final position = Map<String, dynamic>.from(element);
              return MapEntry(position['animal_id'] as String, position);
            }),
          );
      }
    } on FormatException catch (erreur) {
      debugPrint('Cache hors connexion des positions invalide : $erreur');
    } on PlatformException catch (erreur) {
      debugPrint(
        'Lecture du cache des positions impossible : ${erreur.message}',
      );
    } on MissingPluginException catch (erreur) {
      debugPrint(
        'Canal du cache des positions indisponible : ${erreur.message}',
      );
    } on ErreurApi catch (erreur) {
      debugPrint('Lecture du cache des positions impossible : $erreur');
    }

    try {
      final cache = await _stockage.lireJson('alertes');
      if (cache != null) {
        if (cache is! List) {
          throw const FormatException('Le cache des alertes est invalide.');
        }
        alertes = cache.map((element) {
          if (element is! Map) {
            throw const FormatException('Une alerte enregistrée est invalide.');
          }
          return Map<String, dynamic>.from(element);
        }).toList();
      }
    } on FormatException catch (erreur) {
      debugPrint('Cache hors connexion des alertes invalide : $erreur');
    } on PlatformException catch (erreur) {
      debugPrint('Lecture du cache des alertes impossible : ${erreur.message}');
    } on MissingPluginException catch (erreur) {
      debugPrint('Canal du cache des alertes indisponible : ${erreur.message}');
    } on ErreurApi catch (erreur) {
      debugPrint('Lecture du cache des alertes impossible : $erreur');
    }

    try {
      final cache = await _stockage.lireJson('troupeau');
      if (cache != null) {
        if (cache is! Map) {
          throw const FormatException('Le cache du troupeau est invalide.');
        }
        troupeau = Map<String, dynamic>.from(cache);
      }
    } on FormatException catch (erreur) {
      debugPrint('Cache hors connexion du troupeau invalide : $erreur');
    } on PlatformException catch (erreur) {
      debugPrint('Lecture du cache du troupeau impossible : ${erreur.message}');
    } on MissingPluginException catch (erreur) {
      debugPrint('Canal du cache du troupeau indisponible : ${erreur.message}');
    } on ErreurApi catch (erreur) {
      debugPrint('Lecture du cache du troupeau impossible : $erreur');
    }

    try {
      final cache = await _stockage.lireJson('pature');
      if (cache != null) {
        if (cache is! Map) {
          throw const FormatException('Le cache de la zone est invalide.');
        }
        _appliquerZone(Map<String, dynamic>.from(cache));
      }
    } on FormatException catch (erreur) {
      debugPrint('Cache hors connexion de la zone invalide : $erreur');
    } on PlatformException catch (erreur) {
      debugPrint('Lecture du cache de la zone impossible : ${erreur.message}');
    } on MissingPluginException catch (erreur) {
      debugPrint('Canal du cache de la zone indisponible : ${erreur.message}');
    } on ErreurApi catch (erreur) {
      debugPrint('Lecture du cache de la zone impossible : $erreur');
    }
    notifyListeners();
  }

  Future<void> _sauvegarderCacheTroupeau() async {
    try {
      final donnees = troupeau;
      if (donnees == null) {
        await _stockage.supprimer('troupeau');
      } else {
        await _stockage.ecrireJson('troupeau', donnees);
      }
    } on PlatformException catch (erreur) {
      debugPrint(
        'Écriture du cache du troupeau impossible : ${erreur.message}',
      );
    } on MissingPluginException catch (erreur) {
      debugPrint('Canal du cache du troupeau indisponible : ${erreur.message}');
    } on ErreurApi catch (erreur) {
      debugPrint('Écriture du cache du troupeau impossible : $erreur');
    }
  }

  Future<void> _sauvegarderCacheAlertes() async {
    try {
      await _stockage.ecrireJson('alertes', alertes);
    } on PlatformException catch (erreur) {
      debugPrint(
        'Écriture du cache des alertes impossible : ${erreur.message}',
      );
    } on MissingPluginException catch (erreur) {
      debugPrint('Canal du cache des alertes indisponible : ${erreur.message}');
    } on ErreurApi catch (erreur) {
      debugPrint('Écriture du cache des alertes impossible : $erreur');
    }
  }

  Future<void> _sauvegarderCachePature() async {
    try {
      final sommets = pature;
      if (sommets == null) {
        await _stockage.supprimer('pature');
      } else {
        await _stockage.ecrireJson('pature', {
          'coordinates': sommets,
          'name': nomPature,
          'mode': modePature,
          'marge_m': margePature,
        });
      }
    } on PlatformException catch (erreur) {
      debugPrint('Écriture du cache de la zone impossible : ${erreur.message}');
    } on MissingPluginException catch (erreur) {
      debugPrint('Canal du cache de la zone indisponible : ${erreur.message}');
    } on ErreurApi catch (erreur) {
      debugPrint('Écriture du cache de la zone impossible : $erreur');
    }
  }

  void _planifierCachePositions() {
    _cachePositionsTimer?.cancel();
    _cachePositionsTimer = Timer(const Duration(milliseconds: 500), () {
      _cachePositionsTimer = null;
      unawaited(_sauvegarderCachePositions());
    });
  }

  Future<void> _sauvegarderCachePositions() async {
    try {
      await _stockage.ecrireJson('positions', positions.values.toList());
    } on PlatformException catch (erreur) {
      debugPrint(
        'Écriture du cache des positions impossible : ${erreur.message}',
      );
    } on MissingPluginException catch (erreur) {
      debugPrint(
        'Canal du cache des positions indisponible : ${erreur.message}',
      );
    } on ErreurApi catch (erreur) {
      debugPrint('Écriture du cache des positions impossible : $erreur');
    }
  }

  Future<void> synchroniserWidgetAlertes() async {
    if (!CanauxNatifs.disponible) return;
    await _chargerCachePositions();
    await AuthService.instance.synchroniserAuthentificationWidgetDepuisNatif();
    final auth = AuthService.instance;
    final jeton = auth.jeton;
    final jetonRenouvellement = auth.jetonRenouvellement;
    if (!auth.connecte || jeton == null || jetonRenouvellement == null) return;

    try {
      await CanauxNatifs.actualiserWidgetAlertes(
        nombreAlertes: compterAlertesActives(alertes),
        urlAlertes: auth.uriApi('/alertes?actives=true&limite=100').toString(),
        urlRenouvellement: auth.uriApi('/auth/renouveler').toString(),
        jeton: jeton,
        jetonRenouvellement: jetonRenouvellement,
      );
    } on PlatformException catch (erreur) {
      debugPrint(
        'Mise à jour du widget des alertes impossible : ${erreur.message}',
      );
    } on MissingPluginException catch (erreur) {
      debugPrint('Canal du widget indisponible : ${erreur.message}');
    }
  }

  void _surFermeture(WebSocketChannel canal) {
    if (!identical(_canal, canal)) return;
    _attenteEtatInitial?.cancel();
    _attenteEtatInitial = null;
    if (canal.closeCode == 4401) {
      _verificationSessionDemarree = false;
    }
    _canal = null;
    _ping?.cancel();
    _ping = null;
    if (connecte) {
      connecte = false;
      notifyListeners();
    }
    _planifierReconnexion();
  }

  void _planifierReconnexion() {
    if (_ferme || _suspendu || !AuthService.instance.connecte) return;
    _essais++;
    final attente = Duration(seconds: (_essais * 2).clamp(2, 30));
    _reconnexion?.cancel();
    _reconnexion = Timer(attente, () {
      _reconnexion = null;
      unawaited(_connecter());
    });
  }

  @override
  void dispose() {
    arreter();
    super.dispose();
  }
}
