import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/tableau_bord_page.dart';
import 'package:traceur_app/ws_service.dart';

void main() {
  testWidgets('le tableau de bord présente les groupes et ouvre la carte', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = WsService()
      ..troupeau = {
        'statut': 'ok',
        'grand_troupeau': {
          'nb_animaux': 4,
          'animaux': ['collier01', 'collier02', 'collier03', 'collier04'],
        },
        'autres_groupes': [
          {
            'type': 'individuel',
            'depasse_seuil': true,
            'ecart_m': 706.2,
            'zone': {
              'nb_animaux': 1,
              'animaux': ['collier15'],
            },
          },
        ],
      };
    addTearDown(service.dispose);
    String? destination;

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
        home: TableauDeBordPage(
          service: service,
          pagesDisponibles: const {'alerts', 'herds', 'map', 'settings'},
          onNavigate: (id) => destination = id,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bonjour !'), findsOneWidget);
    expect(find.text('collier01'), findsOneWidget);
    expect(find.text('Animal isolé'), findsOneWidget);
    expect(find.text('À 706.2 m du grand troupeau'), findsOneWidget);

    final boutonCarte = find.byTooltip('Carte');
    await tester.drag(
      find.byType(CustomScrollView),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    await tester.tap(boutonCarte);
    expect(destination, 'map');
  });
}
