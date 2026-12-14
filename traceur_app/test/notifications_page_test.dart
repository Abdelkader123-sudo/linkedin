import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/locale_controller.dart';
import 'package:traceur_app/notifications_page.dart';

void main() {
  const preferenceChannel = MethodChannel('traceur_app/offline_storage');

  testWidgets('la page notifications sépare la surveillance des messages', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final plateformePrecedente = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(preferenceChannel, (call) async {
          if (call.method == 'writePreferenceString') return null;
          throw MissingPluginException('Méthode inattendue.');
        });
    try {
      await appLocaleController.changer('fr');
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
          home: const NotificationsPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Choisir la langue'), findsOneWidget);
      expect(find.text('CENTRE DE CONTRÔLE'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Restez informé de votre troupeau'), findsOneWidget);
      expect(find.text('Surveillance du troupeau'), findsOneWidget);
      expect(find.text('Inactive'), findsOneWidget);
      expect(find.text('Durée de surveillance'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Notifications de messages'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Notifications de messages'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
      expect(
        tester
            .widget<DropdownButton<int>>(find.byType(DropdownButton<int>))
            .items!
            .map((item) => item.value)
            .toList(),
        [30, 60, 120, 240, 360],
      );

      await tester.tap(find.byTooltip('Choisir la langue'));
      await tester.pump();
      expect(appLocaleController.locale.languageCode, 'ar');
      expect(find.byTooltip('Choisir la langue'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await appLocaleController.changer('fr');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(preferenceChannel, null);
      debugDefaultTargetPlatformOverride = plateformePrecedente;
    }
  });
}
