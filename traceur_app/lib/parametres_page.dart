import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/locale_controller.dart';

import 'app_theme.dart';
import 'auth_service.dart';
import 'offline_storage.dart';
import 'theme_controller.dart';

const Color _surface = Color(0xFFFFFFFF);
const Color _surfaceDouce = Color(0xFFF6F9F6);
const Color _menthe = Color(0xFFE0F2E8);
const Color _encre = Color(0xFF244536);
const Color _secondaire = Color(0xFF718096);
const Color _vert = Color(0xFF16845A);
const Color _vertSombre = Color(0xFF103D2B);
const Color _vertMoyen = Color(0xFF145A3A);
const Color _laiton = Color(0xFFC5A45D);
const Color _laitonTexte = Color(0xFF806328);
const Color _bordure = Color(0xFFE2EBE5);
const Color _rouge = Color(0xFFD94B50);

const double _rayon = 18;

class _Champ {
  final String cle;
  final String unite;
  final bool entier;
  final IconData icone;

  const _Champ({
    required this.cle,
    required this.icone,
    this.unite = '',
    this.entier = false,
  });
}

const List<_Champ> _champs = [
  _Champ(cle: 'eps_troupeau_m', unite: 'm', icone: Icons.location_on_outlined),
  _Champ(cle: 'distance_alerte_m', unite: 'm', icone: Icons.fence_outlined),
  _Champ(cle: 'min_animaux_troupeau', entier: true, icone: Icons.pets_outlined),
];

class _SectionParametres {
  final String cle;
  final IconData icone;
  final List<String> cles;

  const _SectionParametres({
    required this.cle,
    required this.icone,
    required this.cles,
  });
}

const List<_SectionParametres> _sections = [
  _SectionParametres(
    cle: 'herdGrouping',
    icone: Icons.groups_2_outlined,
    cles: ['eps_troupeau_m', 'min_animaux_troupeau'],
  ),
  _SectionParametres(
    cle: 'distanceAlerts',
    icone: Icons.fence_outlined,
    cles: ['distance_alerte_m'],
  ),
];

class ParametresPage extends StatefulWidget {
  const ParametresPage({super.key, this.stockageHorsLigne});

  final OfflineStorage? stockageHorsLigne;

  @override
  State<ParametresPage> createState() => _ParametresPageState();
}

class _ParametresPageState extends State<ParametresPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  OfflineStorage get _stockage =>
      widget.stockageHorsLigne ?? OfflineStorage.instance;

  final Map<String, TextEditingController> _controleurs = {
    for (final champ in _champs) champ.cle: TextEditingController(),
  };

  bool _chargement = true;
  bool _envoi = false;
  bool _depuisCache = false;
  String? _erreurChargement;

  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String fr, String ar) => _ar ? ar : fr;
  double _esp(double valeur) => _ar ? 0 : valeur;
  bool get _modeSombre => Theme.of(context).brightness == Brightness.dark;
  FermePalette get _palette => FermePalette.of(context);
  Color get _couleurSurface => _modeSombre ? _palette.surface : _surface;
  Color get _couleurSurfaceDouce =>
      _modeSombre ? _palette.surfaceSecondary : _surfaceDouce;
  Color get _couleurEncre => _modeSombre ? _palette.textPrimary : _encre;
  Color get _couleurSecondaire =>
      _modeSombre ? _palette.textSecondary : _secondaire;
  Color get _couleurBordure => _modeSombre ? _palette.border : _bordure;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    for (final controleur in _controleurs.values) {
      controleur.dispose();
    }
    super.dispose();
  }

  num? _convertirValeur(String texte, _Champ champ) {
    final valeur = texte.trim().replaceAll(',', '.');

    if (champ.entier) {
      return int.tryParse(valeur);
    }

    final nombre = double.tryParse(valeur);
    if (nombre == null || !nombre.isFinite) return null;
    return nombre;
  }

  Map<String, dynamic> _lireValeurs(http.Response reponse) {
    final contenu = jsonDecode(utf8.decode(reponse.bodyBytes));

    if (contenu is! Map || contenu['valeurs'] is! Map) {
      throw const FormatException('Format de réponse inattendu.');
    }

    return Map<String, dynamic>.from(contenu['valeurs'] as Map);
  }

  String _libelleChamp(_Champ champ, AppLocalizations loc) {
    return switch (champ.cle) {
      'eps_troupeau_m' => loc.parameterGroupingDistance,
      'distance_alerte_m' => loc.parameterMaximumDistance,
      'min_animaux_troupeau' => loc.parameterMinimumHerdSize,
      _ => throw StateError('Paramètre inconnu : ${champ.cle}'),
    };
  }

  String _descriptionChamp(_Champ champ, AppLocalizations loc) {
    return switch (champ.cle) {
      'eps_troupeau_m' => loc.parameterGroupingDistanceDescription,
      'distance_alerte_m' => loc.parameterMaximumDistanceDescription,
      'min_animaux_troupeau' => loc.parameterMinimumHerdSizeDescription,
      _ => throw StateError('Paramètre inconnu : ${champ.cle}'),
    };
  }

  String _titreSection(_SectionParametres section, AppLocalizations loc) {
    return switch (section.cle) {
      'herdGrouping' => loc.herdGroupingSection,
      'distanceAlerts' => loc.distanceAlertSection,
      _ => throw StateError('Section inconnue : ${section.cle}'),
    };
  }

  String _descriptionSection(_SectionParametres section, AppLocalizations loc) {
    return switch (section.cle) {
      'herdGrouping' => loc.herdGroupingSectionDescription,
      'distanceAlerts' => loc.distanceAlertSectionDescription,
      _ => throw StateError('Section inconnue : ${section.cle}'),
    };
  }

  void _remplir(Map<String, dynamic> valeurs) {
    for (final champ in _champs) {
      final valeur = valeurs[champ.cle];
      if (valeur != null) {
        _controleurs[champ.cle]!.text = valeur.toString();
      }
    }
  }

  String _detailErreur(http.Response reponse) {
    try {
      final contenu = jsonDecode(utf8.decode(reponse.bodyBytes));
      if (contenu is Map) {
        final detail = contenu['detail'] ?? contenu['message'];
        if (detail != null) return detail.toString();
      }
    } catch (_) {
      // Le serveur n’a pas renvoyé de message JSON exploitable.
    }

    return AppLocalizations.of(context)!
        .settingsServerError(reponse.statusCode);
  }

  Future<void> _charger() async {
    if (mounted) {
      setState(() {
        _chargement = true;
        _erreurChargement = null;
        _depuisCache = false;
      });
    }

    try {
      final service = AuthService.instance;
      final reponse = await http
          .get(
            service.uriApi('/parametres'),
            headers: service.entetesAutorisation,
          )
          .timeout(const Duration(seconds: 30));

      if (reponse.statusCode < 200 || reponse.statusCode >= 300) {
        throw Exception(_detailErreur(reponse));
      }

      final valeurs = _lireValeurs(reponse);
      _remplir(valeurs);
      try {
        await _stockage.ecrireJson('parametres', valeurs);
      } on Exception catch (erreur) {
        debugPrint('Mise en cache des paramètres impossible : $erreur');
      }
    } catch (_) {
      var cacheCharge = false;
      try {
        final cache = await _stockage.lireJson('parametres');
        if (cache is Map) {
          _remplir(Map<String, dynamic>.from(cache));
          cacheCharge = true;
        }
      } on Exception catch (erreur) {
        debugPrint('Lecture du cache des paramètres impossible : $erreur');
      }

      if (mounted) {
        setState(() {
          _depuisCache = cacheCharge;
          _erreurChargement = cacheCharge
              ? null
              : AppLocalizations.of(context)!.settingsLoadError;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _chargement = false);
      }
    }
  }

  void _afficherMessage(String texte, {bool erreur = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: erreur ? _rouge : _vert,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_rayon),
          ),
          content: Row(
            children: [
              Icon(
                erreur
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(texte)),
            ],
          ),
        ),
      );
  }

  Future<void> _changerTheme(ThemeMode mode) async {
    try {
      await appThemeController.changer(mode);
    } on PlatformException {
      _afficherMessage(
        _t('Impossible d’enregistrer le thème.', 'تعذّر حفظ المظهر.'),
        erreur: true,
      );
    } on MissingPluginException {
      _afficherMessage(
        _t('Impossible d’enregistrer le thème.', 'تعذّر حفظ المظهر.'),
        erreur: true,
      );
    }
  }

  Future<void> _enregistrer() async {
    if (_envoi) return;
    final loc = AppLocalizations.of(context)!;
    final formulaire = _formKey.currentState;
    if (formulaire == null || !formulaire.validate()) return;

    FocusScope.of(context).unfocus();

    final corps = <String, dynamic>{};

    for (final champ in _champs) {
      final texte = _controleurs[champ.cle]!.text;
      final valeur = _convertirValeur(texte, champ);

      if (valeur == null) {
        _afficherMessage(
          loc.settingsInvalidValue(_libelleChamp(champ, loc)),
          erreur: true,
        );
        return;
      }

      corps[champ.cle] = valeur;
    }

    setState(() => _envoi = true);

    try {
      final service = AuthService.instance;
      final reponse = await http
          .put(
            service.uriApi('/parametres'),
            headers: service.entetesAutorisation,
            body: jsonEncode(corps),
          )
          .timeout(const Duration(seconds: 30));

      if (reponse.statusCode >= 200 && reponse.statusCode < 300) {
        HapticFeedback.lightImpact();
        try {
          await _stockage.ecrireJson('parametres', corps);
        } on Exception catch (_) {}
        if (mounted) setState(() => _depuisCache = false);
        _afficherMessage(loc.settingsSaveSuccess);
      } else {
        _afficherMessage(_detailErreur(reponse), erreur: true);
      }
    } catch (_) {
      _afficherMessage(loc.settingsSaveError, erreur: true);
    } finally {
      if (mounted) {
        setState(() => _envoi = false);
      }
    }
  }

  // ---------- Widgets communs ----------

  Widget _carte({required Widget child, EdgeInsets? padding}) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _couleurSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _couleurBordure),
        boxShadow: [
          BoxShadow(
            color: _vertSombre.withValues(alpha: _modeSombre ? 0.12 : 0.035),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _pastille(IconData icone) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: _modeSombre ? const Color(0xFF294538) : _menthe,
        borderRadius: BorderRadius.circular(13),
      ),
      alignment: Alignment.center,
      child: Icon(icone, color: _vert, size: 21),
    );
  }

  Widget _construireChargement() {
    final loc = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: _vert),
          const SizedBox(height: 16),
          Text(
            loc.loadingParameters,
            style: TextStyle(color: _couleurSecondaire, fontSize: 14.5),
          ),
        ],
      ),
    );
  }

  Widget _construireErreur() {
    final loc = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _couleurSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _couleurBordure),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDF1F0),
                  borderRadius: BorderRadius.circular(_rayon),
                ),
                child: const Icon(
                  Icons.cloud_off_rounded,
                  size: 30,
                  color: _rouge,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                loc.loadingImpossible,
                style: TextStyle(
                  color: _couleurEncre,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _erreurChargement ?? loc.settingsUnexpectedError,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _couleurSecondaire,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: _charger,
                  style: FilledButton.styleFrom(
                    backgroundColor: _vert,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(_rayon),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(loc.retry),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Bandeau éleveur ----------

  Widget _construireEntete() {
    final loc = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_vertSombre, _vertMoyen],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _laiton.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: _vertSombre.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: _laiton,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    loc.configuration.toUpperCase(),
                    style: TextStyle(
                      color: _laiton,
                      fontSize: 11.5,
                      letterSpacing: _esp(1.2),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.tune_rounded, color: _laiton, size: 15),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        loc.availableParameters(_champs.length),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            loc.herdMonitoring,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              height: 1.2,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            loc.herdMonitoringDescription,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
          if (_depuisCache) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _laiton.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _laiton.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.offline_pin_outlined,
                    color: _laiton,
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _t(
                        'Valeurs chargées depuis le cache local. Tirez vers le bas pour actualiser.',
                        'تم تحميل القيم من الذاكرة المحلية. اسحب للأسفل للتحديث.',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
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

  // ---------- Langue ----------

  Widget _optionLangue(String code, String libelle, bool actif) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: actif ? null : () => appLocaleController.changer(code),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: actif ? _vert : Colors.transparent,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (actif) ...[
                const Icon(Icons.check_rounded, color: Colors.white, size: 16),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  libelle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: actif ? Colors.white : _couleurEncre,
                    fontSize: 13.5,
                    fontWeight: actif ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _construireLangue(AppLocalizations loc) {
    final code = Localizations.localeOf(context).languageCode;
    final arabe = code == 'ar';

    return _carte(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _pastille(Icons.language_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loc.settingsLanguageSection,
                      style: TextStyle(
                        color: _couleurEncre,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      loc.languageToggleHint,
                      style: TextStyle(
                        color: _couleurSecondaire,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: _couleurSurfaceDouce,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _couleurBordure),
            ),
            child: Row(
              children: [
                _optionLangue('fr', loc.languageFrenchOption, !arabe),
                _optionLangue('ar', loc.languageArabicOption, arabe),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _construireApparence(AppLocalizations loc) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeController,
      builder: (context, mode, _) => _carte(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _pastille(Icons.contrast_rounded),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.settingsAppearanceTitle,
                        style: TextStyle(
                          color: _couleurEncre,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        loc.settingsAppearanceDescription,
                        style: TextStyle(
                          color: _couleurSecondaire,
                          fontSize: 13.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: const Icon(Icons.light_mode_outlined),
                  label: Text(loc.settingsThemeLight),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: const Icon(Icons.dark_mode_outlined),
                  label: Text(loc.settingsThemeDark),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (selection) =>
                  _changerTheme(selection.single),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Sections et champs ----------

  Widget _construireSection(_SectionParametres section) {
    final loc = AppLocalizations.of(context)!;
    final champsSection = _champs
        .where((champ) => section.cles.contains(champ.cle))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(4, 18, 4, 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _pastille(section.icone),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _titreSection(section, loc),
                      style: TextStyle(
                        color: _couleurEncre,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _descriptionSection(section, loc),
                      style: TextStyle(
                        color: _couleurSecondaire,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: _couleurSurface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _couleurBordure),
            boxShadow: [
              BoxShadow(
                color: _vertSombre.withValues(
                  alpha: _modeSombre ? 0.12 : 0.035,
                ),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              for (var index = 0; index < champsSection.length; index++) ...[
                _construireChamp(champsSection[index]),
                if (index < champsSection.length - 1)
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: _couleurBordure,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _construireChamp(_Champ champ) {
    final loc = AppLocalizations.of(context)!;
    final unite =
        champ.unite == 'm' &&
            Localizations.localeOf(context).languageCode == 'ar'
        ? 'م'
        : champ.unite;

    OutlineInputBorder bord(Color couleur, [double epaisseur = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(_rayon),
          borderSide: BorderSide(color: couleur, width: epaisseur),
        );

    return Padding(
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, contraintes) {
          final champValeur = SizedBox(
            width: 132,
            child: TextFormField(
              key: ValueKey('settings-${champ.cle}'),
              controller: _controleurs[champ.cle],
              enabled: !_envoi,
              textAlign: TextAlign.start,
              textDirection: _ar ? TextDirection.rtl : TextDirection.ltr,
              keyboardType: TextInputType.numberWithOptions(
                decimal: !champ.entier,
              ),
              textInputAction: TextInputAction.next,
              style: TextStyle(
                color: _couleurEncre,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                isDense: true,
                suffixText: unite.isEmpty ? null : unite,
                suffixStyle: TextStyle(
                  color: _modeSombre ? _laiton : _laitonTexte,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
                filled: true,
                fillColor: _couleurSurfaceDouce,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                border: bord(_couleurBordure),
                enabledBorder: bord(_couleurBordure),
                focusedBorder: bord(_vert, 1.8),
                errorBorder: bord(_rouge),
                focusedErrorBorder: bord(_rouge, 1.8),
                errorStyle: const TextStyle(color: _rouge, fontSize: 12),
              ),
              validator: (texte) {
                if (texte == null || texte.trim().isEmpty) {
                  return loc.requiredField;
                }

                if (_convertirValeur(texte, champ) == null) {
                  return champ.entier
                      ? loc.integerRequired
                      : loc.numberRequired;
                }

                return null;
              },
            ),
          );
          final details = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _pastille(champ.icone),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _libelleChamp(champ, loc),
                      style: TextStyle(
                        color: _couleurEncre,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _descriptionChamp(champ, loc),
                      style: TextStyle(
                        color: _couleurSecondaire,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          if (contraintes.maxWidth < 440) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                details,
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: champValeur,
                ),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: details),
              const SizedBox(width: 14),
              champValeur,
            ],
          );
        },
      ),
    );
  }

  Widget _construireContenu() {
    final loc = AppLocalizations.of(context)!;
    return RefreshIndicator(
      color: _vert,
      onRefresh: _charger,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _formKey,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                _construireEntete(),
                _construireLangue(loc),
                _construireApparence(loc),
                if (_chargement) ...[
                  const SizedBox(height: 22),
                  SizedBox(height: 180, child: _construireChargement()),
                ] else if (_erreurChargement != null) ...[
                  const SizedBox(height: 12),
                  _construireErreur(),
                ] else ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(4, 22, 4, 0),
                    child: Text(
                      loc.settingsThresholdsTitle,
                      style: TextStyle(
                        color: _modeSombre ? _laiton : _laitonTexte,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: _esp(1),
                      ),
                    ),
                  ),
                  for (final section in _sections) _construireSection(section),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 54,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _vert,
                        foregroundColor: Colors.white,
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: _envoi ? null : _enregistrer,
                      icon: _envoi
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        _envoi ? loc.settingsSaving : loc.saveParameters,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    loc.settingsChangesApplied,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _couleurSecondaire, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: _couleurEncre,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 76,
        leadingWidth: 56,
        leading: Center(child: _pastille(Icons.tune_rounded)),
        titleSpacing: 4,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              loc.settingsTitle,
              style: TextStyle(
                color: _modeSombre ? Colors.white : _vertSombre,
                fontSize: 18,
                height: 1.15,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              loc.settingsSubtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _couleurSecondaire,
                fontSize: 11.5,
                height: 1.25,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(child: _construireContenu()),
    );
  }
}
