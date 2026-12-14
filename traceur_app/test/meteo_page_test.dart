import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/locale_controller.dart';
import 'package:traceur_app/meteo_page.dart';
import 'package:traceur_app/meteo_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const preferenceChannel = MethodChannel('traceur_app/offline_storage');

  testWidgets('affiche la météo du jour après la demande de localisation', (
    tester,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(preferenceChannel, (call) async {
      if (call.method == 'writePreferenceString') return null;
      throw MissingPluginException('Méthode inattendue.');
    });
    await appLocaleController.changer('fr');
    addTearDown(() async {
      await appLocaleController.changer('fr');
      messenger.setMockMethodCallHandler(preferenceChannel, null);
    });

    final service = MeteoService.pourTests(
      chargerPosition: () async =>
          const CoordonneesMeteo(latitude: 36.8, longitude: 10.1),
      envoyerRequete: (_) async => http.Response(
        jsonEncode({
          'current': {
            'time': '2026-11-27T16:00',
            'temperature_2m': 18.4,
            'apparent_temperature': 17.8,
            'relative_humidity_2m': 62,
            'is_day': 1,
            'precipitation': 0.1,
            'weather_code': 2,
            'wind_speed_10m': 12.5,
          },
          'daily': {
            'weather_code': [2],
            'temperature_2m_max': [20.0],
            'temperature_2m_min': [11.0],
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );

    await tester.pumpWidget(
      ListenableBuilder(
        listenable: appLocaleController,
        builder: (context, _) => MaterialApp(
          locale: appLocaleController.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MeteoPage(service: service),
        ),
      ),
    );

    expect(find.text('Activer la localisation'), findsOneWidget);
    await tester.tap(find.text('Activer la localisation'));
    await tester.pumpAndSettle();

    expect(find.text('Partiellement nuageux'), findsOneWidget);
    expect(find.text('62%'), findsOneWidget);
    expect(find.text('Actualiser'), findsOneWidget);

    await tester.tap(find.byTooltip('Choisir la langue'));
    await tester.pumpAndSettle();
    expect(find.text('طقس اليوم'), findsOneWidget);
    expect(find.text('غائم جزئيًا'), findsOneWidget);

    await tester.tap(find.byTooltip('اختيار اللغة'));
    await tester.pumpAndSettle();
    expect(find.text('Météo aujourd’hui'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
