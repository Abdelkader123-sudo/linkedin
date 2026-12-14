import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'app_theme.dart';
import 'auth_service.dart';
import 'locale_controller.dart';
import 'native/canaux.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  FermePalette get _palette => FermePalette.of(context);
  bool get _modeSombre => Theme.of(context).brightness == Brightness.dark;
  Color get _vertForet =>
      _modeSombre ? _palette.primaryDark : const Color(0xFF145A3A);
  Color get _vertPrincipal =>
      _modeSombre ? _palette.primary : const Color(0xFF16845A);
  Color get _menthe =>
      _modeSombre ? _palette.surfaceSecondary : const Color(0xFFE0F2E8);
  Color get _fondChamp =>
      _modeSombre ? _palette.surfaceSecondary : const Color(0xFFF4F8F5);
  Color get _textePrincipal =>
      _modeSombre ? _palette.textPrimary : const Color(0xFF244536);
  Color get _texteSecondaire =>
      _modeSombre ? _palette.textSecondary : const Color(0xFF718096);
  Color get _orangeSurveillance =>
      _modeSombre ? _palette.warning : const Color(0xFFA8792E);
  Color get _fondOrange => _modeSombre
      ? _palette.warning.withValues(alpha: 0.14)
      : const Color(0xFFF8F0DF);
  Color get _rougeErreur =>
      _modeSombre ? _palette.error : const Color(0xFFD94B50);
  Color get _fondErreur => _modeSombre
      ? _palette.error.withValues(alpha: 0.14)
      : const Color(0xFFFCE9ED);
  Color get _bordure => _modeSombre ? _palette.border : const Color(0xFFE0EBE3);

  bool _chargement = true;
  bool _notificationsMessages = false;
  bool _surveillanceActive = false;
  bool _erreurSurveillance = false;
  bool _actionEnCours = false;
  int _dureeSurveillanceMinutes = 60;
  Timer? _timerEtatSurveillance;

  @override
  void initState() {
    super.initState();
    _chargerEtatNotifications();
    if (CanauxNatifs.disponible) {
      _timerEtatSurveillance = Timer.periodic(
        const Duration(minutes: 1),
        (_) => _actualiserEtatSurveillance(),
      );
    }
  }

  @override
  void dispose() {
    _timerEtatSurveillance?.cancel();
    super.dispose();
  }

  void _afficherMessage(String texte, {bool erreur = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: erreur ? _rougeErreur : _vertForet,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Row(
            children: [
              Icon(
                erreur ? Icons.error_outline : Icons.check_circle_outline,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(texte)),
            ],
          ),
        ),
      );
  }

  Future<void> _chargerEtatNotifications() async {
    try {
      if (!CanauxNatifs.disponible) return;
      final messages = await AuthService.instance
          .chargerEtatNotificationsMessages();
      final surveillance = await CanauxNatifs.surveillanceActive();
      if (mounted) {
        setState(() {
          _notificationsMessages = messages;
          _surveillanceActive = surveillance;
          _erreurSurveillance = false;
        });
      }
    } on PlatformException {
      if (mounted) {
        _definirErreurSurveillance();
        _afficherMessage(
          AppLocalizations.of(context)!.monitoringOperationError,
          erreur: true,
        );
      }
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _actualiserEtatSurveillance() async {
    try {
      final surveillance = await CanauxNatifs.surveillanceActive();
      if (mounted &&
          (surveillance != _surveillanceActive || _erreurSurveillance)) {
        setState(() {
          _surveillanceActive = surveillance;
          _erreurSurveillance = false;
        });
      }
    } on PlatformException catch (erreur) {
      _definirErreurSurveillance();
      debugPrint('État de surveillance indisponible : ${erreur.message}');
    }
  }

  void _definirErreurSurveillance() {
    if (mounted && !_erreurSurveillance) {
      setState(() => _erreurSurveillance = true);
    }
  }

  Future<void> _changerNotificationsMessages(bool actives) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _actionEnCours = true);
    try {
      if (actives) {
        await AuthService.instance.activerNotificationsMessages();
      } else {
        await AuthService.instance.desactiverNotificationsMessages();
      }
      if (mounted) {
        setState(() => _notificationsMessages = actives);
        _afficherMessage(
          actives
              ? loc.messagesNotificationsEnabled
              : loc.messagesNotificationsDisabled,
        );
      }
    } on ErreurApi catch (erreur) {
      _afficherMessage(erreur.message, erreur: true);
    } on PlatformException catch (erreur) {
      _afficherMessage(
        erreur.message ?? loc.monitoringOperationError,
        erreur: true,
      );
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  Future<void> _basculerSurveillance() async {
    final loc = AppLocalizations.of(context)!;
    setState(() {
      _actionEnCours = true;
      _erreurSurveillance = false;
    });
    try {
      if (_surveillanceActive) {
        await CanauxNatifs.arreterSurveillance();
        if (mounted) {
          setState(() {
            _surveillanceActive = false;
            _erreurSurveillance = false;
          });
        }
        return;
      }

      final autorise = await CanauxNatifs.demanderPermissionNotifications();
      if (!autorise) {
        _definirErreurSurveillance();
        _afficherMessage(loc.monitoringPermissionDenied, erreur: true);
        return;
      }
      final auth = AuthService.instance;
      await auth.verifierSessionPourSurveillance();
      final jeton = auth.jeton;
      final jetonRenouvellement = auth.jetonRenouvellement;
      if (jeton == null || jetonRenouvellement == null) {
        throw const ErreurApi('La session utilisateur est indisponible.');
      }
      await CanauxNatifs.demarrerSurveillance(
        urlAlertes: auth.uriApi('/alertes?actives=true&limite=100').toString(),
        jeton: jeton,
        urlRenouvellement: auth.uriApi('/auth/renouveler').toString(),
        jetonRenouvellement: jetonRenouvellement,
        dureeSecondes: _dureeSurveillanceMinutes * 60,
        titreNotification: loc.monitoringActive,
        texteNotification: loc.monitoringRunningDescription,
      );
      if (mounted) {
        setState(() {
          _surveillanceActive = true;
          _erreurSurveillance = false;
        });
      }
    } on ErreurApi catch (erreur) {
      _definirErreurSurveillance();
      _afficherMessage(erreur.message, erreur: true);
    } on PlatformException catch (erreur) {
      _definirErreurSurveillance();
      _afficherMessage(
        erreur.message ?? loc.monitoringOperationError,
        erreur: true,
      );
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  String _libelleDuree(int minutes, AppLocalizations loc) {
    if (minutes < 60) return loc.notificationDurationMinutes(minutes);
    return loc.notificationDurationHours(minutes ~/ 60);
  }

  Widget _construireBadgeSurveillance(AppLocalizations loc) {
    final bool chargement;
    final Color couleur;
    final Color fond;
    final IconData icone;
    final String libelle;

    if (_chargement) {
      chargement = true;
      couleur = _texteSecondaire;
      fond = _fondChamp;
      icone = Icons.hourglass_top_rounded;
      libelle = loc.monitoringStatusLoading;
    } else if (_erreurSurveillance) {
      chargement = false;
      couleur = _rougeErreur;
      fond = _fondErreur;
      icone = Icons.error_outline_rounded;
      libelle = loc.monitoringStatusError;
    } else if (_surveillanceActive) {
      chargement = false;
      couleur = _vertPrincipal;
      fond = _menthe;
      icone = Icons.check_circle_outline_rounded;
      libelle = loc.monitoringStatusActive;
    } else {
      chargement = false;
      couleur = _orangeSurveillance;
      fond = _fondOrange;
      icone = Icons.pause_circle_outline_rounded;
      libelle = loc.monitoringStatusInactive;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (chargement)
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: couleur),
            )
          else
            Icon(icone, size: 15, color: couleur),
          const SizedBox(width: 6),
          Text(
            libelle,
            maxLines: 1,
            style: TextStyle(
              color: couleur,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _construireCarteSurveillance(AppLocalizations loc) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _bordure),
        boxShadow: const [
          BoxShadow(
            color: Color(0x090D2B1D),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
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
                  color: _menthe,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.radar_rounded,
                  color: _vertPrincipal,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.herdMonitoring,
                        style: TextStyle(
                          color: _vertForet,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        loc.notificationsDescription,
                        style: TextStyle(
                          color: _texteSecondaire,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _construireBadgeSurveillance(loc),
            ],
          ),
          const SizedBox(height: 18),
          Divider(height: 1, color: _bordure),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  loc.monitoringDurationLabel,
                  style: TextStyle(
                    color: _textePrincipal,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: _fondChamp,
                  border: Border.all(color: _bordure),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _dureeSurveillanceMinutes,
                    isDense: true,
                    icon: Icon(
                      Icons.expand_more_rounded,
                      color: _vertPrincipal,
                    ),
                    style: TextStyle(
                      color: _textePrincipal,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    onChanged: _actionEnCours || _surveillanceActive
                        ? null
                        : (valeur) {
                            if (valeur != null) {
                              setState(
                                () => _dureeSurveillanceMinutes = valeur,
                              );
                            }
                          },
                    items: [
                      for (final minutes in [30, 60, 120, 240, 360])
                        DropdownMenuItem(
                          value: minutes,
                          child: Text(_libelleDuree(minutes, loc)),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton.icon(
              onPressed: _chargement || _actionEnCours
                  ? null
                  : _basculerSurveillance,
              style: FilledButton.styleFrom(
                backgroundColor: _surveillanceActive
                    ? _orangeSurveillance
                    : _vertPrincipal,
                foregroundColor: _modeSombre
                    ? _palette.background
                    : Colors.white,
                disabledBackgroundColor: const Color(0xFFB7C8BE),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: _actionEnCours
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _modeSombre ? _palette.background : Colors.white,
                      ),
                    )
                  : Icon(
                      _surveillanceActive
                          ? Icons.stop_rounded
                          : Icons.play_arrow_rounded,
                    ),
              label: Text(
                _surveillanceActive ? loc.monitoringStop : loc.monitoringStart,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _construireCarteNotificationsMessages(AppLocalizations loc) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _bordure),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _menthe,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.mark_chat_unread_outlined,
              color: _vertPrincipal,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.messagesNotifications,
                    style: TextStyle(
                      color: _vertForet,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    loc.messagesNotificationsDescription,
                    style: TextStyle(
                      color: _texteSecondaire,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          Switch(
            value: _notificationsMessages,
            activeThumbColor: Colors.white,
            activeTrackColor: _vertPrincipal,
            inactiveTrackColor: _bordure,
            onChanged: _chargement || _actionEnCours
                ? null
                : _changerNotificationsMessages,
          ),
        ],
      ),
    );
  }

  Widget _boutonLangue(AppLocalizations loc) {
    final estArabe = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0x24FFFFFF),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0x24FFFFFF)),
      ),
      child: IconButton(
        tooltip: loc.languageSelection,
        onPressed: () => appLocaleController.changer(estArabe ? 'fr' : 'ar'),
        color: Colors.white,
        iconSize: 22,
        icon: const Icon(Icons.language_rounded),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: _vertForet,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loc.notificationsControlCenter,
                            style: const TextStyle(
                              color: Color(0xBFFFFFFF),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            loc.notificationsTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            loc.notificationsSubtitle,
                            style: const TextStyle(
                              color: Color(0xD9FFFFFF),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    _boutonLangue(loc),
                    const SizedBox(width: 8),
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: const Color(0x24FFFFFF),
                        borderRadius: BorderRadius.circular(17),
                        border: Border.all(color: const Color(0x24FFFFFF)),
                      ),
                      child: const Icon(
                        Icons.notifications_active_outlined,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                    children: [
                      _construireCarteSurveillance(loc),
                      const SizedBox(height: 16),
                      _construireCarteNotificationsMessages(loc),
                    ],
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
