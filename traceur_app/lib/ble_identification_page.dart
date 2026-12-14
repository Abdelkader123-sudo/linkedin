import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'animaux_api.dart';
import 'auth_service.dart';
import 'ble_service.dart';
import 'colliers_service.dart';

const Color _vert = Color(0xFF16845A);
const Color _vertFonce = Color(0xFF145A3A);
const Color _vertLumineux = Color(0xFF29B98A);
const Color _menthe = Color(0xFFE0F2E8);
const Color _fondChamp = Color(0xFFF4F8F5);
const Color _bordure = Color(0xFFE0EBE3);
const Color _encre = Color(0xFF244536);
const Color _secondaire = Color(0xFF718096);
const Color _rouge = Color(0xFFD94B50);
const Color _fondErreur = Color(0xFFFCE9ED);
const List<BoxShadow> _ombreCarte = [
  BoxShadow(color: Color(0x0F244536), blurRadius: 16, offset: Offset(0, 5)),
];

class IdentifierCollierPage extends StatefulWidget {
  const IdentifierCollierPage({
    super.key,
    required this.animalIds,
    required this.animalInfos,
  });

  final List<String> animalIds;
  final Map<String, InfoAnimal> animalInfos;

  @override
  State<IdentifierCollierPage> createState() => _IdentifierCollierPageState();
}

class _IdentifierCollierPageState extends State<IdentifierCollierPage> {
  final _formKey = GlobalKey<FormState>();
  final _numero = TextEditingController();
  final _ble = BleService();
  final _colliers = ColliersService();
  final _lissageRssi = LissageRssi();

  StreamSubscription<int>? _rssiSubscription;
  Timer? _timerScan;
  String? _nomCible;
  String? _erreur;
  int? _rssiMoyen;
  XFile? _photo;
  String? _animalChoisi;
  bool _scanEnCours = false;
  bool _nonDetecte = false;
  bool _bluetoothDesactive = false;
  bool _bluetoothDisponible = false;
  bool _traitementEnCours = false;
  bool _photoEnregistree = false;

  @override
  void initState() {
    super.initState();
    _rssiSubscription = _ble.rssiUpdates.listen(
      _recevoirRssi,
      onError: (Object erreur) {
        if (erreur is BleServiceException) {
          _afficherErreur(erreur);
        } else if (mounted) {
          setState(() {
            _scanEnCours = false;
            _erreur = erreur.toString();
          });
        }
      },
    );
  }

  @override
  void dispose() {
    _timerScan?.cancel();
    unawaited(_rssiSubscription?.cancel());
    unawaited(
      _ble.dispose().catchError((Object erreur, StackTrace trace) {
        debugPrint('Arrêt du scan BLE impossible : $erreur');
      }),
    );
    _numero.dispose();
    super.dispose();
  }

  void _recevoirRssi(int valeur) {
    if (!mounted) return;
    setState(() {
      _rssiMoyen = _lissageRssi.ajouter(valeur);
      _nonDetecte = false;
      _bluetoothDisponible = true;
    });
  }

  Future<void> _lancerScan() async {
    if (!_formKey.currentState!.validate() || _traitementEnCours) return;
    final numero = int.parse(_numero.text);
    final cible = BleService.nomCollier(numero);
    _timerScan?.cancel();
    _lissageRssi.reinitialiser();
    setState(() {
      _nomCible = cible;
      _rssiMoyen = null;
      _erreur = null;
      _bluetoothDesactive = false;
      _bluetoothDisponible = false;
      _nonDetecte = false;
      _scanEnCours = true;
      _photo = null;
      _animalChoisi = null;
      _photoEnregistree = false;
    });

    try {
      await _ble.startScan(cible);
      if (!mounted) return;
      setState(() => _bluetoothDisponible = true);
      _timerScan = Timer(BleService.dureeMaxScan, _finirScan);
    } on BleServiceException catch (erreur) {
      _afficherErreur(erreur);
    } catch (erreur) {
      if (!mounted) return;
      setState(() {
        _scanEnCours = false;
        _erreur =
            '${AppLocalizations.of(context)!.identifyCollarScanError} $erreur';
      });
    }
  }

  void _finirScan() {
    if (!mounted) return;
    setState(() {
      _scanEnCours = false;
      _nonDetecte = _rssiMoyen == null;
    });
    unawaited(
      _ble.stopScan().catchError((Object erreur, StackTrace trace) {
        debugPrint('Arrêt du scan BLE impossible : $erreur');
      }),
    );
  }

  void _afficherErreur(BleServiceException erreur) {
    if (!mounted) return;
    final loc = AppLocalizations.of(context)!;
    setState(() {
      _scanEnCours = false;
      _timerScan?.cancel();
      _bluetoothDesactive =
          erreur.failure == BleServiceFailure.bluetoothOff ||
          erreur.failure == BleServiceFailure.bluetoothEnableFailed;
      _bluetoothDisponible = false;
      _erreur = switch (erreur.failure) {
        BleServiceFailure.unsupported => loc.identifyCollarUnsupported,
        BleServiceFailure.permissionDenied =>
          loc.identifyCollarPermissionDenied,
        BleServiceFailure.permissionPermanentlyDenied =>
          loc.identifyCollarPermissionSettings,
        BleServiceFailure.bluetoothOff => loc.identifyCollarBluetoothOff,
        BleServiceFailure.bluetoothEnableFailed =>
          loc.identifyCollarBluetoothEnableFailed,
        BleServiceFailure.scanFailed =>
          '${loc.identifyCollarScanError}${erreur.details == null ? '' : ' ${erreur.details}'}',
      };
    });
  }

  Future<void> _activerBluetooth() async {
    setState(() {
      _erreur = null;
      _traitementEnCours = true;
    });
    try {
      await _ble.enableBluetooth();
      if (!mounted) return;
      setState(() => _traitementEnCours = false);
      await _lancerScan();
    } on BleServiceException catch (erreur) {
      _afficherErreur(erreur);
      if (mounted) setState(() => _traitementEnCours = false);
    } finally {
      if (mounted && _traitementEnCours) {
        setState(() => _traitementEnCours = false);
      }
    }
  }

  Future<String?> _choisirAnimal() {
    final loc = AppLocalizations.of(context)!;
    if (widget.animalIds.isEmpty) {
      _afficherMessage(loc.identifyCollarNoAnimals);
      return Future.value(null);
    }
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(loc.identifyCollarChooseAnimal),
        content: SizedBox(
          width: 420,
          height: 320,
          child: ListView.builder(
            itemCount: widget.animalIds.length,
            itemBuilder: (context, index) {
              final id = widget.animalIds[index];
              return ListTile(
                leading: const Icon(Icons.pets_outlined),
                title: Text(id),
                onTap: () => Navigator.pop(context, id),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmerCorrespondance() async {
    if (_traitementEnCours || _nomCible == null) return;
    final loc = AppLocalizations.of(context)!;
    if (widget.animalIds.isEmpty) {
      _afficherMessage(loc.identifyCollarNoAnimals);
      return;
    }
    setState(() {
      _traitementEnCours = true;
      _scanEnCours = false;
    });
    _timerScan?.cancel();
    try {
      await _ble.stopScan();
      if (!mounted) return;

      _photo ??= await AnimauxApi.choisirPhoto(source: ImageSource.camera);
      if (!mounted || _photo == null) return;

      _animalChoisi ??= await _choisirAnimal();
      if (!mounted || _animalChoisi == null) return;
      await _enregistrerPhotoEtAssocier();
    } on PlatformException catch (erreur) {
      _afficherErreurTexte(
        '${loc.animalPhotoUpdateFailed} ${erreur.message ?? ''}',
      );
    } catch (erreur) {
      _afficherErreurTexte('${loc.animalPhotoUpdateFailed} $erreur');
    } finally {
      if (mounted) setState(() => _traitementEnCours = false);
    }
  }

  Future<void> _enregistrerPhotoEtAssocier() async {
    final loc = AppLocalizations.of(context)!;
    final animalId = _animalChoisi!;
    if (!_photoEnregistree) {
      try {
        await AnimauxApi.enregistrerPhoto(
          animalId,
          _photo!,
          infoActuelle: widget.animalInfos[animalId] ?? const InfoAnimal(),
        );
        _photoEnregistree = true;
      } on RoutePhotoAnimalAbsente {
        _afficherErreurTexte(loc.animalPhotoBackendNeedsUpdate);
        return;
      } catch (erreur) {
        _afficherErreurTexte('${loc.animalPhotoUpdateFailed} $erreur');
        return;
      }
    }

    try {
      await _colliers.affecter(_nomCible!, animalId);
    } on ErreurApi catch (erreur) {
      _afficherErreurTexte(
        '${loc.identifyCollarAssociationFailed} ${erreur.message}',
      );
      return;
    } on FormatException catch (erreur) {
      _afficherErreurTexte(
        '${loc.identifyCollarAssociationFailed} ${erreur.message}',
      );
      return;
    } catch (erreur) {
      _afficherErreurTexte('${loc.identifyCollarAssociationFailed} $erreur');
      return;
    }
    if (!mounted) return;
    Navigator.pop(context, animalId);
  }

  Future<void> _ouvrirReglages() async {
    final loc = AppLocalizations.of(context)!;
    final ouvert = await openAppSettings();
    if (!ouvert && mounted) {
      _afficherErreurTexte(loc.identifyCollarSettingsFailed);
    }
  }

  void _afficherErreurTexte(String message) {
    if (mounted) setState(() => _erreur = message);
  }

  void _afficherMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Color _couleurSignal() {
    final rssi = _rssiMoyen!;
    if (rssi > -60) return _vert;
    if (rssi >= -75) return _vertLumineux;
    return _secondaire;
  }

  String _texteProximite(AppLocalizations loc) {
    final rssi = _rssiMoyen!;
    if (rssi > -60) return loc.identifyCollarVeryClose;
    if (rssi >= -75) return loc.identifyCollarClose;
    return loc.identifyCollarFar;
  }

  // ---- En-tête : retour, titre, icône Bluetooth ----------------------------
  Widget _entete(AppLocalizations loc) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final couleurBluetooth = _bluetoothDesactive
        ? _rouge
        : _bluetoothDisponible
        ? _vert
        : _secondaire;
    final fondBluetooth = _bluetoothDesactive
        ? _fondErreur
        : _bluetoothDisponible
        ? _menthe
        : _fondChamp;
    final iconeBluetooth = _bluetoothDesactive
        ? Icons.bluetooth_disabled_rounded
        : _bluetoothDisponible
        ? Icons.bluetooth_rounded
        : Icons.bluetooth_searching_rounded;
    final infoBluetooth = _bluetoothDesactive
        ? loc.identifyCollarBluetoothOff
        : _bluetoothDisponible
        ? loc.identifyCollarIntroTitle
        : loc.identifyCollarBluetoothPending;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      child: Row(
        children: [
          Material(
            color: _menthe,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.of(context).maybePop(),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  rtl ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
                  color: _vert,
                  size: 22,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.identifyCollarTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _vertFonce,
                    fontSize: 20,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  loc.identifyCollarSubtitle,
                  style: const TextStyle(color: _secondaire, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Tooltip(
            message: infoBluetooth,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: fondBluetooth,
                shape: BoxShape.circle,
              ),
              child: Icon(iconeBluetooth, color: couleurBluetooth, size: 23),
            ),
          ),
        ],
      ),
    );
  }

  // ---- Carte d'information Bluetooth ---------------------------------------
  Widget _carteIntro(AppLocalizations loc) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _bordure),
        boxShadow: _ombreCarte,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: _menthe,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.bluetooth_searching_rounded,
              color: _vert,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.identifyCollarIntroTitle,
                  style: const TextStyle(
                    color: _vertFonce,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  loc.identifyCollarIntro,
                  style: const TextStyle(
                    color: _secondaire,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- Carte de saisie : numéro + bouton Rechercher -------------------------
  Widget _carteSaisie(AppLocalizations loc) {
    final desactive = _scanEnCours || _traitementEnCours;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _decorationCarte(),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _menthe,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.sensors_rounded,
                    color: _vert,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    loc.identifyCollarNumber,
                    style: const TextStyle(
                      color: _vertFonce,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _numero,
              enabled: !desactive,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.search,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              style: const TextStyle(
                color: _encre,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                hintText: loc.identifyCollarExample,
                hintStyle: const TextStyle(color: _secondaire, fontSize: 14),
                errorStyle: const TextStyle(color: _rouge, fontSize: 12),
                filled: true,
                fillColor: _fondChamp,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 15,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: _bordure),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: _bordure),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: _vert, width: 1.5),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: _rouge),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: _rouge, width: 1.5),
                ),
              ),
              validator: (value) {
                final numero = int.tryParse(value ?? '');
                return numero == null || numero < 0 || numero > 999
                    ? loc.identifyCollarInvalidNumber
                    : null;
              },
              onFieldSubmitted: (_) => _lancerScan(),
            ),
            const SizedBox(height: 16),
            _boutonVert(
              label: loc.identifyCollarSearch,
              icone: const Icon(Icons.search_rounded, size: 21),
              onPressed: desactive ? null : _lancerScan,
            ),
          ],
        ),
      ),
    );
  }

  /// Bouton principal réutilisé pour lancer la recherche et confirmer le résultat.
  Widget _boutonVert({
    required String label,
    required Widget icone,
    required VoidCallback? onPressed,
  }) {
    final actif = onPressed != null;
    return SizedBox(
      height: 56,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: _vert,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _vert.withValues(alpha: 0.45),
          disabledForegroundColor: Colors.white,
          elevation: actif ? 1 : 0,
          shadowColor: _vert.withValues(alpha: 0.18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icone,
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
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
    final loc = AppLocalizations.of(context)!;
    final detecte = _rssiMoyen != null;
    final signal = _rssiMoyen;
    final couleurSignal = detecte ? _couleurSignal() : _vert;
    final valeurSignal = signal == null
        ? 0.0
        : ((signal + 100) / 60).clamp(0.0, 1.0).toDouble();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                _entete(loc),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      _carteIntro(loc),
                      const SizedBox(height: 14),
                      _carteSaisie(loc),
                      if (_erreur != null)
                        _messageEtat(
                          icone: _bluetoothDesactive
                              ? Icons.bluetooth_disabled_rounded
                              : Icons.error_outline_rounded,
                          texte: _erreur!,
                          erreur: true,
                          action: _bluetoothDesactive
                              ? _activerBluetooth
                              : _erreur == loc.identifyCollarPermissionSettings
                              ? _ouvrirReglages
                              : null,
                          libelleAction: _bluetoothDesactive
                              ? loc.identifyCollarEnableBluetooth
                              : loc.identifyCollarOpenSettings,
                        ),
                      if (_scanEnCours && !detecte) _carteRechercheEnCours(loc),
                      if (_nonDetecte && !detecte)
                        _messageEtat(
                          icone: Icons.bluetooth_searching_rounded,
                          titre: loc.identifyCollarNotDetectedTitle,
                          texte: loc.identifyCollarNotDetected,
                          action: _lancerScan,
                          libelleAction: loc.identifyCollarRetry,
                        ),
                      if (detecte)
                        Container(
                          margin: const EdgeInsets.only(top: 14),
                          padding: const EdgeInsets.all(18),
                          decoration: _decorationCarte(),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: const BoxDecoration(
                                      color: _menthe,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.check_rounded,
                                      color: _vert,
                                      size: 23,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      loc.identifyCollarDetected(
                                        _nomCible ?? '',
                                      ),
                                      style: const TextStyle(
                                        color: _vertFonce,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Container(
                                width: 108,
                                height: 108,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: couleurSignal.withValues(alpha: 0.12),
                                  border: Border.all(
                                    color: couleurSignal.withValues(alpha: 0.4),
                                    width: 3,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.bluetooth_searching_rounded,
                                      color: couleurSignal,
                                      size: 32,
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      '$signal dBm',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: couleurSignal,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                _texteProximite(loc),
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: couleurSignal,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              const SizedBox(height: 14),
                              LinearProgressIndicator(
                                value: valeurSignal,
                                minHeight: 9,
                                borderRadius: BorderRadius.circular(8),
                                color: couleurSignal,
                                backgroundColor: _bordure,
                              ),
                              const SizedBox(height: 20),
                              _boutonVert(
                                label: _photoEnregistree
                                    ? loc.identifyCollarRetryAssociation
                                    : loc.identifyCollarConfirmAnimal,
                                icone: _traitementEnCours
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.camera_alt_rounded,
                                        color: Colors.white,
                                        size: 26,
                                      ),
                                onPressed: _traitementEnCours
                                    ? null
                                    : _confirmerCorrespondance,
                              ),
                            ],
                          ),
                        ),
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

  Widget _carteRechercheEnCours(AppLocalizations loc) => Container(
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.all(16),
    decoration: _decorationCarte(),
    child: Row(
      children: [
        const SizedBox(
          width: 30,
          height: 30,
          child: CircularProgressIndicator(strokeWidth: 3, color: _vert),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                loc.identifyCollarSearchInProgress,
                style: const TextStyle(
                  color: _vertFonce,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                loc.identifyCollarScanning(_nomCible ?? ''),
                style: const TextStyle(color: _encre, fontSize: 13),
              ),
              const SizedBox(height: 3),
              Text(
                loc.identifyCollarScanDuration,
                style: const TextStyle(
                  color: _secondaire,
                  fontSize: 12,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  BoxDecoration _decorationCarte() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: _bordure),
    boxShadow: _ombreCarte,
  );

  Widget _messageEtat({
    required IconData icone,
    required String texte,
    String? titre,
    bool erreur = false,
    VoidCallback? action,
    String? libelleAction,
  }) {
    final couleur = erreur ? _rouge : _vert;
    final fondIcone = erreur ? _fondErreur : _menthe;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: erreur ? _fondErreur : _bordure),
        boxShadow: _ombreCarte,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: fondIcone,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(icone, size: 22, color: couleur),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (titre != null) ...[
                      Text(
                        titre,
                        style: TextStyle(
                          color: erreur ? _rouge : _vertFonce,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      texte,
                      style: const TextStyle(
                        color: _encre,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (action != null && libelleAction != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: _traitementEnCours ? null : action,
                style: TextButton.styleFrom(foregroundColor: _vert),
                icon: Icon(
                  _bluetoothDesactive
                      ? Icons.bluetooth_searching_rounded
                      : Icons.arrow_forward_rounded,
                  size: 18,
                ),
                label: Text(libelleAction),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
