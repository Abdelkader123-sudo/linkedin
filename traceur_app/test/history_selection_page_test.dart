import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/main.dart' show HistoriqueSelectionPage;
import 'package:traceur_app/services/history_animal_card.dart';
import 'package:traceur_app/ws_service.dart';

void main() {
  testWidgets('la recherche filtre les colliers sur petit écran', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = WsService()
      ..positions.addAll({
        'cow01': <String, dynamic>{},
        'cow02': <String, dynamic>{},
      });
    addTearDown(service.dispose);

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
        home: HistoriqueSelectionPage(service: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HistoryAnimalCard), findsNWidgets(2));
    expect(find.byTooltip('Filtrer les animaux'), findsNothing);
    await tester.enterText(find.byType(TextField), 'cow02');
    await tester.pumpAndSettle();

    expect(find.byType(HistoryAnimalCard), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(HistoryAnimalCard),
        matching: find.text('cow02'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(HistoryAnimalCard),
        matching: find.text('cow01'),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
