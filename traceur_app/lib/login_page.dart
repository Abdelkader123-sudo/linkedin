// lib/login_page.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/locale_controller.dart';

import 'auth_service.dart';
import 'nouveau_client_page.dart';

const Color _surface = Color(0xFFFFFEFB);
const Color _surfaceDouce = Color(0xFFFAF7F0);
const Color _encre = Color(0xFF121E18);
const Color _secondaire = Color(0xFF49564D);
const Color _vert = Color(0xFF1B6849);
const Color _vertVif = Color(0xFF247D59);
const Color _vertSombre = Color(0xFF0B231A);
const Color _vertMoyen = Color(0xFF153E30);
const Color _laiton = Color(0xFFD2AE63);
const Color _laitonTexte = Color(0xFF7B5B1C);
const Color _bordure = Color(0xFFD9D6C9);
const Color _rouge = Color(0xFFA82A2A);

const double _largeurMobile = 480;
const double _largeurDesktop = 1060;
const double _rayon = 12;

class LoginPage extends StatefulWidget {
  final Widget Function() versApplication;

  const LoginPage({super.key, required this.versApplication});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  final _cle = GlobalKey<FormState>();
  final _mdp = TextEditingController();
  final _focusMdp = FocusNode();

  late final AnimationController _entreeCtrl;
  late final Animation<double> _fonduAnim;
  late final Animation<Offset> _glissementAnim;

  String? _erreur;
  bool _envoi = false;
  bool _masquer = true;
  bool _nouveauClientVisible = false;
  int _appuis = 0;
  Timer? _resetAppuisTimer;

  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String fr, String ar) => _ar ? ar : fr;
  double _esp(double valeur) => _ar ? 0 : valeur;

  @override
  void initState() {
    super.initState();
    _entreeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    )..forward();

    _fonduAnim = CurvedAnimation(
      parent: _entreeCtrl,
      curve: Curves.easeOutCubic,
    );
    _glissementAnim = Tween<Offset>(
      begin: const Offset(0, 0.03),
      end: Offset.zero,
    ).animate(_fonduAnim);

    _focusMdp.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _resetAppuisTimer?.cancel();
    _entreeCtrl.dispose();
    _focusMdp.dispose();
    _mdp.dispose();
    super.dispose();
  }

  void _compterAppui() {
    if (_nouveauClientVisible) return;

    _resetAppuisTimer?.cancel();
    _appuis++;
    HapticFeedback.selectionClick();

    if (_appuis >= 5) {
      HapticFeedback.mediumImpact();
      setState(() => _nouveauClientVisible = true);
      return;
    }

    _resetAppuisTimer = Timer(const Duration(seconds: 2), () {
      _appuis = 0;
    });
  }

  String _traduireErreur(String message, AppLocalizations loc) {
    if (message ==
        'Connexion impossible. Vérifiez votre réseau puis réessayez.') {
      return loc.authNetworkError;
    }

    if (message == 'Certaines informations sont invalides.') {
      return loc.authInvalidInformation;
    }

    final code = RegExp(r'^Erreur serveur \((\d+)\)\.$').firstMatch(message);
    if (code != null) {
      return loc.authServerError(int.parse(code.group(1)!));
    }

    return message;
  }

  Future<String> _nettoyerSessionApresEchec(String message) async {
    final service = AuthService.instance;

    if (!service.connecte) {
      return message;
    }

    try {
      await service.deconnecter();
    } on ErreurApi catch (erreur) {
      return '$message ${erreur.message}';
    } catch (_) {
      return message;
    }

    return message;
  }

  void _ouvrirNouveauClient() {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            NouveauClientPage(versApplication: widget.versApplication),
      ),
    );
  }

  Future<void> _valider() async {
    if (_envoi) return;

    final formulaire = _cle.currentState;
    if (formulaire == null || !formulaire.validate()) return;

    FocusScope.of(context).unfocus();

    final loc = AppLocalizations.of(context)!;
    final messageBio = _t(
      'Vérifiez votre identité pour ouvrir votre session éleveur.',
      'تحقق من هويتك لفتح جلسة المربّي.',
    );
    final prefixeBioEchec = _t(
      'Vérification biométrique impossible',
      'تعذّر التحقق البيومتري',
    );

    setState(() {
      _envoi = true;
      _erreur = null;
    });

    try {
      final service = AuthService.instance;
      final verificationRequise = await service.connecter(_mdp.text);

      if (verificationRequise) {
        await service.verifierEmpreinte(messageBio);
      }

      if (!mounted) return;

      HapticFeedback.lightImpact();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => widget.versApplication()),
        (_) => false,
      );
    } on ErreurApi catch (erreur) {
      final message = await _nettoyerSessionApresEchec(erreur.message);
      if (mounted) setState(() => _erreur = message);
    } on PlatformException catch (erreur) {
      final message = await _nettoyerSessionApresEchec(
        '$prefixeBioEchec : ${erreur.code}.',
      );
      if (mounted) setState(() => _erreur = message);
    } catch (_) {
      final message = await _nettoyerSessionApresEchec(
        loc.authServerError(500),
      );
      if (mounted) setState(() => _erreur = message);
    } finally {
      if (mounted) {
        setState(() => _envoi = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: LayoutBuilder(
        builder: (context, contraintes) {
          final grandEcran = contraintes.maxWidth >= 900;
          return grandEcran
              ? _dispositionDesktop(loc, contraintes)
              : _dispositionMobile(loc);
        },
      ),
    );
  }

  Widget _animerEntree(Widget child) {
    return FadeTransition(
      opacity: _fonduAnim,
      child: SlideTransition(position: _glissementAnim, child: child),
    );
  }

  Widget _barreUtilitaire({required bool sombre}) {
    final peutRevenir = Navigator.of(context).canPop();

    return Row(
      children: [
        if (peutRevenir) _boutonAccueil(sombre: sombre),
        const Spacer(),
        _langues(sombre: sombre),
      ],
    );
  }

  // ----------------------------- Desktop -----------------------------------

  Widget _dispositionDesktop(AppLocalizations loc, BoxConstraints contraintes) {
    const haut = 72.0;
    const bas = 32.0;

    return Stack(
      children: [
        const Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _ReliefPainter(couleur: _vert, opacite: 0.055),
            ),
          ),
        ),
        SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(32, haut, 32, bas),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, contraintes.maxHeight - haut - bas),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _largeurDesktop),
                  child: _animerEntree(_carteDesktop(loc)),
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: 0,
          start: 0,
          end: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: _barreUtilitaire(sombre: false),
            ),
          ),
        ),
      ],
    );
  }

  Widget _carteDesktop(AppLocalizations loc) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _decorationCarte(),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 580),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 5, child: _panneauEleveur(loc)),
              Expanded(
                flex: 6,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 56,
                    vertical: 46,
                  ),
                  child: Center(child: _formulaire(loc, avecAcces: false)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _panneauEleveur(AppLocalizations loc) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const _FondSombre(),
        Padding(
          padding: const EdgeInsets.all(42),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _marque(taille: 44, titre: 19),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(width: 36, height: 2.5, color: _laiton),
                  const SizedBox(height: 18),
                  Text(
                    loc.trackingByGps,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.w600,
                      height: 1.28,
                    ),
                  ),
                  const SizedBox(height: 28),
                  _capacite(
                    Icons.pets_outlined,
                    _t('Suivi du troupeau en direct', 'متابعة القطيع مباشرة'),
                    _t(
                      'Repérez chaque bête sur la parcelle ou le parcours',
                      'تحديد موقع كل رأس في المزرعة أو المرعى',
                    ),
                  ),
                  _capacite(
                    Icons.fence_outlined,
                    _t('Clôtures et alertes sortie', 'السياج وتنبيهات الخروج'),
                    _t(
                      'Alerte immédiate en cas d’éloignement de la zone',
                      'تنبيه فوري عند مغادرة المنطقة المحددة',
                    ),
                  ),
                  _capacite(
                    Icons.route_outlined,
                    _t('Trajets et zones de pâturage', 'المسارات ومناطق الرعي'),
                    _t(
                      'Analysez les déplacements quotidiens et les points d’eau',
                      'مراجعة التنقلات اليومية ونقاط المياه',
                    ),
                    dernier: true,
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 16,
                      color: _laiton,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        loc.authorizedAccess,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _capacite(
    IconData icone,
    String titre,
    String detail, {
    bool dernier = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
          bottom: dernier
              ? BorderSide(color: Colors.white.withValues(alpha: 0.12))
              : BorderSide.none,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.11),
                  Colors.white.withValues(alpha: 0.04),
                ],
              ),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
            child: Icon(icone, size: 19, color: _laiton),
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
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------- Mobile ------------------------------------

  Widget _dispositionMobile(AppLocalizations loc) {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _enteteMobile(loc),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _largeurMobile),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: _animerEntree(
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: _decorationCarte(),
                    child: _formulaire(loc, avecAcces: true),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: MediaQuery.paddingOf(context).bottom),
        ],
      ),
    );
  }

  Widget _enteteMobile(AppLocalizations loc) {
    return Stack(
      children: [
        const Positioned.fill(child: _FondSombre()),
        SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _largeurMobile),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _barreUtilitaire(sombre: true),
                    const SizedBox(height: 10),
                    _marque(taille: 40, titre: 18),
                    const SizedBox(height: 14),
                    Container(width: 30, height: 2.5, color: _laiton),
                    const SizedBox(height: 10),
                    Text(
                      loc.trackingByGps,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Formulaire
  // -------------------------------------------------------------------------

  BoxDecoration _decorationCarte() {
    return BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _bordure),
      boxShadow: [
        BoxShadow(
          color: _vertSombre.withValues(alpha: 0.09),
          blurRadius: 34,
          offset: const Offset(0, 14),
        ),
        BoxShadow(
          color: _vertSombre.withValues(alpha: 0.03),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  Widget _formulaire(AppLocalizations loc, {required bool avecAcces}) {
    final focus = _focusMdp.hasFocus;

    return Form(
      key: _cle,
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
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
                  _t('ESPACE ÉLEVEUR', 'مساحة المربّي'),
                  style: TextStyle(
                    color: _laitonTexte,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: _esp(1.4),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Semantics(
              header: true,
              child: Text(
                loc.authWelcome,
                style: TextStyle(
                  color: _encre,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: _esp(-0.3),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _t(
                'Saisissez votre mot de passe pour accéder au suivi de votre troupeau.',
                'أدخل كلمة المرور للوصول إلى متابعة قطيعك.',
              ),
              style: const TextStyle(
                color: _secondaire,
                height: 1.5,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 26),
            _champ(
              loc.authPassword,
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_rayon),
                  boxShadow: focus
                      ? [
                          BoxShadow(
                            color: (_erreur != null ? _rouge : _vert)
                                .withValues(alpha: 0.16),
                            spreadRadius: 3.5,
                          ),
                        ]
                      : const [],
                ),
                child: TextFormField(
                  controller: _mdp,
                  focusNode: _focusMdp,
                  obscureText: _masquer,
                  enableSuggestions: false,
                  autocorrect: false,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _valider(),
                  autofillHints: const [AutofillHints.password],
                  style: const TextStyle(
                    color: _encre,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  onChanged: (_) {
                    if (_erreur != null) setState(() => _erreur = null);
                  },
                  decoration: _deco(
                    '••••••••',
                    Icons.lock_outline_rounded,
                    suffixe: IconButton(
                      tooltip: _masquer
                          ? loc.authShowPassword
                          : loc.authHidePassword,
                      icon: Icon(
                        _masquer
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: _secondaire,
                        size: 22,
                      ),
                      onPressed: () => setState(() => _masquer = !_masquer),
                    ),
                  ),
                  validator: (valeur) {
                    if (valeur == null || valeur.isEmpty) {
                      return loc.authPasswordRequired;
                    }
                    return null;
                  },
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _erreur == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: _boiteErreur(_traduireErreur(_erreur!, loc)),
                    ),
            ),
            const SizedBox(height: 24),
            _boutonConnexion(loc),
            if (avecAcces) ...[
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _surfaceDouce,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _bordure),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 16,
                      color: _vert,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        loc.authorizedAccess,
                        style: const TextStyle(
                          color: _secondaire,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _boiteErreur(String message) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFDF1F0),
          borderRadius: BorderRadius.circular(_rayon),
          border: Border(
            left: const BorderSide(color: _rouge, width: 3.5),
            top: BorderSide(color: _rouge.withValues(alpha: 0.25)),
            right: BorderSide(color: _rouge.withValues(alpha: 0.25)),
            bottom: BorderSide(color: _rouge.withValues(alpha: 0.25)),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline_rounded, color: _rouge, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: _rouge,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _boutonConnexion(AppLocalizations loc) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_rayon),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_vertVif, _vert],
          ),
          boxShadow: [
            BoxShadow(
              color: _vert.withValues(alpha: 0.26),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.transparent,
            disabledForegroundColor: Colors.white.withValues(alpha: 0.8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(_rayon),
            ),
            textStyle: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              letterSpacing: _esp(0.2),
            ),
          ),
          onPressed: _envoi ? null : _valider,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_envoi) ...[
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Text(loc.login),
              if (!_envoi) ...[
                const SizedBox(width: 8),
                Icon(
                  Directionality.of(context) == TextDirection.rtl
                      ? Icons.arrow_back_rounded
                      : Icons.arrow_forward_rounded,
                  size: 20,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _deco(String indication, IconData icone, {Widget? suffixe}) {
    OutlineInputBorder bord(Color couleur, [double epaisseur = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(_rayon),
        borderSide: BorderSide(color: couleur, width: epaisseur),
      );
    }

    return InputDecoration(
      hintText: indication,
      hintStyle: const TextStyle(color: _secondaire, fontSize: 14),
      prefixIcon: Icon(icone, color: _secondaire, size: 21),
      suffixIcon: suffixe,
      filled: true,
      fillColor: _surfaceDouce,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
      border: bord(_bordure),
      enabledBorder: bord(_bordure),
      focusedBorder: bord(_vert, 1.8),
      errorBorder: bord(_rouge),
      focusedErrorBorder: bord(_rouge, 1.8),
      errorStyle: const TextStyle(color: _rouge, fontSize: 12.5),
    );
  }

  Widget _champ(String etiquette, Widget champ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 8),
          child: Text(
            etiquette,
            style: const TextStyle(
              color: _encre,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        champ,
      ],
    );
  }

  Widget _marque({required double taille, required double titre}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _compterAppui,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: taille,
                height: taille,
                child: const CustomPaint(painter: _MarquePainter()),
              ),
              const SizedBox(width: 12),
              Text(
                'TRACEUR',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: titre,
                  fontWeight: FontWeight.w700,
                  letterSpacing: _esp(3),
                ),
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.topStart,
          child: _nouveauClientVisible
              ? Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: const Size(44, 48),
                      side: BorderSide(color: _laiton.withValues(alpha: 0.8)),
                      backgroundColor: _laiton.withValues(alpha: 0.12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(_rayon),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    onPressed: _envoi ? null : _ouvrirNouveauClient,
                    icon: const Icon(
                      Icons.person_add_alt_1_outlined,
                      color: _laiton,
                      size: 19,
                    ),
                    label: Text(_t('Nouveau client', 'عميل جديد')),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _langues({required bool sombre}) {
    final actif = Localizations.localeOf(context).languageCode;
    final couleurActive = sombre ? Colors.white : _encre;
    final couleurInactive = sombre
        ? Colors.white.withValues(alpha: 0.68)
        : _secondaire;
    final soulignement = sombre ? _laiton : _laitonTexte;

    Widget option(String code, String libelle) {
      final selectionne = actif == code;
      return Semantics(
        button: true,
        selected: selectionne,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: selectionne ? null : () => appLocaleController.changer(code),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selectionne ? soulignement : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  libelle,
                  style: TextStyle(
                    color: selectionne ? couleurActive : couleurInactive,
                    fontSize: 13,
                    fontWeight: selectionne ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        option('fr', 'Français'),
        Container(
          width: 1,
          height: 14,
          color: sombre ? Colors.white.withValues(alpha: 0.3) : _bordure,
        ),
        option('ar', 'العربية'),
      ],
    );
  }

  Widget _boutonAccueil({required bool sombre}) {
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: sombre ? Colors.white : _encre,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
      onPressed: () => Navigator.of(context).maybePop(),
      icon: const Icon(Icons.home_outlined, size: 19),
      label: Text(_t('Accueil', 'الرئيسية')),
    );
  }
}

class _FondSombre extends StatelessWidget {
  const _FondSombre();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_vertMoyen, _vertSombre],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -90,
            right: -70,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _laiton.withValues(alpha: 0.16),
                    _laiton.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          const RepaintBoundary(
            child: CustomPaint(
              painter: _ReliefPainter(couleur: Colors.white, opacite: 0.045),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReliefPainter extends CustomPainter {
  final Color couleur;
  final double opacite;

  const _ReliefPainter({required this.couleur, required this.opacite});

  @override
  void paint(Canvas canvas, Size size) {
    final trait = Paint()
      ..color = couleur.withValues(alpha: opacite)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    const espacement = 44.0;
    final count = (size.height / espacement).ceil() + 2;

    for (var i = -1; i < count; i++) {
      final yBase = i * espacement;
      final chemin = Path()..moveTo(0, yBase);

      for (double x = 0; x <= size.width; x += 24) {
        final onde =
            math.sin((x / 110) + i * 0.6) * 7 +
            math.cos((x / 230) - i * 0.3) * 4;
        chemin.lineTo(x, yBase + onde);
      }

      canvas.drawPath(chemin, trait);
    }
  }

  @override
  bool shouldRepaint(covariant _ReliefPainter oldDelegate) {
    return oldDelegate.couleur != couleur || oldDelegate.opacite != opacite;
  }
}

class _MarquePainter extends CustomPainter {
  const _MarquePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final rayon = math.min(size.width, size.height) * 0.44;

    final anneau = Paint()
      ..color = _laiton
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    final cercleInterne = Paint()
      ..color = Colors.white.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final point = Paint()
      ..color = _laiton
      ..style = PaintingStyle.fill;

    canvas.drawCircle(centre, rayon, anneau);
    canvas.drawCircle(centre, rayon * 0.52, cercleInterne);
    canvas.drawCircle(centre, rayon * 0.18, point);

    final repere = Paint()
      ..color = Colors.white.withValues(alpha: 0.78)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(centre.dx, centre.dy - rayon * 0.72),
      Offset(centre.dx, centre.dy - rayon * 1.12),
      repere,
    );
    canvas.drawLine(
      Offset(centre.dx, centre.dy + rayon * 0.72),
      Offset(centre.dx, centre.dy + rayon * 1.12),
      repere,
    );
    canvas.drawLine(
      Offset(centre.dx - rayon * 0.72, centre.dy),
      Offset(centre.dx - rayon * 1.12, centre.dy),
      repere,
    );
    canvas.drawLine(
      Offset(centre.dx + rayon * 0.72, centre.dy),
      Offset(centre.dx + rayon * 1.12, centre.dy),
      repere,
    );
  }

  @override
  bool shouldRepaint(covariant _MarquePainter oldDelegate) => false;
}