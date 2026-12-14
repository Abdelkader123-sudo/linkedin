import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'theme_controller.dart';

class ThemeModeToggleOverlay extends StatefulWidget {
  const ThemeModeToggleOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<ThemeModeToggleOverlay> createState() => _ThemeModeToggleOverlayState();
}

class _ThemeModeToggleOverlayState extends State<ThemeModeToggleOverlay> {
  static const _boutonTaille = 48.0;
  static const _marge = 8.0;
  static const _espaceInitial = 88.0;

  Offset? _position;

  Offset _bornerPosition({
    required Offset position,
    required double largeur,
    required double hauteur,
    required EdgeInsets padding,
    required EdgeInsets viewInsets,
  }) {
    final minX = padding.left + _marge;
    final maxX = largeur - padding.right - _boutonTaille - _marge;
    final minY = padding.top + _marge;
    final basOccupe = viewInsets.bottom > 0
        ? viewInsets.bottom
        : padding.bottom;
    final maxY = hauteur - basOccupe - _boutonTaille - _marge;

    return Offset(
      position.dx.clamp(minX, maxX).toDouble(),
      position.dy.clamp(minY, maxY).toDouble(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        Overlay(
          initialEntries: [
            OverlayEntry(
              builder: (context) => LayoutBuilder(
                builder: (context, constraints) {
                  final largeur = constraints.maxWidth;
                  final hauteur = constraints.maxHeight;
                  final positionInitiale = Offset(
                    largeur - _boutonTaille - 16,
                    hauteur -
                        mediaQuery.viewInsets.bottom -
                        mediaQuery.padding.bottom -
                        _espaceInitial -
                        _boutonTaille,
                  );
                  final position = _bornerPosition(
                    position: _position ?? positionInitiale,
                    largeur: largeur,
                    hauteur: hauteur,
                    padding: mediaQuery.padding,
                    viewInsets: mediaQuery.viewInsets,
                  );

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned(
                        left: position.dx,
                        top: position.dy,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanUpdate: (details) {
                            setState(() {
                              _position = _bornerPosition(
                                position: position + details.delta,
                                largeur: largeur,
                                hauteur: hauteur,
                                padding: mediaQuery.padding,
                                viewInsets: mediaQuery.viewInsets,
                              );
                            });
                          },
                          child: const SizedBox(
                            width: _boutonTaille,
                            height: _boutonTaille,
                            child: Center(child: _ThemeModeToggleButton()),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ThemeModeToggleButton extends StatelessWidget {
  const _ThemeModeToggleButton();

  Future<void> _changer(BuildContext context, ThemeMode mode) async {
    final messenger = ScaffoldMessenger.of(context);
    final arabe = Localizations.localeOf(context).languageCode == 'ar';
    try {
      await appThemeController.changer(mode);
    } on PlatformException {
      _afficherErreur(messenger, arabe);
    } on MissingPluginException {
      _afficherErreur(messenger, arabe);
    }
  }

  void _afficherErreur(ScaffoldMessengerState messenger, bool arabe) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          arabe ? 'تعذّر حفظ المظهر.' : 'Impossible d’enregistrer le thème.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeController,
      builder: (context, mode, _) {
        final versModeClair = mode == ThemeMode.dark;
        final loc = AppLocalizations.of(context)!;
        return Semantics(
          button: true,
          label: versModeClair ? loc.settingsThemeLight : loc.settingsThemeDark,
          child: IconButton.filledTonal(
            onPressed: () => _changer(
              context,
              versModeClair ? ThemeMode.light : ThemeMode.dark,
            ),
            icon: Icon(
              versModeClair
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
        );
      },
    );
  }
}
