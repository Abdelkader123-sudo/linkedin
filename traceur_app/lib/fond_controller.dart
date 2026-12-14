import 'package:flutter/material.dart';

import 'native/canaux.dart';

class FondController extends ValueNotifier<bool> {
  FondController() : super(false);

  static const _clePreference = 'image_naturelle';

  Future<void> charger() async {
    value = await CanauxNatifs.lirePreferenceBoolean(_clePreference) ?? false;
  }

  Future<void> basculer() async {
    final prochaineValeur = !value;
    await CanauxNatifs.ecrirePreferenceBoolean(_clePreference, prochaineValeur);
    value = prochaineValeur;
  }
}

/// Affichage de l'image de fond partagé et mémorisé sur cet appareil.
final imageNaturelle = FondController();
