// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:traceur_app/animaux_page.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/locale_controller.dart';
import 'package:traceur_app/main.dart';
import 'package:traceur_app/ws_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('traceur_app/offline_storage');

  testWidgets('la page animaux permet de basculer du français à l’arabe', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'writePreferenceString') return null;
          throw MissingPluginException('Méthode inattendue.');
        });
    addTearDown(() async {
      await appLocaleController.changer('fr');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });
    await appLocaleController.changer('fr');

    await tester.pumpWidget(
      ListenableBuilder(
        listenable: appLocaleController,
        builder: (context, _) => MaterialApp(
          locale: appLocaleController.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: AnimauxPage(service: WsService()),
        ),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('Choisir la langue'), findsOneWidget);
    await tester.tap(find.byTooltip('Choisir la langue'));
    await tester.pump();

    expect(appLocaleController.locale.languageCode, 'ar');
    expect(find.byTooltip('اختيار اللغة'), findsOneWidget);
    expect(find.text('متابعة الحيوانات'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('le bouton Nouveau client est caché avant cinq appuis', (
    WidgetTester tester,
  ) async {
    final preferences = <String, String>{'langue': 'fr'};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final arguments = Map<Object?, Object?>.from(call.arguments as Map);
          final key = arguments['key'] as String;
          if (call.method == 'readPreferenceString') return preferences[key];
          if (call.method == 'writePreferenceString') {
            preferences[key] = arguments['value'] as String;
            return null;
          }
          throw MissingPluginException('Méthode inattendue.');
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    final localeController = LocaleController();
    await localeController.charger();

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: TraceurApp(localeController: localeController),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('TRACEUR'), findsOneWidget);
    await tester.tap(find.text('Commencer'));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.text('Mot de passe'), findsOneWidget);
    expect(find.text('Nouveau client'), findsNothing);
    for (var i = 0; i < 5; i++) {
      await tester.tapAt(const Offset(20, 200));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -600),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Nouveau client'), findsOneWidget);
  });

  testWidgets('la navigation latérale se masque et se rouvre par glissement', (
    WidgetTester tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'loadMapTile') return null;
          throw MissingPluginException('Méthode inattendue.');
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    Future<void> attendreAnimation() =>
        tester.pump(const Duration(milliseconds: 300));

    final service = WsService();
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
        home: EcranPrincipal(service: service),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('Notifications'), findsOneWidget);
    expect(find.byTooltip('Réglages'), findsOneWidget);

    final boutonMasquer = find.byTooltip('Masquer la navigation');
    expect(boutonMasquer, findsOneWidget);
    await tester.tap(boutonMasquer);
    await attendreAnimation();
    final boutonAfficher = find.byTooltip('Afficher la navigation');
    expect(boutonAfficher, findsOneWidget);
    expect(tester.getTopLeft(boutonAfficher).dy, lessThan(100));
    expect(
      find.descendant(of: boutonAfficher, matching: find.byType(FilledButton)),
      findsOneWidget,
    );
    await tester.tap(boutonAfficher);
    await attendreAnimation();
    expect(boutonAfficher, findsNothing);

    await tester.dragFrom(const Offset(20, 300), const Offset(-80, 0));
    await attendreAnimation();
    await tester.dragFrom(const Offset(10, 300), const Offset(80, 0));
    await attendreAnimation();
    expect(boutonAfficher, findsNothing);
  });

  testWidgets('la navigation mobile regroupe les autres pages dans Plus', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'loadMapTile') return null;
          throw MissingPluginException('Méthode inattendue.');
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    Future<void> attendreTransition() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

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
        home: EcranPrincipal(service: WsService()),
      ),
    );
    await tester.pump();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'Carte' &&
            widget.properties.selected == true,
      ),
      findsOneWidget,
    );

    final carte = find.byTooltip('Carte');
    final troupeaux = find.byTooltip('Troupeaux');
    final plus = find.byTooltip('Plus');
    final alertes = find.byTooltip('Alertes');
    final animaux = find.byTooltip('Animaux');

    expect(
      find.descendant(of: plus, matching: find.text('Plus')),
      findsNothing,
    );
    expect(
      tester.getCenter(carte).dx,
      lessThan(tester.getCenter(troupeaux).dx),
    );
    expect(tester.getCenter(troupeaux).dx, lessThan(tester.getCenter(plus).dx));
    expect(tester.getCenter(plus).dx, lessThan(tester.getCenter(alertes).dx));
    expect(
      tester.getCenter(alertes).dx,
      lessThan(tester.getCenter(animaux).dx),
    );
    expect(find.byTooltip('Historique'), findsNothing);
    expect(
      find.descendant(of: plus, matching: find.byIcon(Icons.add_rounded)),
      findsOneWidget,
    );
    final iconePlus = find.descendant(
      of: plus,
      matching: find.byIcon(Icons.add_rounded),
    );
    final iconeCarte = find.descendant(of: carte, matching: find.byType(Icon));
    expect(tester.getSize(iconePlus), tester.getSize(iconeCarte.first));
    expect(
      tester.getTopLeft(iconePlus).dy,
      lessThan(tester.getTopLeft(iconeCarte.first).dy),
    );
    expect(find.byTooltip('Accueil'), findsNothing);
    await tester.tap(plus);
    await attendreTransition();

    final menuPlus = find.byType(BottomSheet);
    expect(
      find.descendant(of: menuPlus, matching: find.text('Plus')),
      findsNothing,
    );
    expect(
      find.descendant(of: menuPlus, matching: find.text('Troupeaux')),
      findsNothing,
    );
    expect(
      find.descendant(of: menuPlus, matching: find.text('Accueil')),
      findsNothing,
    );
    expect(
      find.descendant(
        of: menuPlus,
        matching: find.text('Tous vos outils au même endroit'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: menuPlus, matching: find.text('Météo aujourd’hui')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: menuPlus,
        matching: find.text('Consultez la météo du jour près de vous.'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: menuPlus,
        matching: find.text('GESTION DE L’ÉLEVAGE'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: menuPlus,
        matching: find.text('GESTION DE L’ACTIVITÉ'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: menuPlus, matching: find.text('Animaux')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: menuPlus, matching: find.text('Gérer vos animaux')),
      findsOneWidget,
    );
    await tester.drag(
      find.descendant(of: menuPlus, matching: find.byType(ListView)).first,
      const Offset(0, -360),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.descendant(
        of: menuPlus,
        matching: find.text('Assistant de la ferme'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: menuPlus,
        matching: find.text(
          'Posez des questions sur les statistiques de votre ferme.',
        ),
      ),
      findsOneWidget,
    );
    final fermerMenu = find.byTooltip('Fermer le menu');
    expect(fermerMenu, findsOneWidget);
    await tester.tap(fermerMenu);
    await attendreTransition();
    expect(find.byType(BottomSheet), findsNothing);

    await tester.tap(plus);
    await attendreTransition();
    final menuPlusReouvert = find.byType(BottomSheet);
    expect(
      find.descendant(of: menuPlusReouvert, matching: find.text('Réglages')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: menuPlusReouvert, matching: find.text('Santé')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: menuPlusReouvert, matching: find.text('Messages')),
      findsOneWidget,
    );
    final historiqueDansMenu = find.descendant(
      of: menuPlusReouvert,
      matching: find.text('Historique'),
    );
    expect(historiqueDansMenu, findsOneWidget);
    await tester.tap(historiqueDansMenu);
    await attendreTransition();
    expect(find.byType(HistoriqueSelectionPage), findsOneWidget);

    await tester.tap(plus);
    await attendreTransition();
    final assistantMenu = find.byType(BottomSheet);
    await tester.drag(
      find.descendant(of: assistantMenu, matching: find.byType(ListView)).first,
      const Offset(0, -360),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(
      find.descendant(
        of: assistantMenu,
        matching: find.text('Assistant de la ferme'),
      ),
    );
    await attendreTransition();
    expect(find.text('Assistant de la ferme'), findsOneWidget);
  });
}
