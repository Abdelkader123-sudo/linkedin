import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'app_theme.dart';
import 'locale_controller.dart';
import 'meteo_service.dart';

class MeteoPage extends StatefulWidget {
  const MeteoPage({super.key, this.service});

  final MeteoService? service;

  @override
  State<MeteoPage> createState() => _MeteoPageState();
}

class _MeteoPageState extends State<MeteoPage> with WidgetsBindingObserver {
  MeteoService get _service => widget.service ?? MeteoService.instance;

  MeteoJour? _meteo;
  MeteoErreur? _erreur;
  bool _chargement = false;
  bool _attendreRetourReglages = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _attendreRetourReglages) {
      _attendreRetourReglages = false;
      unawaited(_charger());
    }
  }

  Future<void> _charger() async {
    if (_chargement) return;
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final meteo = await _service.chargerMeteoDuJour();
      if (mounted) setState(() => _meteo = meteo);
    } on MeteoException catch (erreur) {
      if (mounted) setState(() => _erreur = erreur.erreur);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _ouvrirReglagesGps() async {
    _attendreRetourReglages = true;
    try {
      await _service.ouvrirReglagesGps();
    } on MeteoException catch (erreur) {
      _attendreRetourReglages = false;
      if (mounted) setState(() => _erreur = erreur.erreur);
    }
  }

  Future<void> _ouvrirReglagesApplication() async {
    _attendreRetourReglages = true;
    try {
      await _service.ouvrirReglagesApplication();
    } on MeteoException catch (erreur) {
      _attendreRetourReglages = false;
      if (mounted) setState(() => _erreur = erreur.erreur);
    }
  }

  String _messageErreur(AppLocalizations loc, MeteoErreur erreur) =>
      switch (erreur) {
        MeteoErreur.gpsDesactive => loc.weatherGpsDisabled,
        MeteoErreur.permissionRefusee => loc.weatherPermissionDenied,
        MeteoErreur.permissionRefuseeDefinitivement =>
          loc.weatherPermissionBlocked,
        MeteoErreur.positionIndisponible => loc.weatherLocationUnavailable,
        MeteoErreur.connexion => loc.weatherNetworkError,
        MeteoErreur.api => loc.weatherApiError,
        MeteoErreur.donneesInvalides => loc.weatherDataError,
        MeteoErreur.reglagesIndisponibles => loc.weatherSettingsError,
      };

  String _libelleActionErreur(AppLocalizations loc, MeteoErreur erreur) =>
      switch (erreur) {
        MeteoErreur.gpsDesactive => loc.weatherOpenGpsSettings,
        MeteoErreur.permissionRefuseeDefinitivement =>
          loc.weatherOpenAppSettings,
        _ => loc.weatherTryAgain,
      };

  VoidCallback _actionErreur(MeteoErreur erreur) => switch (erreur) {
    MeteoErreur.gpsDesactive => _ouvrirReglagesGps,
    MeteoErreur.permissionRefuseeDefinitivement => _ouvrirReglagesApplication,
    _ => _charger,
  };

  String _descriptionMeteo(int code, AppLocalizations loc) => switch (code) {
    0 => loc.weatherClear,
    1 || 2 => loc.weatherPartlyCloudy,
    3 => loc.weatherOvercast,
    45 || 48 => loc.weatherFog,
    51 || 53 || 55 || 56 || 57 => loc.weatherDrizzle,
    61 || 63 || 65 || 66 || 67 => loc.weatherRain,
    71 || 73 || 75 || 77 || 85 || 86 => loc.weatherSnow,
    80 || 81 || 82 => loc.weatherShowers,
    95 || 96 || 99 => loc.weatherThunderstorm,
    _ => loc.weatherUnknown,
  };

  IconData _iconeMeteo(MeteoJour meteo) => switch (meteo.codeTemps) {
    0 => meteo.estJour ? Icons.wb_sunny_rounded : Icons.nightlight_round,
    1 || 2 => Icons.cloud_queue_rounded,
    3 => Icons.cloud_rounded,
    45 || 48 => Icons.foggy,
    71 || 73 || 75 || 77 || 85 || 86 => Icons.ac_unit_rounded,
    95 || 96 || 99 => Icons.thunderstorm_rounded,
    51 ||
    53 ||
    55 ||
    56 ||
    57 ||
    61 ||
    63 ||
    65 ||
    66 ||
    67 ||
    80 ||
    81 ||
    82 => Icons.umbrella_rounded,
    _ => Icons.cloud_outlined,
  };

  Widget _carteInitiale(FermePalette palette, AppLocalizations loc) => _carte(
    palette: palette,
    enfant: Column(
      children: [
        Icon(
          Icons.location_searching_rounded,
          size: 48,
          color: palette.primary,
        ),
        const SizedBox(height: 12),
        Text(
          loc.weatherEnableDescription,
          textAlign: TextAlign.center,
          style: TextStyle(color: palette.textPrimary, height: 1.4),
        ),
        const SizedBox(height: 8),
        Text(
          loc.weatherLocationDisclosure,
          textAlign: TextAlign.center,
          style: TextStyle(color: palette.textSecondary, fontSize: 12),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _chargement ? null : _charger,
            icon: const Icon(Icons.my_location_rounded),
            label: Text(loc.weatherEnableGps),
          ),
        ),
      ],
    ),
  );

  Widget _carteErreur(
    FermePalette palette,
    AppLocalizations loc,
    MeteoErreur erreur,
  ) => _carte(
    palette: palette,
    enfant: Column(
      children: [
        Icon(Icons.location_off_outlined, size: 44, color: palette.warning),
        const SizedBox(height: 12),
        Text(
          _messageErreur(loc, erreur),
          textAlign: TextAlign.center,
          style: TextStyle(color: palette.textPrimary, height: 1.4),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _chargement ? null : _actionErreur(erreur),
            icon: Icon(
              erreur == MeteoErreur.gpsDesactive
                  ? Icons.settings_outlined
                  : Icons.refresh_rounded,
            ),
            label: Text(_libelleActionErreur(loc, erreur)),
          ),
        ),
      ],
    ),
  );

  Widget _carte({required FermePalette palette, required Widget enfant}) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: palette.border),
        ),
        child: enfant,
      );

  Widget _mesure({
    required FermePalette palette,
    required IconData icone,
    required String titre,
    required String valeur,
  }) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, color: palette.primary, size: 21),
          const SizedBox(height: 8),
          Text(
            titre,
            style: TextStyle(color: palette.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            valeur,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final palette = FermePalette.of(context);
    final locale = Localizations.localeOf(context).toString();
    final nombre = NumberFormat('0.0', locale);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        surfaceTintColor: Colors.transparent,
        title: Text(loc.weatherTitle),
        actions: [
          IconButton(
            tooltip: loc.languageSelection,
            onPressed: () => appLocaleController.changer(
              locale.startsWith('ar') ? 'fr' : 'ar',
            ),
            icon: const Icon(Icons.language_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Text(
            loc.weatherSubtitle,
            style: TextStyle(color: palette.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 14),
          if (_chargement) ...[
            _carte(
              palette: palette,
              enfant: Column(
                children: [
                  CircularProgressIndicator(color: palette.primary),
                  const SizedBox(height: 12),
                  Text(
                    loc.weatherLoading,
                    style: TextStyle(color: palette.textPrimary),
                  ),
                ],
              ),
            ),
          ] else if (_meteo == null && _erreur != null) ...[
            _carteErreur(palette, loc, _erreur!),
          ] else if (_meteo == null) ...[
            _carteInitiale(palette, loc),
          ] else ...[
            if (_erreur != null) ...[
              _carteErreur(palette, loc, _erreur!),
              const SizedBox(height: 12),
            ],
            _carte(
              palette: palette,
              enfant: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _iconeMeteo(_meteo!),
                        color: palette.primary,
                        size: 52,
                      ),
                      const SizedBox(width: 14),
                      Text(
                        '${nombre.format(_meteo!.temperature)}°',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 46,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _descriptionMeteo(_meteo!.codeTemps, loc),
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    loc.weatherFeelsLike(
                      '${nombre.format(_meteo!.temperatureRessentie)}°',
                    ),
                    style: TextStyle(color: palette.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.arrow_upward_rounded,
                        color: palette.error,
                        size: 17,
                      ),
                      Text(
                        '${nombre.format(_meteo!.temperatureMax)}°',
                        style: TextStyle(color: palette.textPrimary),
                      ),
                      const SizedBox(width: 14),
                      Icon(
                        Icons.arrow_downward_rounded,
                        color: palette.primary,
                        size: 17,
                      ),
                      Text(
                        '${nombre.format(_meteo!.temperatureMin)}°',
                        style: TextStyle(color: palette.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    loc.weatherUpdatedAt(
                      MaterialLocalizations.of(
                        context,
                      ).formatTimeOfDay(TimeOfDay.fromDateTime(_meteo!.heure)),
                    ),
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _mesure(
                  palette: palette,
                  icone: Icons.water_drop_outlined,
                  titre: loc.weatherHumidity,
                  valeur: '${_meteo!.humidite}%',
                ),
                const SizedBox(width: 10),
                _mesure(
                  palette: palette,
                  icone: Icons.air_rounded,
                  titre: loc.weatherWind,
                  valeur: '${nombre.format(_meteo!.vitesseVent)} km/h',
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _mesure(
                  palette: palette,
                  icone: Icons.umbrella_outlined,
                  titre: loc.weatherPrecipitation,
                  valeur: '${nombre.format(_meteo!.precipitations)} mm',
                ),
                const SizedBox(width: 10),
                _mesure(
                  palette: palette,
                  icone: Icons.thermostat_rounded,
                  titre: loc.weatherDailyRange,
                  valeur:
                      '${nombre.format(_meteo!.temperatureMax)}° / '
                      '${nombre.format(_meteo!.temperatureMin)}°',
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _charger,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(loc.weatherRefresh),
            ),
          ],
        ],
      ),
    );
  }
}
