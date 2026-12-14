import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/fond_page.dart';
import 'package:traceur_app/sante_page.dart';
import 'package:traceur_app/ws_service.dart';

void main() {
  testWidgets('la page santé affiche son état vide sans animaux en cache', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SantePage(service: WsService()),
      ),
    );

    expect(find.text('Santé des animaux'), findsOneWidget);
    expect(find.byType(FondPage), findsOneWidget);
    expect(find.byTooltip('Synchroniser'), findsNothing);
    expect(find.text('Aucun animal suivi.'), findsOneWidget);
    expect(
      find.text(
        'Hors connexion : les données en cache sont affichées. '
        'Les soins saisis seront synchronisés au retour du réseau.',
      ),
      findsNothing,
    );
  });
}
