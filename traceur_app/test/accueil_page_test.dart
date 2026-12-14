import 'package:flutter/material.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/locale_controller.dart';
import 'package:traceur_app/login_page.dart';

const _vert = Color(0xFF15945A);
const _vertClair = Color(0xFF28C77A);
const _vertFonce = Color(0xFF073B2B);
const _fond = Color(0xFFF3F7F5);
const _texte = Color(0xFF14251D);
const _texteSec = Color(0xFF718078);
const _bordure = Color(0xFFE5EDE8);

class AccueilPage extends StatelessWidget {
  final Widget Function() versApplication;
  const AccueilPage({super.key, required this.versApplication});

  void _commencer(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => LoginPage(versApplication: versApplication),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final items = <_Fonction>[
      _Fonction(Icons.my_location_rounded, loc.liveLocation,
          loc.liveLocationDescription, const Color(0xFF168B58), const Color(0xFFE5F6EC)),
      _Fonction(Icons.shield_rounded, loc.securityZone,
          loc.securityZoneDescription, const Color(0xFF4776C7), const Color(0xFFEAF0FC)),
      _Fonction(Icons.notifications_active_rounded, loc.instantAlerts,
          loc.instantAlertsDescription, const Color(0xFFD18B32), const Color(0xFFFFF3E2)),
      _Fonction(Icons.route_rounded, loc.routeHistory,
          loc.routeHistoryDescription, const Color(0xFF8060C5), const Color(0xFFF0EBFA)),
    ];

    return Scaffold(
      backgroundColor: _fond,
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _Entete(loc: loc)),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                  sliver: SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 700),
                        child: Column(
                          children: [
                            _intro(loc),
                            const SizedBox(height: 16),
                            for (var i = 0; i < items.length; i += 2)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(child: _Carte(f: items[i], index: i)),
                                      const SizedBox(width: 12),
                                      Expanded(child: _Carte(f: items[i + 1], index: i + 1)),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _barreAction(context, loc),
        ],
      ),
    );
  }

  Widget _intro(AppLocalizations loc) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _bordure),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF163B28).withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
                color: Color(0xFFE5F6EC), shape: BoxShape.circle),
            child: const Icon(Icons.route_rounded, color: _vert),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(loc.appRoleDescription,
                style: const TextStyle(
                    color: _texte, fontSize: 14, height: 1.5, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  Widget _barreAction(BuildContext context, AppLocalizations loc) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF163B28).withValues(alpha: 0.08),
            blurRadius: 22,
            offset: const Offset(0, -7),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_vert, _vertClair]),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: _vert.withValues(alpha: 0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: () => _commencer(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(loc.start,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(width: 10),
                      const Icon(Icons.arrow_forward_rounded, size: 21),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_outline_rounded, size: 14, color: _texteSec),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(loc.authorizedAccess,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: _texteSec, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────── EN-TÊTE ─────────────
class _Entete extends StatelessWidget {
  final AppLocalizations loc;
  const _Entete({required this.loc});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return SizedBox(
      height: 300 + top,
      child: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_vertFonce, Color(0xFF0E7A4B), _vertClair],
                ),
              ),
            ),
          ),
          Positioned.fill(child: CustomPaint(painter: _CollinesPainter())),
          // Radar + pin
          Positioned(right: 26, top: top + 66, child: _radar()),
          // Vache
          const Positioned(
            right: 34,
            bottom: 46,
            child: Text('🐄', style: TextStyle(fontSize: 46)),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, top + 14, 20, 54),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                      ),
                      child: const Icon(Icons.satellite_alt_rounded, color: Colors.white),
                    ),
                    const Spacer(),
                    _choixLangue(context),
                  ],
                ),
                const Spacer(),
                const Text('TRACEUR',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4)),
                const SizedBox(height: 6),
                Text(loc.trackingByGps.toUpperCase(),
                    style: const TextStyle(
                        color: Color(0xFFD7F7E5),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _radar() {
    Widget cercle(double d, double a) => Container(
          width: d,
          height: d,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: a), width: 1.5),
          ),
        );
    return SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          cercle(120, 0.15),
          cercle(92, 0.25),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _vertFonce,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25), blurRadius: 14),
              ],
            ),
            child: const Icon(Icons.location_on_rounded, color: Colors.white, size: 34),
          ),
        ],
      ),
    );
  }

  Widget _choixLangue(BuildContext context) {
    final langue = Localizations.localeOf(context).languageCode;
    PopupMenuItem<String> item(String code, String label) => PopupMenuItem<String>(
          value: code,
          child: Row(children: [
            Icon(langue == code ? Icons.check_circle_rounded : Icons.language,
                color: _vert),
            const SizedBox(width: 10),
            Text(label),
          ]),
        );
    return PopupMenuButton<String>(
      tooltip: loc.languageSelection,
      onSelected: appLocaleController.changer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (_) => [
        item('fr', loc.languageFrenchOption),
        item('ar', loc.languageArabicOption),
      ],
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: const Icon(Icons.language_rounded, color: Colors.white),
      ),
    );
  }
}

class _CollinesPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p1 = Paint()..color = Colors.white.withValues(alpha: 0.12);
    c.drawPath(
      Path()
        ..moveTo(0, s.height * 0.66)
        ..quadraticBezierTo(s.width * 0.3, s.height * 0.5, s.width * 0.6, s.height * 0.74)
        ..quadraticBezierTo(s.width * 0.85, s.height * 0.88, s.width, s.height * 0.64)
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close(),
      p1,
    );
    c.drawPath(
      Path()
        ..moveTo(0, s.height * 0.92)
        ..quadraticBezierTo(s.width * 0.5, s.height * 0.78, s.width, s.height * 0.94)
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close(),
      Paint()..color = _fond,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ───────────── CARTES ─────────────
class _Fonction {
  final IconData icone;
  final String titre, description;
  final Color couleur, fond;
  const _Fonction(this.icone, this.titre, this.description, this.couleur, this.fond);
}

class _Carte extends StatelessWidget {
  final _Fonction f;
  final int index;
  const _Carte({required this.f, required this.index});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 500 + index * 120),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 20 * (1 - v)), child: child),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _bordure),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF163B28).withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(color: f.fond, shape: BoxShape.circle),
              child: Icon(f.icone, color: f.couleur, size: 25),
            ),
            const SizedBox(height: 14),
            Text(f.titre,
                style: const TextStyle(
                    color: _texte, fontSize: 15, height: 1.25, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(f.description,
                style: const TextStyle(color: _texteSec, fontSize: 12.5, height: 1.45)),
            const SizedBox(height: 12),
            Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                  color: f.couleur, borderRadius: BorderRadius.circular(10)),
            ),
          ],
        ),
      ),
    );
  }
}