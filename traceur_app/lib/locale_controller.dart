import 'package:flutter/material.dart';

import 'native/canaux.dart';

class LocaleController extends ChangeNotifier {
  LocaleController() : _locale = const Locale('fr');

  Locale _locale;
  Locale get locale => _locale;

  Future<void> charger() async {
    final code = await CanauxNatifs.lirePreferenceString('langue') ?? 'fr';
    _locale = _normaliserLocale(code);
    notifyListeners();
  }

  Future<void> changer(String code) async {
    final newLocale = _normaliserLocale(code);
    if (newLocale.languageCode == _locale.languageCode) {
      return;
    }
    _locale = newLocale;
    notifyListeners();

    await CanauxNatifs.ecrirePreferenceString('langue', newLocale.languageCode);
  }

  Locale _normaliserLocale(String code) {
    switch (code.toLowerCase()) {
      case 'ar':
        return const Locale('ar');
      case 'fr':
      default:
        return const Locale('fr');
    }
  }
}

final appLocaleController = LocaleController();
