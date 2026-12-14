import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:traceur_app/ble_identification_page.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('affiche le formulaire compact et garde sa validation', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const IdentifierCollierPage(animalIds: [], animalInfos: {}),
      ),
    );
    await tester.pumpAndSettle();

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, const Color(0xFFF2F7F4));
    expect(find.byType(Image), findsNothing);
    expect(find.text('Identifier un collier'), findsOneWidget);
    expect(find.text('Localisez votre collier facilement'), findsOneWidget);
    expect(find.text('Identification Bluetooth'), findsOneWidget);
    expect(find.byTooltip('Bluetooth en attente'), findsOneWidget);
    expect(find.text('Exemple : 50'), findsOneWidget);
    expect(find.text('Rechercher le collier'), findsOneWidget);
    expect(find.text('Aucun collier détecté'), findsNothing);

    final champ = tester.widget<TextField>(
      find.descendant(
        of: find.byType(TextFormField),
        matching: find.byType(TextField),
      ),
    );
    expect(champ.keyboardType, TextInputType.number);

    await tester.tap(find.text('Rechercher le collier'));
    await tester.pumpAndSettle();

    expect(find.text('Saisissez un numéro de 0 à 999.'), findsOneWidget);
    expect(find.text('Recherche du collier en cours…'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
