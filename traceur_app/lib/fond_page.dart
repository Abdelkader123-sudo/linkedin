import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'fond_controller.dart';

/// Fond partagé des pages : suit la couleur de fond du thème actif.
class FondPage extends StatelessWidget {
  const FondPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: child,
  );
}

/// Panneau à poser autour d'un contenu qui se trouve directement sur le fond
/// (tableau, liste, texte). En affichage naturel, il prend un fond blanc
/// translucide pour que le texte reste toujours lisible ; en affichage atténué,
/// il reste transparent (rendu d'origine).
///
///   PanneauLisible(child: tableau)
class PanneauLisible extends StatelessWidget {
  const PanneauLisible({
    super.key,
    required this.child,
    this.rayon = 20,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double rayon;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: imageNaturelle,
      builder: (context, naturelle, _) {
        final palette = FermePalette.of(context);
        final modeSombre = Theme.of(context).brightness == Brightness.dark;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: padding,
          decoration: BoxDecoration(
            color: (modeSombre ? palette.surface : Colors.white).withValues(
              alpha: naturelle ? 0.90 : 0.0,
            ),
            borderRadius: BorderRadius.circular(rayon),
          ),
          child: child,
        );
      },
    );
  }
}
