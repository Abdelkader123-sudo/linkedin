// lib/accueil_page.dart
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/locale_controller.dart';

import 'login_page.dart';

const Color _vertFonce = Color(0xFF092A20);
const Color _vertProfond = Color(0xFF104633);
const Color _vert = Color(0xFF25845C);
const Color _menthe = Color(0xFF9BE7C1);
const Color _encre = Color(0xFF172F26);
const Color _secondaire = Color(0xFF718078);
const Color _bordure = Color(0xFFE5EBE6);

const double _largeurContenu = 1000;
const double _largeurBarreBas = 560;

class AccueilPage extends StatelessWidget {
  /// Écran affiché après une connexion réussie.
  final Widget Function() versApplication;

  const AccueilPage({super.key, required this.versApplication});

  void _commencer(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LoginPage(versApplication: versApplication),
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
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _hero(context, loc),
                  _panneauPrincipal(loc),
                ],
              ),
            ),
          ),
          _barreBas(context, loc),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Grand visuel d'accueil inspiré d'une carte GPS
  // -------------------------------------------------------------------------

  Widget _hero(BuildContext context, AppLocalizations loc) {
    final largeur = MediaQuery.sizeOf(context).width;
    final hauteur = largeur < 380
        ? 350.0
        : largeur < 700
        ? 380.0
        : 430.0;

    return SizedBox(
      height: hauteur,
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(34),
          bottomRight: Radius.circular(34),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _CarteGpsPainter(),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _vertFonce.withValues(alpha: 0.94),
                      _vertProfond.withValues(alpha: 0.75),
                      _vertFonce.withValues(alpha: 0.90),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            // Marqueur central de la carte.
            Positioned(
              left: largeur * 0.61 - 42,
              top: hauteur * 0.40,
              child: _marqueurCarte(),
            ),

            // Repères flottants sur la carte.
            Positioned(
              left: 20,
              bottom: 58,
              child: _badgeCarte(
                Icons.near_me_rounded,
                loc.liveLocation,
              ),
            ),
            Positioned(
              right: 18,
              bottom: 112,
              child: _badgeCarte(
                Icons.shield_outlined,
                loc.securityZone,
              ),
            ),

            // Identité de l'application et sélecteur de langue.
            Positioned.fill(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _largeurContenu,
                      ),
                      child: Row(
                        children: [
                          const _Logo(size: 58),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'TRACEUR',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.8,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  loc.trackingByGps,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _menthe.withValues(alpha: 0.95),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing:
                                        Localizations.localeOf(context)
                                                    .languageCode ==
                                                'ar'
                                            ? 0
                                            : 0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _choixLangue(context, loc),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _marqueurCarte() {
    return Container(
      width: 84,
      height: 84,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.24),
          width: 1.2,
        ),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Colors.white, Color(0xFFE6F5EB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: _menthe,
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.pets_rounded,
          color: _vertFonce,
          size: 27,
        ),
      ),
    );
  }

  Widget _badgeCarte(IconData icone, String texte) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 190),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _vertFonce.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 16, color: _menthe),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              texte,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Panneau clair superposé au visuel
  // -------------------------------------------------------------------------

  Widget _panneauPrincipal(AppLocalizations loc) {
    return Transform.translate(
      offset: const Offset(0, -28),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.fromLTRB(22, 23, 22, 22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.85),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF102B20).withValues(alpha: 0.11),
              blurRadius: 28,
              offset: const Offset(0, 10),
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
                  width: 5,
                  height: 51,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [_vert, _menthe],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.roleTitle,
                        style: const TextStyle(
                          color: _encre,
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        loc.appRoleDescription,
                        style: const TextStyle(
                          color: _secondaire,
                          fontSize: 14,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _grilleFonctionnalites(loc),
          ],
        ),
      ),
    );
  }

  Widget _grilleFonctionnalites(AppLocalizations loc) {
    final items = <(IconData, String, String)>[
      (
        Icons.location_searching_rounded,
        loc.liveLocation,
        loc.liveLocationDescription,
      ),
      (
        Icons.shield_outlined,
        loc.securityZone,
        loc.securityZoneDescription,
      ),
      (
        Icons.notifications_active_outlined,
        loc.instantAlerts,
        loc.instantAlertsDescription,
      ),
      (
        Icons.route_rounded,
        loc.routeHistory,
        loc.routeHistoryDescription,
      ),
    ];

    return LayoutBuilder(
      builder: (context, contraintes) {
        const espace = 12.0;
        final uneColonne = contraintes.maxWidth < 540;
        final largeurCarte = uneColonne
            ? contraintes.maxWidth
            : (contraintes.maxWidth - espace) / 2;

        return Wrap(
          spacing: espace,
          runSpacing: espace,
          children: [
            for (final item in items)
              SizedBox(
                width: largeurCarte,
                child: _carteFonction(
                  icone: item.$1,
                  titre: item.$2,
                  description: item.$3,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _carteFonction({
    required IconData icone,
    required String titre,
    required String description,
  }) {
    return Semantics(
      container: true,
      label: '$titre. $description',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFCFA),
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: _bordure),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _vert.withValues(alpha: 0.15),
                    _menthe.withValues(alpha: 0.25),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Icon(
                icone,
                color: _vert,
                size: 22,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    titre,
                    style: const TextStyle(
                      color: _encre,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: const TextStyle(
                      color: _secondaire,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Sélecteur de langue
  // -------------------------------------------------------------------------

  Widget _choixLangue(BuildContext context, AppLocalizations loc) {
    final langue = Localizations.localeOf(context).languageCode;

    return PopupMenuButton<String>(
      tooltip: loc.languageSelection,
      onSelected: appLocaleController.changer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'fr',
          child: Row(
            children: [
              Icon(
                langue == 'fr' ? Icons.check_rounded : Icons.language_rounded,
                size: 20,
                color: langue == 'fr' ? _vert : _secondaire,
              ),
              const SizedBox(width: 10),
              Text(loc.languageFrenchOption),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'ar',
          child: Row(
            children: [
              Icon(
                langue == 'ar' ? Icons.check_rounded : Icons.language_rounded,
                size: 20,
                color: langue == 'ar' ? _vert : _secondaire,
              ),
              const SizedBox(width: 10),
              Text(loc.languageArabicOption),
            ],
          ),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.24),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.language_rounded,
              color: Colors.white,
              size: 17,
            ),
            const SizedBox(width: 5),
            Text(
              langue.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Colors.white,
              size: 17,
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Barre d'action fixe en bas
  // -------------------------------------------------------------------------

  Widget _barreBas(BuildContext context, AppLocalizations loc) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: _bordure)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF102B20).withValues(alpha: 0.07),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: _largeurBarreBas,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 11),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _vert,
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shadowColor: _vert.withValues(alpha: 0.25),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onPressed: () => _commencer(context),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(loc.start),
                          const SizedBox(width: 9),
                          Icon(
                            Directionality.of(context) == TextDirection.rtl
                                ? Icons.arrow_back_rounded
                                : Icons.arrow_forward_rounded,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: _secondaire,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          loc.authorizedAccess,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _secondaire,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Fond de carte stylisé : routes, chemins et itinéraire
// ---------------------------------------------------------------------------

class _CarteGpsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final largeur = size.width;
    final hauteur = size.height;

    final fond = Paint()
      ..shader = const LinearGradient(
        colors: [_vertFonce, _vertProfond, Color(0xFF1B6043)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);

    canvas.drawRect(Offset.zero & size, fond);

    final routeSecondaire = Paint()
      ..color = Colors.white.withValues(alpha: 0.09)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = largeur * 0.027;

    final cheminSecondaire = Paint()
      ..color = _menthe.withValues(alpha: 0.11)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = largeur * 0.012;

    final routes = <Path>[
      Path()
        ..moveTo(-largeur * 0.12, hauteur * 0.22)
        ..cubicTo(
          largeur * 0.18,
          hauteur * 0.28,
          largeur * 0.20,
          hauteur * 0.12,
          largeur * 0.46,
          hauteur * 0.18,
        )
        ..cubicTo(
          largeur * 0.70,
          hauteur * 0.24,
          largeur * 0.80,
          hauteur * 0.12,
          largeur * 1.12,
          hauteur * 0.16,
        ),
      Path()
        ..moveTo(-largeur * 0.08, hauteur * 0.88)
        ..cubicTo(
          largeur * 0.18,
          hauteur * 0.72,
          largeur * 0.23,
          hauteur * 0.64,
          largeur * 0.40,
          hauteur * 0.68,
        )
        ..cubicTo(
          largeur * 0.66,
          hauteur * 0.75,
          largeur * 0.77,
          hauteur * 0.89,
          largeur * 1.10,
          hauteur * 0.78,
        ),
      Path()
        ..moveTo(largeur * 0.12, hauteur * 1.08)
        ..cubicTo(
          largeur * 0.22,
          hauteur * 0.78,
          largeur * 0.40,
          hauteur * 0.55,
          largeur * 0.31,
          hauteur * 0.36,
        )
        ..cubicTo(
          largeur * 0.24,
          hauteur * 0.18,
          largeur * 0.34,
          hauteur * 0.05,
          largeur * 0.43,
          -hauteur * 0.10,
        ),
      Path()
        ..moveTo(largeur * 0.91, hauteur * 1.10)
        ..cubicTo(
          largeur * 0.77,
          hauteur * 0.82,
          largeur * 0.72,
          hauteur * 0.67,
          largeur * 0.83,
          hauteur * 0.49,
        )
        ..cubicTo(
          largeur * 0.92,
          hauteur * 0.34,
          largeur * 0.82,
          hauteur * 0.17,
          largeur * 0.69,
          -hauteur * 0.08,
        ),
    ];

    for (final route in routes) {
      canvas.drawPath(route, routeSecondaire);
    }

    final chemins = <Path>[
      Path()
        ..moveTo(-largeur * 0.08, hauteur * 0.48)
        ..cubicTo(
          largeur * 0.24,
          hauteur * 0.40,
          largeur * 0.38,
          hauteur * 0.49,
          largeur * 0.56,
          hauteur * 0.44,
        )
        ..cubicTo(
          largeur * 0.72,
          hauteur * 0.39,
          largeur * 0.91,
          hauteur * 0.48,
          largeur * 1.08,
          hauteur * 0.41,
        ),
      Path()
        ..moveTo(largeur * 0.48, hauteur * 1.08)
        ..cubicTo(
          largeur * 0.53,
          hauteur * 0.80,
          largeur * 0.45,
          hauteur * 0.59,
          largeur * 0.55,
          hauteur * 0.38,
        )
        ..cubicTo(
          largeur * 0.64,
          hauteur * 0.20,
          largeur * 0.56,
          hauteur * 0.09,
          largeur * 0.61,
          -hauteur * 0.08,
        ),
    ];

    for (final chemin in chemins) {
      canvas.drawPath(chemin, cheminSecondaire);
    }

    // Zone circulaire décorative autour du repère central.
    final centreZone = Offset(largeur * 0.61, hauteur * 0.43);

    canvas.drawCircle(
      centreZone,
      largeur * 0.22,
      Paint()
        ..color = _menthe.withValues(alpha: 0.045)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      centreZone,
      largeur * 0.22,
      Paint()
        ..color = _menthe.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Itinéraire illustratif.
    final itineraire = Path()
      ..moveTo(largeur * 0.12, hauteur * 0.77)
      ..cubicTo(
        largeur * 0.28,
        hauteur * 0.72,
        largeur * 0.24,
        hauteur * 0.55,
        largeur * 0.40,
        hauteur * 0.54,
      )
      ..cubicTo(
        largeur * 0.55,
        hauteur * 0.53,
        largeur * 0.53,
        hauteur * 0.38,
        largeur * 0.61,
        hauteur * 0.43,
      );

    canvas.drawPath(
      itineraire,
      Paint()
        ..color = _menthe.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = largeur * 0.035,
    );
    canvas.drawPath(
      itineraire,
      Paint()
        ..color = _menthe.withValues(alpha: 0.80)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = largeur * 0.010,
    );

    canvas.drawCircle(
      Offset(largeur * 0.12, hauteur * 0.77),
      largeur * 0.017,
      Paint()..color = _menthe,
    );

    // Quelques points lumineux pour donner de la profondeur à la carte.
    final points = <Offset>[
      Offset(largeur * 0.17, hauteur * 0.36),
      Offset(largeur * 0.86, hauteur * 0.28),
      Offset(largeur * 0.82, hauteur * 0.64),
      Offset(largeur * 0.35, hauteur * 0.83),
      Offset(largeur * 0.27, hauteur * 0.17),
    ];

    for (var index = 0; index < points.length; index++) {
      canvas.drawCircle(
        points[index],
        largeur * (index.isEven ? 0.007 : 0.005),
        Paint()..color = Colors.white.withValues(alpha: 0.25),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CarteGpsPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Logo animé du traceur
// ---------------------------------------------------------------------------

class _Logo extends StatefulWidget {
  final double size;

  const _Logo({this.size = 58});

  @override
  State<_Logo> createState() => _LogoState();
}

class _LogoState extends State<_Logo> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Traceur',
      image: true,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final progression = _controller.value;
            final tailleCentre = widget.size * 0.62;

            return Stack(
              alignment: Alignment.center,
              children: [
                _onde(progression),
                _onde((progression + 0.5) % 1.0),
                Container(
                  width: tailleCentre,
                  height: tailleCentre,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Colors.white, Color(0xFFDDF5E7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.20),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: widget.size * 0.45,
                    height: widget.size * 0.45,
                    child: CustomPaint(
                      painter: _TraceurGpsPainter(
                        progress: progression,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _onde(double progression) {
    final taille = widget.size * (0.62 + 0.38 * progression);

    return Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.30 * (1 - progression)),
          width: 1.2,
        ),
      ),
    );
  }
}

class _TraceurGpsPainter extends CustomPainter {
  const _TraceurGpsPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;

    // Sangle du collier.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.02, s * 0.62, s * 0.96, s * 0.16),
        Radius.circular(s * 0.05),
      ),
      Paint()..color = const Color(0xFFBFE9D3),
    );

    final couture = Paint()
      ..color = _vert.withValues(alpha: 0.55)
      ..strokeWidth = 1.1;

    for (var x = s * 0.07; x < s * 0.95; x += s * 0.08) {
      if (x > s * 0.26 && x < s * 0.74) continue;

      canvas.drawLine(
        Offset(x, s * 0.70),
        Offset(x + s * 0.04, s * 0.70),
        couture,
      );
    }

    // Boîtier.
    final boitier = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.30, s * 0.40, s * 0.40, s * 0.44),
      Radius.circular(s * 0.10),
    );

    canvas.drawRRect(
      boitier,
      Paint()..color = _vertFonce,
    );

    // Capteur GPS.
    final centre = Offset(s * 0.50, s * 0.63);

    canvas.drawCircle(
      centre,
      s * 0.115,
      Paint()..color = _vert,
    );
    canvas.drawCircle(
      centre,
      s * 0.115,
      Paint()
        ..color = _menthe
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.025,
    );
    canvas.drawCircle(
      centre,
      s * 0.035,
      Paint()..color = Colors.white,
    );

    // Voyant.
    canvas.drawCircle(
      Offset(s * 0.62, s * 0.47),
      s * 0.024,
      Paint()..color = _menthe,
    );

    // Antenne.
    final pointe = Offset(s * 0.50, s * 0.27);

    canvas.drawLine(
      Offset(s * 0.50, s * 0.40),
      pointe,
      Paint()
        ..color = _vertFonce
        ..strokeWidth = s * 0.04
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      pointe,
      s * 0.04,
      Paint()..color = _vertFonce,
    );

    // Ondes du signal.
    const rayons = [0.12, 0.20, 0.28];

    for (var index = 0; index < rayons.length; index++) {
      final phase = (progress * rayons.length - index) % rayons.length;
      final intensite =
          0.30 + 0.70 * (1 - (phase / 1.3).clamp(0.0, 1.0));

      canvas.drawArc(
        Rect.fromCircle(
          center: pointe,
          radius: s * rayons[index],
        ),
        -math.pi * 0.80,
        math.pi * 0.60,
        false,
        Paint()
          ..color = _vert.withValues(alpha: intensite)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.034
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TraceurGpsPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}