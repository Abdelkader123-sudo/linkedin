import 'package:flutter/material.dart';

import 'native/canaux.dart';

class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController() : super(ThemeMode.light);

  static const _clePreference = 'theme_sombre';

  Future<void> charger() async {
    final sombre =
        await CanauxNatifs.lirePreferenceBoolean(_clePreference) ?? false;
    value = sombre ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> changer(ThemeMode mode) async {
    if (mode == ThemeMode.system) {
      throw ArgumentError.value(
        mode,
        'mode',
        'Le mode système n’est pas pris en charge.',
      );
    }
    if (value == mode) return;

    await CanauxNatifs.ecrirePreferenceBoolean(
      _clePreference,
      mode == ThemeMode.dark,
    );
    value = mode;
  }
}

final appThemeController = ThemeController();
