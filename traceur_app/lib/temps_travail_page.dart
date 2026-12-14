import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:traceur_app/l10n/app_localizations.dart';

import 'app_theme.dart';
import 'auth_service.dart';
import 'presence_travail_service.dart';
import 'temps_travail_service.dart';
import 'user_avatar.dart';
import 'ws_service.dart';

const _surfaceTableauTravail = Color(0xFFFFFFFF);
const _mentheTravail = Color(0xFFE0F2E8);
const _vertPrincipalTravail = Color(0xFF16845A);
const _vertForetTravail = Color(0xFF145A3A);
const _vertSombreTableauTravail = Color(0xFF103D2B);
const _texteTableauTravail = Color(0xFF244536);
const _secondaireTableauTravail = Color(0xFF718096);
const _bordureTableauTravail = Color(0xFFE2EBE5);
const _erreurTableauTravail = Color(0xFFD94B50);
const _fondErreurTableauTravail = Color(0xFFFCE8E8);
const _orangeTableauTravail = Color(0xFF9A5A10);
const _orangeDouxTravail = Color(0xFFFFF3E0);
const _adminVertFrais = Color(0xFF32B98A);
const _adminVertEmerald = Color(0xFF16845A);
const _adminVertForet = Color(0xFF124B35);
const _adminVertFonce = Color(0xFF193D2E);
const _adminVertSauge = Color(0xFFDCECE2);
const _adminVertPale = Color(0xFFF0F7F2);
const _adminBlanc = Color(0xFFFFFFFF);
const _adminGrisSauge = Color(0xFF738278);
const _adminBordure = Color(0xFFE2EAE3);
const _adminTexteIndicatif = Color(0xFF8A968D);

Color _couleurTheme(BuildContext context, Color clair, Color sombre) =>
    Theme.of(context).brightness == Brightness.dark ? sombre : clair;

SnackBar _snackBarAdmin(String message, {bool erreur = false}) => SnackBar(
  backgroundColor: erreur ? _fondErreurTableauTravail : _adminVertForet,
  content: Text(
    message,
    style: TextStyle(color: erreur ? _erreurTableauTravail : Colors.white),
  ),
);

String _dureeTravail(int secondes, AppLocalizations loc) {
  final heures = secondes ~/ 3600;
  final minutes = (secondes % 3600) ~/ 60;
  return '$heures${loc.workHours} $minutes${loc.workMinutes}';
}

String _texteErreurPresence(
  PresenceTravailErreur erreur,
  AppLocalizations loc,
) => switch (erreur) {
  PresenceTravailErreur.androidRequis => loc.workPresenceAndroidOnly,
  PresenceTravailErreur.permissionLocalisation => loc.workPresencePermission,
  PresenceTravailErreur.permissionArrierePlan =>
    loc.workPresenceBackgroundPermission,
  PresenceTravailErreur.positionImprecise => loc.workPresenceLocationImprecise,
  PresenceTravailErreur.positionIndisponible =>
    loc.workPresenceLocationUnavailable,
  PresenceTravailErreur.gpsDesactive => loc.workPresenceLocationUnavailable,
  PresenceTravailErreur.serviceIndisponible =>
    loc.workPresenceServiceUnavailable,
};

class _BoutonPilule extends StatelessWidget {
  const _BoutonPilule({
    required this.icone,
    required this.libelle,
    required this.onPressed,
    this.plein = true,
  });

  final IconData icone;
  final String libelle;
  final VoidCallback? onPressed;
  final bool plein;

  @override
  Widget build(BuildContext context) {
    final palette = FermePalette.of(context);
    final actif = onPressed != null;
    final primaire = plein && actif;
    final couleurTexte = primaire
        ? _couleurTheme(context, Colors.white, palette.background)
        : _couleurTheme(
            context,
            _vertSombreTableauTravail,
            palette.textPrimary,
          ).withValues(alpha: actif ? 1 : 0.55);
    final decoration = BoxDecoration(
      color: primaire
          ? null
          : _couleurTheme(
              context,
              _mentheTravail,
              palette.surfaceSecondary,
            ).withValues(alpha: actif ? 1 : 0.6),
      gradient: primaire
          ? LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                _couleurTheme(context, _vertPrincipalTravail, palette.primary),
                _couleurTheme(context, _vertForetTravail, palette.primaryDark),
              ],
            )
          : null,
      borderRadius: BorderRadius.circular(17),
      boxShadow: primaire
          ? [
              BoxShadow(
                color: _vertPrincipalTravail.withValues(alpha: 0.18),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ]
          : const [],
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      height: 54,
      decoration: decoration,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(17),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icone, color: couleurTexte, size: 23),
                const SizedBox(width: 9),
                Flexible(
                  child: Text(
                    libelle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: couleurTexte,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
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

class TempsTravailPage extends StatefulWidget {
  const TempsTravailPage({super.key, this.demandeLocalisationId});

  final String? demandeLocalisationId;

  @override
  State<TempsTravailPage> createState() => _TempsTravailPageState();
}

class _TempsTravailPageState extends State<TempsTravailPage>
    with WidgetsBindingObserver {
  final _service = TempsTravailService.instance;
  bool _chargement = true;
  bool _actionEnCours = false;
  bool _suiviPresenceActif = false;
  bool _demandeLocalisationEnCours = false;
  bool _demandeLocalisationTraitee = false;
  bool _gpsDesactive = false;
  String? _erreur;
  String? _erreurPresence;
  String? _erreurDemandeLocalisation;
  Timer? _actualisationHorloge;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _charger();
    _actualisationHorloge = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _actualisationHorloge?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _service.etat.journeeActive != null) {
      unawaited(_demarrerSuiviPresence());
    }
  }

  Future<void> _ouvrirReglagesLocalisation() async {
    try {
      await PresenceTravailService.instance.ouvrirReglagesLocalisation();
    } on PresenceTravailException catch (erreur) {
      if (mounted) {
        setState(
          () => _erreurDemandeLocalisation = _texteErreurPresence(
            erreur.erreur,
            AppLocalizations.of(context)!,
          ),
        );
      }
    }
  }

  Future<void> _charger() async {
    if (mounted) {
      setState(() {
        _chargement = true;
        _erreur = null;
      });
    }
    try {
      await _service.charger();
      if (_service.etat.journeeActive == null) {
        await PresenceTravailService.instance.arreterSuivi();
        _suiviPresenceActif = false;
        _erreurPresence = null;
      } else {
        await _demarrerSuiviPresence();
      }
    } on ErreurApi catch (erreur) {
      if (mounted) setState(() => _erreur = erreur.message);
    } on FormatException catch (erreur) {
      if (mounted) setState(() => _erreur = erreur.message);
    } on PresenceTravailException catch (erreur) {
      if (mounted) {
        setState(
          () => _erreurPresence = _texteErreurPresence(
            erreur.erreur,
            AppLocalizations.of(context)!,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _demarrerSuiviPresence() async {
    final journeeId = _service.etat.journeeActive?.id;
    if (journeeId == null) return;
    try {
      if (!await PresenceTravailService.instance.suiviActif()) {
        await PresenceTravailService.instance.demarrerSuivi(journeeId);
      }
      if (mounted) {
        setState(() {
          _suiviPresenceActif = true;
          _erreurPresence = null;
        });
      }
    } on PresenceTravailException catch (erreur) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context)!;
      setState(() {
        _suiviPresenceActif = false;
        _erreurPresence = _texteErreurPresence(erreur.erreur, loc);
      });
    } on ErreurApi catch (erreur) {
      if (mounted) {
        setState(() {
          _suiviPresenceActif = false;
          _erreurPresence = erreur.message;
        });
      }
    }
  }

  Future<void> _demarrerJournee() async {
    await _service.debuterJournee();
    await _demarrerSuiviPresence();
  }

  Future<void> _terminerJournee() async {
    await PresenceTravailService.instance.arreterSuivi();
    await _service.terminerJournee();
    if (mounted) {
      setState(() {
        _suiviPresenceActif = false;
        _erreurPresence = null;
      });
    }
  }

  Future<void> _repondreDemandeLocalisation({required bool accepter}) async {
    final demandeId = widget.demandeLocalisationId;
    if (demandeId == null || _demandeLocalisationEnCours) return;
    setState(() {
      _demandeLocalisationEnCours = true;
      _erreurDemandeLocalisation = null;
      _gpsDesactive = false;
    });
    try {
      if (accepter) {
        final position = await PresenceTravailService.instance
            .obtenirPositionActuelle();
        await PresenceTravailService.instance.envoyerPositionDemandee(
          demandeId,
          position,
        );
      } else {
        await PresenceTravailService.instance.refuserDemandePosition(demandeId);
      }
      if (!mounted) return;
      setState(() => _demandeLocalisationTraitee = true);
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accepter
                ? loc.workPresenceRequestSent
                : loc.workPresenceRequestDeclined,
          ),
        ),
      );
    } on PresenceTravailException catch (erreur) {
      if (mounted) {
        setState(() {
          _erreurDemandeLocalisation = _texteErreurPresence(
            erreur.erreur,
            AppLocalizations.of(context)!,
          );
          _gpsDesactive = erreur.erreur == PresenceTravailErreur.gpsDesactive;
        });
      }
    } on ErreurApi catch (erreur) {
      if (mounted) {
        setState(() => _erreurDemandeLocalisation = erreur.message);
      }
    } on FormatException catch (erreur) {
      if (mounted) {
        setState(() => _erreurDemandeLocalisation = erreur.message);
      }
    } finally {
      if (mounted) setState(() => _demandeLocalisationEnCours = false);
    }
  }

  Future<void> _demarrerTache() async {
    final loc = AppLocalizations.of(context)!;
    final nom = await showDialog<String>(
      context: context,
      builder: (_) => _DialogueSaisieTache(loc: loc),
    );
    if (nom == null || nom.trim().isEmpty || !mounted) return;
    await _executer(() => _service.debuterTache(nom), loc.workTaskStarted);
  }

  Future<void> _executer(
    Future<void> Function() action,
    String messageSucces,
  ) async {
    if (_actionEnCours) return;
    setState(() {
      _actionEnCours = true;
      _erreur = null;
    });
    try {
      await action();
      if (!mounted) return;
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _service.nombreEnAttente > 0
                ? loc.workEventSavedOffline
                : messageSucces,
          ),
        ),
      );
    } on ErreurApi catch (erreur) {
      if (!mounted) return;
      setState(() => _erreur = erreur.message);
    } on FormatException catch (erreur) {
      if (!mounted) return;
      setState(() => _erreur = erreur.message);
    } on PresenceTravailException catch (erreur) {
      if (!mounted) return;
      setState(
        () => _erreur = _texteErreurPresence(
          erreur.erreur,
          AppLocalizations.of(context)!,
        ),
      );
    } on StateError catch (erreur) {
      if (!mounted) return;
      setState(() => _erreur = erreur.message);
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final palette = FermePalette.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: _couleurTheme(
          context,
          _texteTableauTravail,
          palette.textPrimary,
        ),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 82,
        automaticallyImplyLeading: false,
        title: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              loc.workTimeTitle,
              maxLines: 2,
              softWrap: true,
              style: TextStyle(
                color: _couleurTheme(
                  context,
                  _vertForetTravail,
                  palette.textPrimary,
                ),
                fontSize: 17,
                height: 1.15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              loc.workTimeSubtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _couleurTheme(
                  context,
                  _secondaireTableauTravail,
                  palette.textSecondary,
                ),
                fontSize: 11,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: _service,
        builder: (context, _) => RefreshIndicator(
          color: _couleurTheme(context, _vertPrincipalTravail, palette.primary),
          onRefresh: _charger,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              if (widget.demandeLocalisationId != null &&
                  !_demandeLocalisationTraitee) ...[
                _CarteDemandeLocalisation(
                  enCours: _demandeLocalisationEnCours,
                  gpsDesactive: _gpsDesactive,
                  erreur: _erreurDemandeLocalisation,
                  onAccepter: () =>
                      _repondreDemandeLocalisation(accepter: true),
                  onRefuser: () =>
                      _repondreDemandeLocalisation(accepter: false),
                  onOuvrirReglages: _ouvrirReglagesLocalisation,
                ),
                const SizedBox(height: 12),
              ],
              if (_service.horsLigne || _service.nombreEnAttente > 0)
                _BanniereTemps(
                  icone: _service.horsLigne
                      ? Icons.cloud_off_outlined
                      : Icons.cloud_upload_outlined,
                  texte: _service.nombreEnAttente > 0
                      ? loc.workPending(_service.nombreEnAttente)
                      : loc.workOffline,
                  detail: _service.horsLigne && _service.nombreEnAttente > 0
                      ? loc.workOffline
                      : null,
                  horsLigne: _service.horsLigne,
                ),
              if (_erreur != null) ...[
                const SizedBox(height: 10),
                _BanniereTemps(
                  icone: Icons.error_outline_rounded,
                  texte: _erreur!,
                  erreur: true,
                ),
              ],
              const SizedBox(height: 12),
              if (_chargement)
                Padding(
                  padding: const EdgeInsets.all(36),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: _couleurTheme(
                        context,
                        _vertPrincipalTravail,
                        palette.primary,
                      ),
                    ),
                  ),
                )
              else ...[
                _CarteJournee(
                  etat: _service.etat,
                  actionEnCours: _actionEnCours,
                  onDemarrer: () =>
                      _executer(_demarrerJournee, loc.workDayStarted),
                  onTerminer: () =>
                      _executer(_terminerJournee, loc.workDayFinished),
                ),
                if (_service.etat.journeeActive != null) ...[
                  const SizedBox(height: 12),
                  _CarteSuiviPresence(
                    actif: _suiviPresenceActif,
                    erreur: _erreurPresence,
                    onReprendre: _actionEnCours ? null : _demarrerSuiviPresence,
                  ),
                ],
                const SizedBox(height: 12),
                _CarteTaches(
                  etat: _service.etat,
                  actionEnCours: _actionEnCours,
                  onDemarrer: _demarrerTache,
                  onTerminer: () =>
                      _executer(_service.terminerTache, loc.workTaskFinished),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogueSaisieTache extends StatefulWidget {
  const _DialogueSaisieTache({required this.loc});

  final AppLocalizations loc;

  @override
  State<_DialogueSaisieTache> createState() => _DialogueSaisieTacheState();
}

class _DialogueSaisieTacheState extends State<_DialogueSaisieTache> {
  final _controleur = TextEditingController();

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  void _valider() {
    Navigator.of(context).pop(_controleur.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final loc = widget.loc;
    return AlertDialog(
      title: Text(loc.workTaskName),
      content: TextField(
        controller: _controleur,
        autofocus: true,
        maxLength: 100,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: loc.workTaskHint,
          border: const OutlineInputBorder(),
        ),
        onSubmitted: (_) => _valider(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.cancel),
        ),
        FilledButton(onPressed: _valider, child: Text(loc.workStartTask)),
      ],
    );
  }
}

class _CarteJournee extends StatelessWidget {
  const _CarteJournee({
    required this.etat,
    required this.actionEnCours,
    required this.onDemarrer,
    required this.onTerminer,
  });

  final TravailEtat etat;
  final bool actionEnCours;
  final VoidCallback onDemarrer;
  final VoidCallback onTerminer;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final palette = FermePalette.of(context);
    final journee = etat.journeeActive;
    final maintenant = DateTime.now();
    final dureeActive = journee == null
        ? 0
        : maintenant.difference(journee.debut.toLocal()).inSeconds;
    final totalTermine = etat.journeesDuJour.fold<int>(
      0,
      (total, entree) => total + entree.dureeSecondes,
    );
    final dureeAffichee = totalTermine + dureeActive;

    return _CarteTemps(
      icone: Icons.event_available,
      pastille: true,
      titre: loc.workDay,
      tableau: true,
      sousTitre: journee == null
          ? loc.workDayNotStarted
          : '${loc.workDayActiveSince} '
                '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(journee.debut.toLocal()))}',
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.schedule_rounded,
                color: _couleurTheme(
                  context,
                  _vertPrincipalTravail,
                  palette.primary,
                ),
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    _dureeTravail(dureeAffichee, loc),
                    maxLines: 1,
                    style: TextStyle(
                      color: _couleurTheme(
                        context,
                        _vertSombreTableauTravail,
                        palette.textPrimary,
                      ),
                      fontSize: 37,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          journee == null
              ? _BoutonPilule(
                  icone: Icons.play_arrow_rounded,
                  libelle: loc.workStartDay,
                  onPressed: actionEnCours ? null : onDemarrer,
                )
              : _BoutonPilule(
                  icone: Icons.stop_rounded,
                  libelle: loc.workFinishDay,
                  plein: false,
                  onPressed: actionEnCours ? null : onTerminer,
                ),
        ],
      ),
    );
  }
}

class _CarteTaches extends StatelessWidget {
  const _CarteTaches({
    required this.etat,
    required this.actionEnCours,
    required this.onDemarrer,
    required this.onTerminer,
  });

  final TravailEtat etat;
  final bool actionEnCours;
  final VoidCallback onDemarrer;
  final VoidCallback onTerminer;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final palette = FermePalette.of(context);
    final tache = etat.tacheActive;
    final journee = etat.journeeActive;
    final maintenant = DateTime.now();
    final taches = [...etat.tachesDuJour]
      ..sort((a, b) => b.debut.compareTo(a.debut));

    return _CarteTemps(
      icone: Icons.check_circle_outline_rounded,
      titre: loc.workTasks,
      tableau: true,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tache != null) ...[
            Text(
              tache.nom,
              style: TextStyle(
                color: _couleurTheme(
                  context,
                  _texteTableauTravail,
                  palette.textPrimary,
                ),
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${loc.workTaskActiveSince} '
              '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(tache.debut.toLocal()))}',
              style: TextStyle(
                color: _couleurTheme(
                  context,
                  _secondaireTableauTravail,
                  palette.textSecondary,
                ),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _dureeTravail(
                maintenant.difference(tache.debut.toLocal()).inSeconds,
                loc,
              ),
              style: TextStyle(
                color: _couleurTheme(
                  context,
                  _vertPrincipalTravail,
                  palette.primary,
                ),
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            _BoutonPilule(
              icone: Icons.stop_rounded,
              libelle: loc.workFinishTask,
              plein: false,
              onPressed: actionEnCours ? null : onTerminer,
            ),
          ] else ...[
            Text(
              journee == null ? loc.workStartDayFirst : loc.workNoActiveTask,
              style: TextStyle(
                color: _couleurTheme(
                  context,
                  _secondaireTableauTravail,
                  palette.textSecondary,
                ),
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            _BoutonPilule(
              icone: Icons.play_arrow_rounded,
              libelle: loc.workStartTask,
              plein: false,
              onPressed: journee == null || actionEnCours ? null : onDemarrer,
            ),
          ],
          if (taches.isNotEmpty) ...[
            const Divider(height: 28),
            Text(
              loc.workTasksToday,
              style: TextStyle(
                color: _couleurTheme(
                  context,
                  _texteTableauTravail,
                  palette.textPrimary,
                ),
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            for (final terminee in taches)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      color: _couleurTheme(
                        context,
                        _vertPrincipalTravail,
                        palette.primary,
                      ),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        terminee.nom,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      _dureeTravail(terminee.dureeSecondes, loc),
                      style: TextStyle(
                        color: _couleurTheme(
                          context,
                          _secondaireTableauTravail,
                          palette.textSecondary,
                        ),
                        fontSize: 13,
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

class _CarteTemps extends StatelessWidget {
  const _CarteTemps({
    required this.icone,
    required this.titre,
    required this.enfant,
    this.sousTitre,
    this.pastille = false,
    this.tableau = false,
  });

  final IconData icone;
  final String titre;
  final Widget enfant;
  final String? sousTitre;
  final bool pastille;
  final bool tableau;

  @override
  Widget build(BuildContext context) {
    final palette = FermePalette.of(context);
    if (tableau) {
      return Container(
        decoration: BoxDecoration(
          color: _couleurTheme(
            context,
            _surfaceTableauTravail,
            palette.surface,
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: _couleurTheme(
              context,
              _bordureTableauTravail,
              palette.border,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: _couleurTheme(
                context,
                _vertSombreTableauTravail,
                palette.background,
              ).withValues(alpha: 0.045),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _couleurTheme(
                      context,
                      _mentheTravail,
                      palette.surfaceSecondary,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    icone,
                    color: _couleurTheme(
                      context,
                      _vertForetTravail,
                      palette.primaryDark,
                    ),
                    size: 23,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titre,
                        style: TextStyle(
                          color: _couleurTheme(
                            context,
                            _texteTableauTravail,
                            palette.textPrimary,
                          ),
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (sousTitre != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          sousTitre!,
                          style: TextStyle(
                            color: _couleurTheme(
                              context,
                              _secondaireTableauTravail,
                              palette.textSecondary,
                            ),
                            fontSize: 12,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            enfant,
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: _adminBlanc,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _adminBordure),
        boxShadow: [
          BoxShadow(
            color: _adminVertFonce.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _adminVertSauge,
                    borderRadius: BorderRadius.circular(pastille ? 24 : 14),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icone, color: _adminVertEmerald, size: 25),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titre,
                        style: const TextStyle(
                          color: _adminVertForet,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (sousTitre != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          sousTitre!,
                          style: const TextStyle(
                            color: _adminGrisSauge,
                            fontSize: 14,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            enfant,
          ],
        ),
      ),
    );
  }
}

class _BanniereTemps extends StatelessWidget {
  const _BanniereTemps({
    required this.icone,
    required this.texte,
    this.erreur = false,
    this.horsLigne = false,
    this.detail,
  });

  final IconData icone;
  final String texte;
  final bool erreur;
  final bool horsLigne;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final palette = FermePalette.of(context);
    final couleur = erreur
        ? _couleurTheme(context, _erreurTableauTravail, palette.error)
        : horsLigne
        ? _couleurTheme(context, _orangeTableauTravail, palette.warning)
        : _couleurTheme(context, _vertForetTravail, palette.primary);
    final fond = erreur
        ? _couleurTheme(
            context,
            _fondErreurTableauTravail,
            palette.error.withValues(alpha: 0.14),
          )
        : horsLigne
        ? _couleurTheme(
            context,
            _orangeDouxTravail,
            palette.warning.withValues(alpha: 0.14),
          )
        : _couleurTheme(context, _mentheTravail, palette.surfaceSecondary);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: couleur.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Icon(icone, color: couleur, size: 22),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  texte,
                  style: TextStyle(
                    color: couleur,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    detail!,
                    style: TextStyle(
                      color: couleur.withValues(alpha: 0.85),
                      fontSize: 11,
                      height: 1.25,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CarteDemandeLocalisation extends StatelessWidget {
  const _CarteDemandeLocalisation({
    required this.enCours,
    required this.gpsDesactive,
    required this.erreur,
    required this.onAccepter,
    required this.onRefuser,
    required this.onOuvrirReglages,
  });

  final bool enCours;
  final bool gpsDesactive;
  final String? erreur;
  final VoidCallback onAccepter;
  final VoidCallback onRefuser;
  final VoidCallback onOuvrirReglages;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return _CarteTemps(
      icone: Icons.location_on_outlined,
      titre: loc.workPresenceRequestTitle,
      tableau: true,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(loc.workPresenceRequestDescription),
          if (erreur != null) ...[
            const SizedBox(height: 8),
            Text(
              erreur!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (gpsDesactive) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: enCours ? null : onOuvrirReglages,
              style: OutlinedButton.styleFrom(
                foregroundColor: _vertForetTravail,
                side: const BorderSide(color: _bordureTableauTravail),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.settings_outlined),
              label: Text(loc.workPresenceOpenLocationSettings),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: enCours ? null : onAccepter,
              style: FilledButton.styleFrom(
                backgroundColor: _vertPrincipalTravail,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: enCours
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded),
              label: Text(loc.workPresenceRequestAccept),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: enCours ? null : onRefuser,
              child: Text(loc.workPresenceRequestDecline),
            ),
          ),
        ],
      ),
    );
  }
}

class _CarteSuiviPresence extends StatelessWidget {
  const _CarteSuiviPresence({
    required this.actif,
    required this.erreur,
    required this.onReprendre,
  });

  final bool actif;
  final String? erreur;
  final VoidCallback? onReprendre;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return _CarteTemps(
      icone: Icons.location_searching_rounded,
      titre: loc.workPresenceTitle,
      tableau: true,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (erreur != null)
            Text(
              erreur!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                height: 1.4,
              ),
            ),
          if (!actif) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onReprendre,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _vertForetTravail,
                  side: const BorderSide(color: _bordureTableauTravail),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(loc.workPresenceResumeTracking),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class TempsTravailAdminPage extends StatefulWidget {
  const TempsTravailAdminPage({super.key, required this.wsService});

  final WsService wsService;

  @override
  State<TempsTravailAdminPage> createState() => _TempsTravailAdminPageState();
}

class _TempsTravailAdminPageState extends State<TempsTravailAdminPage>
    with WidgetsBindingObserver {
  late Future<List<UtilisateurStatistiqueTravail>> _statistiques;
  late Future<EtatPresencesTravail> _presences;
  late final DateTime _fin;
  late final DateTime _debut;
  Timer? _actualisationPresences;
  bool _connexionEtaitActive = false;
  bool _actualisationRapide = false;
  Future<EtatPresencesTravail>? _requetePresencesEnCours;
  final Set<String> _demandesEnCours = {};
  final TextEditingController _rechercheController = TextEditingController();
  String _recherche = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connexionEtaitActive = widget.wsService.connecte;
    widget.wsService.addListener(_gererConnexionRetablie);
    final maintenant = DateTime.now();
    _fin = DateTime(maintenant.year, maintenant.month, maintenant.day);
    _debut = _fin.subtract(const Duration(days: 29));
    _statistiques = _charger();
    final presencesInitiales = _chargerPresences();
    _presences = presencesInitiales;
    _configurerActualisationPresences(rapide: false);
    unawaited(_ajusterActualisationPresences(presencesInitiales));
  }

  void _configurerActualisationPresences({required bool rapide}) {
    if (_actualisationRapide == rapide &&
        _actualisationPresences?.isActive == true) {
      return;
    }
    _actualisationRapide = rapide;
    _actualisationPresences?.cancel();
    _actualisationPresences = Timer.periodic(
      rapide ? const Duration(seconds: 30) : const Duration(minutes: 2),
      (_) => _actualiserPresences(),
    );
  }

  void _gererConnexionRetablie() {
    final connecte = widget.wsService.connecte;
    if (connecte && !_connexionEtaitActive) unawaited(_recharger());
    _connexionEtaitActive = connecte;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.wsService.removeListener(_gererConnexionRetablie);
    _actualisationPresences?.cancel();
    _rechercheController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _configurerActualisationPresences(rapide: _actualisationRapide);
      _actualiserPresences();
    } else if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _actualisationPresences?.cancel();
      _actualisationPresences = null;
    }
  }

  Future<List<UtilisateurStatistiqueTravail>> _charger() => TempsTravailService
      .instance
      .chargerStatistiquesAdmin(debut: _debut, fin: _fin);

  Future<EtatPresencesTravail> _chargerPresences() =>
      _requetePresencesEnCours ??= PresenceTravailService.instance
          .chargerPresencesAdmin()
          .whenComplete(() => _requetePresencesEnCours = null);

  void _actualiserPresences() {
    if (!mounted || _requetePresencesEnCours != null) return;
    final prochaines = _chargerPresences();
    setState(() {
      _presences = prochaines;
    });
    unawaited(_ajusterActualisationPresences(prochaines));
  }

  Future<void> _ajusterActualisationPresences(
    Future<EtatPresencesTravail> prochaines,
  ) async {
    try {
      final etat = await prochaines;
      if (!mounted) return;
      _configurerActualisationPresences(
        rapide: etat.utilisateurs.any(
          (utilisateur) =>
              utilisateur.demandeLocalisationStatut == 'en_attente',
        ),
      );
    } catch (erreur) {
      debugPrint('Actualisation des présences impossible : $erreur');
    }
  }

  Future<void> _demanderPosition(PresenceUtilisateur utilisateur) async {
    if (_demandesEnCours.contains(utilisateur.id) ||
        utilisateur.demandeLocalisationStatut == 'en_attente') {
      return;
    }
    setState(() => _demandesEnCours.add(utilisateur.id));
    try {
      await PresenceTravailService.instance.demanderPosition(utilisateur.id);
      if (!mounted) return;
      _configurerActualisationPresences(rapide: true);
      _actualiserPresences();
      ScaffoldMessenger.of(context).showSnackBar(
        _snackBarAdmin(
          AppLocalizations.of(context)!.workPresenceRequestSentAdmin,
        ),
      );
    } on ErreurApi catch (erreur) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(_snackBarAdmin(erreur.message, erreur: true));
      }
    } on FormatException catch (erreur) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(_snackBarAdmin(erreur.message, erreur: true));
      }
    } finally {
      if (mounted) setState(() => _demandesEnCours.remove(utilisateur.id));
    }
  }

  Future<void> _recharger() async {
    final prochain = _charger();
    final prochainesPresences = _chargerPresences();
    setState(() {
      _statistiques = prochain;
      _presences = prochainesPresences;
    });
    try {
      await prochain;
      final etatPresences = await prochainesPresences;
      _configurerActualisationPresences(
        rapide: etatPresences.utilisateurs.any(
          (utilisateur) =>
              utilisateur.demandeLocalisationStatut == 'en_attente',
        ),
      );
    } on ErreurApi catch (erreur) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        _snackBarAdmin(
          '${AppLocalizations.of(context)!.workStatsError} ${erreur.message}',
          erreur: true,
        ),
      );
    } on FormatException catch (erreur) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(_snackBarAdmin(erreur.message, erreur: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: _adminVertForet,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          loc.workAdminTitle,
          style: const TextStyle(
            color: _adminVertForet,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: loc.salaryPageTitle,
            color: FermePalette.of(context).primary,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TempsTravailSalairesPage(),
                ),
              );
            },
            icon: const Icon(Icons.payments_outlined),
          ),
        ],
      ),
      body: FutureBuilder<List<UtilisateurStatistiqueTravail>>(
        future: _statistiques,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: _adminVertFrais),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _fondErreurTableauTravail,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _erreurTableauTravail.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: _erreurTableauTravail,
                        size: 38,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${loc.workStatsError} ${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: _erreurTableauTravail,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _recharger,
                        style: FilledButton.styleFrom(
                          backgroundColor: _adminVertFrais,
                          foregroundColor: _adminVertForet,
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(loc.retry),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          final requete = _recherche.trim().toLowerCase();
          final utilisateurs = (snapshot.data ?? const [])
              .where(
                (utilisateur) =>
                    utilisateur.nom.toLowerCase().contains(requete),
              )
              .toList();
          return RefreshIndicator(
            color: _adminVertFrais,
            onRefresh: _recharger,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: _rechercheController,
                    onChanged: (valeur) => setState(() => _recherche = valeur),
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(color: _adminVertFonce),
                    decoration: InputDecoration(
                      hintText: loc.identifyCollarSearch,
                      hintStyle: const TextStyle(color: _adminTexteIndicatif),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: _adminVertEmerald,
                      ),
                      suffixIcon: _recherche.isEmpty
                          ? null
                          : IconButton(
                              tooltip: loc.clearSearch,
                              onPressed: () {
                                _rechercheController.clear();
                                setState(() => _recherche = '');
                              },
                              icon: const Icon(
                                Icons.clear_rounded,
                                color: _adminGrisSauge,
                              ),
                            ),
                      filled: true,
                      fillColor: _adminBlanc,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _adminBordure),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: _adminVertEmerald,
                          width: 1.5,
                        ),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _adminBordure),
                      ),
                    ),
                  ),
                ),
                FutureBuilder<EtatPresencesTravail>(
                  future: _presences,
                  builder: (context, presenceSnapshot) {
                    if (presenceSnapshot.connectionState !=
                            ConnectionState.done &&
                        !presenceSnapshot.hasData) {
                      return _CarteTemps(
                        icone: Icons.location_searching_rounded,
                        titre: loc.workPresenceTitle,
                        enfant: const Center(
                          child: Padding(
                            padding: EdgeInsets.all(14),
                            child: CircularProgressIndicator(
                              color: _adminVertFrais,
                            ),
                          ),
                        ),
                      );
                    }
                    if (presenceSnapshot.hasError) {
                      return _CarteTemps(
                        icone: Icons.location_searching_rounded,
                        titre: loc.workPresenceTitle,
                        enfant: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _fondErreurTableauTravail,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${loc.workStatsError} '
                                '${presenceSnapshot.error}',
                                style: const TextStyle(
                                  color: _erreurTableauTravail,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: _recharger,
                                style: TextButton.styleFrom(
                                  foregroundColor: _adminVertFrais,
                                ),
                                icon: const Icon(Icons.refresh_rounded),
                                label: Text(loc.retry),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    final etat = presenceSnapshot.data;
                    if (etat == null) return const SizedBox.shrink();
                    return _CartePresencesAdmin(
                      etat: etat,
                      recherche: _recherche,
                      demandesEnCours: _demandesEnCours,
                      onDemanderPosition: _demanderPosition,
                    );
                  },
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    loc.workStatsPeriod,
                    style: const TextStyle(
                      color: _adminVertFonce,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (utilisateurs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        requete.isEmpty
                            ? loc.workStatsEmpty
                            : loc.noSearchResults,
                        style: const TextStyle(color: _adminGrisSauge),
                      ),
                    ),
                  ),
                for (final utilisateur in utilisateurs)
                  _CarteStatistiquesUtilisateur(utilisateur: utilisateur),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DonneesSalaires {
  const _DonneesSalaires({
    required this.utilisateurs,
    required this.tauxParUtilisateur,
  });

  final List<UtilisateurStatistiqueTravail> utilisateurs;
  final Map<String, double> tauxParUtilisateur;

  _DonneesSalaires avecTaux(String utilisateurId, double taux) =>
      _DonneesSalaires(
        utilisateurs: utilisateurs,
        tauxParUtilisateur: {...tauxParUtilisateur, utilisateurId: taux},
      );
}

class TempsTravailSalairesPage extends StatefulWidget {
  const TempsTravailSalairesPage({super.key});

  @override
  State<TempsTravailSalairesPage> createState() =>
      _TempsTravailSalairesPageState();
}

class _TempsTravailSalairesPageState extends State<TempsTravailSalairesPage> {
  final _service = TempsTravailService.instance;
  final _tauxController = TextEditingController();
  late final DateTime _debut;
  late final DateTime _fin;
  late Future<_DonneesSalaires> _donnees;
  String? _utilisateurId;
  String? _erreurTaux;
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    final maintenant = DateTime.now();
    _fin = DateTime(maintenant.year, maintenant.month, maintenant.day);
    _debut = _fin.subtract(const Duration(days: 29));
    _donnees = _charger();
  }

  @override
  void dispose() {
    _tauxController.dispose();
    super.dispose();
  }

  Future<_DonneesSalaires> _charger() async {
    final utilisateurs = await _service.chargerStatistiquesAdmin(
      debut: _debut,
      fin: _fin,
    );
    final taux = await _service.chargerTauxHoraireAdmin();
    if (_utilisateurId == null ||
        !utilisateurs.any((utilisateur) => utilisateur.id == _utilisateurId)) {
      _utilisateurId = utilisateurs.isEmpty ? null : utilisateurs.first.id;
    }
    _tauxController.text = taux[_utilisateurId]?.toString() ?? '';
    return _DonneesSalaires(
      utilisateurs: utilisateurs,
      tauxParUtilisateur: taux,
    );
  }

  void _recharger() {
    setState(() {
      _donnees = _charger();
    });
  }

  void _selectionnerUtilisateur(
    String? utilisateurId,
    _DonneesSalaires donnees,
  ) {
    if (utilisateurId == null) return;
    setState(() {
      _utilisateurId = utilisateurId;
      _tauxController.text =
          donnees.tauxParUtilisateur[utilisateurId]?.toString() ?? '';
      _erreurTaux = null;
    });
  }

  Future<void> _enregistrer(
    _DonneesSalaires donnees,
    String utilisateurId,
  ) async {
    final taux = double.tryParse(
      _tauxController.text.trim().replaceAll(',', '.'),
    );
    if (taux == null || !taux.isFinite || taux <= 0) {
      setState(
        () => _erreurTaux = AppLocalizations.of(context)!.salaryRateInvalid,
      );
      return;
    }
    setState(() {
      _enregistrement = true;
      _erreurTaux = null;
    });
    try {
      final tauxEnregistre = await _service.enregistrerTauxHoraireAdmin(
        utilisateurId: utilisateurId,
        tauxHoraire: taux,
      );
      if (!mounted) return;
      setState(() {
        _donnees = Future.value(
          donnees.avecTaux(utilisateurId, tauxEnregistre),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.salaryRateSaved)),
      );
    } on ErreurApi catch (erreur) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(_snackBarAdmin(erreur.message, erreur: true));
      }
    } on FormatException catch (erreur) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(_snackBarAdmin(erreur.message, erreur: true));
      }
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final palette = FermePalette.of(context);
    final locale = Localizations.localeOf(context).toString();
    final formatMontant = NumberFormat.currency(
      locale: locale,
      name: 'TND',
      decimalDigits: 3,
    );
    final formatDate = DateFormat.yMMMd(locale);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        surfaceTintColor: Colors.transparent,
        title: Text(loc.salaryPageTitle),
      ),
      body: FutureBuilder<_DonneesSalaires>(
        future: _donnees,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(
              child: CircularProgressIndicator(color: palette.primary),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline, color: palette.error, size: 38),
                    const SizedBox(height: 12),
                    Text(
                      '${loc.salaryLoadError} ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: palette.error),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _recharger,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(loc.retry),
                    ),
                  ],
                ),
              ),
            );
          }
          final donnees = snapshot.data!;
          if (donnees.utilisateurs.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  loc.salaryNoUsers,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: palette.textSecondary),
                ),
              ),
            );
          }

          final utilisateurId =
              donnees.utilisateurs.any(
                (utilisateur) => utilisateur.id == _utilisateurId,
              )
              ? _utilisateurId!
              : donnees.utilisateurs.first.id;
          final utilisateur = donnees.utilisateurs.firstWhere(
            (element) => element.id == utilisateurId,
          );
          final taux = donnees.tauxParUtilisateur[utilisateurId];
          final total = utilisateur.journees.fold<double>(
            0,
            (somme, journee) =>
                somme +
                calculerSalaireJournee(journee.dureeSecondes, taux ?? 0),
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Text(
                loc.salaryPageDescription,
                style: TextStyle(color: palette.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 6),
              Text(
                loc.salaryPeriod(
                  formatDate.format(_debut),
                  formatDate.format(_fin),
                ),
                style: TextStyle(color: palette.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 14),
              Card(
                color: palette.surface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: palette.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: utilisateurId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: loc.salarySelectUser,
                          filled: true,
                          fillColor: palette.surfaceSecondary,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        items: [
                          for (final employe in donnees.utilisateurs)
                            DropdownMenuItem(
                              value: employe.id,
                              child: Text(
                                employe.nom,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (id) =>
                            _selectionnerUtilisateur(id, donnees),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        key: ValueKey(utilisateurId),
                        controller: _tauxController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) {
                          if (_erreurTaux != null) {
                            setState(() => _erreurTaux = null);
                          }
                        },
                        decoration: InputDecoration(
                          labelText: loc.salaryHourlyRate,
                          hintText: loc.salaryHourlyRateHint,
                          suffixText: 'TND',
                          errorText: _erreurTaux,
                          filled: true,
                          fillColor: palette.surfaceSecondary,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _enregistrement
                              ? null
                              : () => _enregistrer(donnees, utilisateurId),
                          icon: _enregistrement
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(loc.salarySaveRate),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                color: palette.surfaceSecondary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: palette.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.salaryTotal,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        taux == null ? '—' : formatMontant.format(total),
                        style: TextStyle(
                          color: palette.primary,
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        taux == null
                            ? loc.salaryRateNotSet
                            : _dureeTravail(utilisateur.totalSecondes, loc),
                        style: TextStyle(color: palette.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                loc.salaryDaily,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                color: palette.surface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: palette.border),
                ),
                child: Column(
                  children: [
                    for (
                      var index = 0;
                      index < utilisateur.journees.length;
                      index++
                    ) ...[
                      if (index > 0) Divider(height: 1, color: palette.border),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    formatDate.format(
                                      DateTime.parse(
                                        utilisateur.journees[index].dateLocale,
                                      ),
                                    ),
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    _dureeTravail(
                                      utilisateur.journees[index].dureeSecondes,
                                      loc,
                                    ),
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              taux == null
                                  ? '—'
                                  : loc.salaryDailyAmount(
                                      formatMontant.format(
                                        calculerSalaireJournee(
                                          utilisateur
                                              .journees[index]
                                              .dureeSecondes,
                                          taux,
                                        ),
                                      ),
                                    ),
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CarteStatistiquesUtilisateur extends StatelessWidget {
  const _CarteStatistiquesUtilisateur({required this.utilisateur});

  final UtilisateurStatistiqueTravail utilisateur;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final jours = [...utilisateur.journees]
      ..sort((a, b) => b.dateLocale.compareTo(a.dateLocale));
    return Card(
      color: _adminBlanc,
      elevation: 1,
      shadowColor: _adminVertFonce.withValues(alpha: 0.06),
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: _adminBordure),
      ),
      child: ExpansionTile(
        iconColor: _adminVertEmerald,
        collapsedIconColor: _adminGrisSauge,
        textColor: _adminVertFonce,
        collapsedTextColor: _adminVertFonce,
        backgroundColor: _adminBlanc,
        collapsedBackgroundColor: _adminBlanc,
        leading: UserAvatar(name: utilisateur.nom),
        title: Text(
          utilisateur.nom,
          style: const TextStyle(
            color: _adminVertFonce,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '${_dureeTravail(utilisateur.totalSecondes, loc)} · '
          '${loc.workDaysCount(jours.length)}',
          style: const TextStyle(color: _adminGrisSauge),
        ),
        children: [
          for (final journee in jours)
            _LigneJourneeStatistique(journee: journee),
        ],
      ),
    );
  }
}

class _LigneJourneeStatistique extends StatelessWidget {
  const _LigneJourneeStatistique({required this.journee});

  final JourneeStatistique journee;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final date = DateTime.parse(journee.dateLocale);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 5, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  MaterialLocalizations.of(context).formatMediumDate(date),
                  style: const TextStyle(
                    color: _adminVertFonce,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                _dureeTravail(journee.dureeSecondes, loc),
                style: const TextStyle(
                  color: _adminGrisSauge,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          for (final tache in journee.taches)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12, top: 5),
              child: Row(
                children: [
                  const Icon(
                    Icons.subdirectory_arrow_right_rounded,
                    color: _adminGrisSauge,
                    size: 17,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      tache.nom,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _adminGrisSauge,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    _dureeTravail(tache.dureeSecondes, loc),
                    style: const TextStyle(
                      color: _adminGrisSauge,
                      fontSize: 12,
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

class _CartePresencesAdmin extends StatelessWidget {
  const _CartePresencesAdmin({
    required this.etat,
    required this.recherche,
    required this.demandesEnCours,
    required this.onDemanderPosition,
  });

  final EtatPresencesTravail etat;
  final String recherche;
  final Set<String> demandesEnCours;
  final ValueChanged<PresenceUtilisateur> onDemanderPosition;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final requete = recherche.trim().toLowerCase();
    final utilisateurs = etat.utilisateurs
        .where((utilisateur) => utilisateur.nom.toLowerCase().contains(requete))
        .toList();
    final positions = etat.utilisateursAvecPosition
        .where((utilisateur) => utilisateur.nom.toLowerCase().contains(requete))
        .toList();
    final points = positions
        .map(
          (utilisateur) =>
              LatLng(utilisateur.latitude!, utilisateur.longitude!),
        )
        .toList(growable: false);

    return _CarteTemps(
      icone: Icons.location_searching_rounded,
      titre: loc.workPresenceTitle,
      enfant: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (etat.utilisateurs.isNotEmpty && utilisateurs.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              loc.noSearchResults,
              style: const TextStyle(color: _adminGrisSauge),
            ),
          ],
          if (positions.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 220,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: points.first,
                    initialZoom: 14,
                    initialCameraFit: points.length > 1
                        ? CameraFit.coordinates(
                            coordinates: points,
                            padding: const EdgeInsets.all(32),
                            maxZoom: 16,
                          )
                        : null,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.traceur_app',
                    ),
                    MarkerLayer(
                      markers: [
                        for (final utilisateur in positions)
                          Marker(
                            point: LatLng(
                              utilisateur.latitude!,
                              utilisateur.longitude!,
                            ),
                            width: 132,
                            height: 72,
                            alignment: Alignment.bottomCenter,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  constraints: const BoxConstraints(
                                    maxWidth: 124,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _adminBlanc,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: _adminBordure),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x14193D2E),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    utilisateur.nom,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _adminVertFonce,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.location_pin,
                                  color: _adminVertEmerald,
                                  size: 38,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Container(
                        margin: const EdgeInsets.all(6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _adminBlanc.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: _adminBordure),
                        ),
                        child: const Text(
                          '© OpenStreetMap contributors',
                          style: TextStyle(
                            color: _adminGrisSauge,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          for (final utilisateur in utilisateurs)
            _LignePresenceUtilisateur(
              utilisateur: utilisateur,
              demandeEnCours: demandesEnCours.contains(utilisateur.id),
              onDemanderPosition: onDemanderPosition,
            ),
        ],
      ),
    );
  }
}

class _LignePresenceUtilisateur extends StatelessWidget {
  const _LignePresenceUtilisateur({
    required this.utilisateur,
    required this.demandeEnCours,
    required this.onDemanderPosition,
  });

  final PresenceUtilisateur utilisateur;
  final bool demandeEnCours;
  final ValueChanged<PresenceUtilisateur> onDemanderPosition;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final derniereVerification = utilisateur.derniereVerification;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Material(
        color: _adminVertPale,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: _adminBordure),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          splashColor: _adminVertFrais.withValues(alpha: 0.12),
          highlightColor: _adminVertFrais.withValues(alpha: 0.06),
          onTap:
              demandeEnCours ||
                  utilisateur.demandeLocalisationStatut == 'en_attente'
              ? null
              : () => onDemanderPosition(utilisateur),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UserAvatar(name: utilisateur.nom, radius: 20),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        utilisateur.nom,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _adminVertFonce,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      if (utilisateur.demandeLocalisationStatut != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          switch (utilisateur.demandeLocalisationStatut) {
                            'en_attente' => loc.workPresenceRequestPending,
                            'terminee' => loc.workPresenceRequestReceived,
                            'refusee' => loc.workPresenceRequestRefused,
                            _ => '',
                          },
                          style: const TextStyle(
                            color: _adminGrisSauge,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      if (utilisateur.tacheActive != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          utilisateur.tacheActive!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _adminGrisSauge,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      if (derniereVerification != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${MaterialLocalizations.of(context).formatMediumDate(derniereVerification)} '
                          '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(derniereVerification))}',
                          style: const TextStyle(
                            color: _adminGrisSauge,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (demandeEnCours)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: _adminVertFrais,
                        strokeWidth: 2,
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
