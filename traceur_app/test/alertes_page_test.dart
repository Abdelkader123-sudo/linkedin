import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/alertes_page.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/ws_service.dart';

void main() {
  testWidgets(
    'les alertes de faible sévérité sont surveillées sans catégorie info',
    (tester) async {
      final service = WsService();
      addTearDown(service.dispose);
      service.alertes = [
        {
          'animal_id': 'B-102',
          'type': 'immobilite',
          'severity': 'info',
          'timestamp': DateTime.now().toIso8601String(),
          'resolue': false,
        },
      ];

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
          home: AlertesPage(service: service),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Informations'), findsNothing);
      expect(find.text('Infos · 1'), findsNothing);
      expect(find.text('À surveiller · 1'), findsOneWidget);
      expect(find.text('B-102'), findsOneWidget);
      expect(find.text('Animal B-102'), findsNothing);
    },
  );

  testWidgets(
    'un animal peut afficher simultanément une alerte de pâture et de collier',
    (tester) async {
      final service = WsService()
        ..alertes = [
          {
            'animal_id': 'A-01',
            'type': 'hors_pature',
            'timestamp': DateTime.now().toIso8601String(),
            'resolue': false,
          },
          {
            'animal_id': 'A-01',
            'type': 'collier_silencieux',
            'timestamp': DateTime.now().toIso8601String(),
            'resolue': false,
          },
        ];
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
          home: AlertesPage(service: service),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('A-01'), findsOneWidget);
      expect(find.text('Animal sorti du pâturage'), findsOneWidget);
      expect(find.textContaining('Collier sans signal'), findsOneWidget);
      expect(find.text('Urgents · 1'), findsOneWidget);
      expect(find.text('À surveiller · 1'), findsOneWidget);

      await tester.tap(find.text('À surveiller · 1'));
      await tester.pumpAndSettle();

      expect(find.text('A-01'), findsOneWidget);
      expect(find.text('Animal sorti du pâturage'), findsOneWidget);
      expect(find.textContaining('Collier sans signal'), findsOneWidget);
    },
  );

  testWidgets(
    'la page distingue le suivi temps réel de la connexion générale',
    (tester) async {
      final service = WsService()
        ..connecte = true
        ..alertes = [
          {
            'animal_id': 'A-01',
            'type': 'hors_pature',
            'timestamp': DateTime.now().toIso8601String(),
            'resolue': false,
          },
        ];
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
          home: AlertesPage(service: service),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Actif'), findsOneWidget);
      expect(find.text('Interrompu'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('les compteurs et filtres restent utilisables sur petit écran', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = WsService()
      ..alertes = [
        {
          'animal_id': 'A-01',
          'type': 'hors_pature',
          'severity': 'critical',
          'timestamp': DateTime.now().toIso8601String(),
          'resolue': false,
        },
        {
          'animal_id': 'B-102',
          'type': 'immobilite',
          'severity': 'info',
          'timestamp': DateTime.now().toIso8601String(),
          'resolue': false,
        },
      ];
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
        home: AlertesPage(service: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Surveillance du troupeau'), findsOneWidget);
    expect(find.text('Urgents · 1'), findsOneWidget);
    expect(find.text('À surveiller · 1'), findsOneWidget);
    expect(
      find.text(
        'Le flux temps réel est interrompu : les positions et alertes peuvent ne pas être à jour.',
      ),
      findsOneWidget,
    );
    expect(find.text('Interrompu'), findsOneWidget);
    expect(find.text('A-01'), findsOneWidget);
    expect(find.text('B-102'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Urgents · 1'));
    await tester.pumpAndSettle();

    expect(find.text('A-01'), findsOneWidget);
    expect(find.text('B-102'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la page arabe tient sur un écran étroit', (tester) async {
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = WsService()
      ..alertes = [
        {
          'animal_id': 'COW-1082',
          'type': 'collier_silencieux',
          'severity': 'info',
          'timestamp': DateTime.now().toIso8601String(),
          'resolue': false,
        },
      ];
    addTearDown(service.dispose);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: AlertesPage(service: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('مراقبة القطيع'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
