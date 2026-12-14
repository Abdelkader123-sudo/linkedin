import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/accueil_page.dart';
import 'package:traceur_app/login_page.dart';

void main() {
  testWidgets('welcome page draws features and keeps the login action', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: AccueilPage(
          versApplication: () => const Scaffold(body: Text('Application')),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('TRACEUR'), findsOneWidget);
    expect(find.text('Localisation en direct'), findsOneWidget);
    expect(find.text('Zone de sécurité'), findsOneWidget);
    expect(find.text('Alertes instantanées'), findsOneWidget);
    expect(find.text('Historique des trajets'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Commencer'));
    await tester.tap(find.text('Commencer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('welcome page adapts to narrow phones without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: AccueilPage(
          versApplication: () => const Scaffold(body: Text('Application')),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('TRACEUR'), findsOneWidget);
    expect(find.text('Zone de sécurité'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
