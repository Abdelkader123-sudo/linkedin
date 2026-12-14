import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/theme_controller.dart';
import 'package:traceur_app/theme_toggle_button.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('traceur_app/offline_storage');
  bool? preference;

  setUp(() {
    preference = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'readPreferenceBoolean':
              return preference;
            case 'writePreferenceBoolean':
              preference =
                  (call.arguments as Map<Object?, Object?>)['value'] as bool;
              return null;
            default:
              throw MissingPluginException('Méthode inattendue.');
          }
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('le choix clair/sombre est chargé et mémorisé', () async {
    final controller = ThemeController();
    addTearDown(controller.dispose);

    await controller.charger();
    expect(controller.value, ThemeMode.light);

    await controller.changer(ThemeMode.dark);
    expect(controller.value, ThemeMode.dark);
    expect(preference, isTrue);

    final restored = ThemeController();
    addTearDown(restored.dispose);
    await restored.charger();
    expect(restored.value, ThemeMode.dark);

    await restored.changer(ThemeMode.light);
    expect(preference, isFalse);
  });

  testWidgets('le bouton partagé bascule le thème sur chaque route', (
    tester,
  ) async {
    appThemeController.value = ThemeMode.light;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) =>
            ThemeModeToggleOverlay(child: child ?? const SizedBox.shrink()),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(body: Text('Autre page')),
                ),
              ),
              child: const Text('Ouvrir une autre page'),
            ),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pumpAndSettle();
    expect(appThemeController.value, ThemeMode.dark);
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);

    final positionInitiale = tester.getCenter(
      find.byIcon(Icons.light_mode_outlined),
    );
    await tester.drag(
      find.byIcon(Icons.light_mode_outlined),
      const Offset(-280, -180),
    );
    await tester.pumpAndSettle();
    final positionDeplacee = tester.getCenter(
      find.byIcon(Icons.light_mode_outlined),
    );
    expect(positionDeplacee.dx, lessThan(positionInitiale.dx));
    expect(positionDeplacee.dy, lessThan(positionInitiale.dy));

    await tester.tap(find.text('Ouvrir une autre page'));
    await tester.pumpAndSettle();
    expect(find.text('Autre page'), findsOneWidget);
    expect(find.bySemanticsLabel('Clair'), findsOneWidget);
    expect(
      tester.getCenter(find.byIcon(Icons.light_mode_outlined)),
      positionDeplacee,
    );
    expect(appThemeController.value, ThemeMode.dark);
  });
}
