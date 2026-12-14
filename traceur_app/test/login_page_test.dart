import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/login_page.dart';

Widget _testApp(Widget home) {
  return MaterialApp(
    locale: const Locale('fr'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: home,
  );
}

void main() {
  testWidgets('login page returns to the welcome page', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _testApp(
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LoginPage(
                    versApplication: () =>
                        const Scaffold(body: Text('Application')),
                  ),
                ),
              ),
              child: const Text('Ouvrir la connexion'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Ouvrir la connexion'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Accueil'));
    await tester.pumpAndSettle();

    expect(find.text('Ouvrir la connexion'), findsOneWidget);
  });

  testWidgets('five taps on the brand reveal client creation immediately', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _testApp(
        LoginPage(
          versApplication: () => const Scaffold(body: Text('Application')),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('TRACEUR'));
      await tester.pump(const Duration(milliseconds: 650));
    }

    expect(find.text('Nouveau client'), findsOneWidget);
    expect(
      tester.getCenter(find.text('Nouveau client')).dy,
      lessThan(tester.view.physicalSize.height),
    );
    final nouveauClientButton = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('Nouveau client'),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(nouveauClientButton.onPressed, isNotNull);
  });

  testWidgets(
    'login page uses the drawn landscape and responsive password form',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _testApp(
          LoginPage(
            versApplication: () => const Scaffold(body: Text('Application')),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Bienvenue'), findsOneWidget);
      expect(find.text('Mot de passe'), findsOneWidget);
      expect(
        find.text(
          'Saisissez votre mot de passe pour accéder au suivi de votre troupeau.',
        ),
        findsOneWidget,
      );
      expect(find.text('Connexion'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(
        tester
            .widget<Scaffold>(find.byType(Scaffold).first)
            .resizeToAvoidBottomInset,
        isNot(false),
      );

      final passwordField = tester.widget<TextField>(find.byType(TextField));
      expect(passwordField.obscureText, isTrue);
      await tester.tap(find.byTooltip('Afficher'));
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).obscureText,
        isFalse,
      );
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(320, 640);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(tester.takeException(), isNull);
    },
  );
}
