import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/troupeaux_page.dart';
import 'package:traceur_app/ws_service.dart';

void main() {
  testWidgets('affiche les identifiants et permet de dérouler la liste', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = WsService()
      ..troupeau = {
        'statut': 'ok',
        'animaux_actifs': 8,
        'grand_troupeau': {
          'nb_animaux': 7,
          'animaux': List.generate(7, (index) => 'MAIN-${index + 1}'),
        },
        'autres_groupes': [
          {
            'type': 'individuel',
            'depasse_seuil': false,
            'ecart_m': 20,
            'zone': {
              'nb_animaux': 1,
              'animaux': ['ISO-42'],
            },
          },
        ],
      };
    addTearDown(service.dispose);

    await tester.pumpWidget(_app(service, locale: const Locale('fr')));
    await tester.pumpAndSettle();

    expect(find.text('Le plus grand groupe'), findsOneWidget);
    expect(find.text('Identifiants des animaux'), findsNothing);
    expect(find.text('Sous le seuil'), findsNothing);
    expect(find.text('Voir les animaux'), findsNothing);
    expect(find.text('MAIN-1'), findsOneWidget);
    expect(find.text('MAIN-6'), findsOneWidget);
    expect(find.text('MAIN-7'), findsNothing);
    expect(find.text('ISO-42'), findsOneWidget);

    await tester.tap(find.text('Afficher les 7 animaux'));
    await tester.pumpAndSettle();

    expect(find.text('MAIN-7'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('affiche les données réelles et relie les actions du troupeau', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = WsService()
      ..troupeau = {
        'statut': 'ok',
        'animaux_actifs': 9,
        'grand_troupeau': {
          'nb_animaux': 5,
          'animaux': ['a', 'b', 'c', 'd', 'e'],
        },
        'autres_groupes': [
          {
            'type': 'individuel',
            'depasse_seuil': true,
            'ecart_m': 706.2,
            'zone': {
              'nb_animaux': 1,
              'animaux': ['f'],
            },
          },
          {
            'type': 'groupe',
            'depasse_seuil': false,
            'ecart_m': 40,
            'zone': {
              'nb_animaux': 2,
              'animaux': ['g', 'h'],
            },
          },
          {
            'type': 'individuel',
            'depasse_seuil': true,
            'ecart_m': 600,
            'zone': {
              'nb_animaux': 1,
              'animaux': ['i'],
            },
          },
        ],
      };
    addTearDown(service.dispose);
    String? destination;

    await tester.pumpWidget(
      _app(
        service,
        locale: const Locale('fr'),
        onAlerts: () => destination = 'alerts',
        onLanguageChange: () => destination = 'language',
        onAnimals: () => destination = 'animals',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gestion intelligente de vos animaux'), findsOneWidget);
    expect(find.text('Animaux actifs'), findsOneWidget);
    expect(find.text('Groupes à surveiller'), findsNWidgets(2));
    expect(find.text('À risque'), findsNWidgets(2));
    expect(find.text('9'), findsOneWidget);
    expect(find.text('Moutons'), findsNothing);
    expect(find.text('Chèvres'), findsNothing);
    final groupePrioritaire = find.text('À 706.2 m du grand troupeau');
    final secondGroupe = find.text('À 600 m du grand troupeau');
    expect(groupePrioritaire, findsOneWidget);
    expect(secondGroupe, findsOneWidget);
    expect(
      tester.getTopLeft(groupePrioritaire).dy,
      lessThan(tester.getTopLeft(secondGroupe).dy),
    );

    await tester.tap(find.text('Groupes à surveiller').first);
    expect(destination, 'alerts');
    await tester.tap(find.text('Animaux actifs'));
    expect(destination, 'animals');

    await tester.tap(find.byTooltip('Langue'));
    expect(destination, 'language');
    expect(find.byTooltip('Alertes'), findsNothing);

    expect(find.text('Voir sur la carte'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la page reste sans débordement en arabe sur petit écran', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = WsService()
      ..troupeau = {
        'statut': 'ok',
        'animaux_actifs': 2,
        'grand_troupeau': {
          'nb_animaux': 2,
          'animaux': ['a', 'b'],
        },
        'autres_groupes': const [],
      };
    addTearDown(service.dispose);

    await tester.pumpWidget(_app(service, locale: const Locale('ar')));
    await tester.pumpAndSettle();

    expect(find.text('القطعان'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Widget _app(
  WsService service, {
  required Locale locale,
  VoidCallback? onAlerts,
  VoidCallback? onLanguageChange,
  VoidCallback? onAnimals,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: TroupeauxPage(
      service: service,
      onNotifications: onAlerts,
      onChangerLangue: onLanguageChange,
      onVoirDetails: onAnimals,
    ),
  );
}
