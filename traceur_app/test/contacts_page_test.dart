import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:traceur_app/auth_service.dart';
import 'package:traceur_app/contacts_pages.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/locale_controller.dart';

void main() {
  testWidgets('bascule la langue de la page Annuaire', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const preferenceChannel = MethodChannel('traceur_app/offline_storage');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(preferenceChannel, (call) async {
      if (call.method == 'writePreferenceString') return null;
      throw MissingPluginException('Méthode inattendue.');
    });
    addTearDown(() async {
      await appLocaleController.changer('fr');
      messenger.setMockMethodCallHandler(preferenceChannel, null);
    });
    await appLocaleController.changer('fr');

    await http.runWithClient(() async {
      await tester.pumpWidget(
        ListenableBuilder(
          listenable: appLocaleController,
          builder: (context, _) => MaterialApp(
            locale: appLocaleController.locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const AnnuaireTelephoniquePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Choisir la langue'), findsOneWidget);
      expect(find.text('Annuaire téléphonique'), findsOneWidget);

      await tester.tap(find.byTooltip('Choisir la langue'));
      await tester.pumpAndSettle();

      expect(appLocaleController.locale.languageCode, 'ar');
      expect(find.byTooltip('اختيار اللغة'), findsOneWidget);
      expect(find.text('دليل الهاتف'), findsOneWidget);
      expect(find.text('جهات اتصال المزرعة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, () => _client());
  });

  testWidgets('recherche les contacts par nom et numéro sans débordement', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await http.runWithClient(() async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const AnnuaireTelephoniquePage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Annuaire téléphonique'), findsOneWidget);
      expect(find.text('Mon numéro'), findsOneWidget);
      expect(
        find.text('Aucun numéro enregistré pour l’instant.'),
        findsOneWidget,
      );
      expect(find.text('Contacts de la ferme'), findsOneWidget);
      expect(find.text('Sami Ben Salah'), findsOneWidget);
      expect(find.text('Amel Trabelsi'), findsOneWidget);
      final couleursAvatar = tester
          .widgetList<CircleAvatar>(find.byType(CircleAvatar))
          .map((avatar) => avatar.backgroundColor)
          .toSet();
      expect(couleursAvatar, hasLength(2));

      await tester.enterText(find.byType(TextField), 'Sami');
      await tester.pumpAndSettle();
      expect(find.text('Sami Ben Salah'), findsOneWidget);
      expect(find.text('Amel Trabelsi'), findsNothing);

      await tester.enterText(find.byType(TextField), '9987');
      await tester.pumpAndSettle();
      expect(find.text('Sami Ben Salah'), findsOneWidget);
      expect(find.text('Amel Trabelsi'), findsNothing);
      expect(find.text('+216 22 9987 11'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'introuvable');
      await tester.pumpAndSettle();
      expect(find.text('Aucun résultat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, () => _client());
  });

  testWidgets('affiche proprement un annuaire sans contacts', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const AnnuaireTelephoniquePage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Aucun autre utilisateur n’a encore enregistré son numéro.'),
        findsOneWidget,
      );
    }, () => _client(contacts: const []));
  });

  testWidgets('exige un prix total positif pour le contrat de vente', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const FichesVentePage(),
      ),
    );
    await tester.pumpAndSettle();

    final champs = find.byType(TextFormField);
    expect(champs, findsNWidgets(5));
    expect(find.text('Prix total de la vente'), findsOneWidget);

    for (final entree in [
      (0, 'Vendeur'),
      (1, 'Acheteur'),
      (2, 'Animal-123'),
      (4, 'Tunis'),
    ]) {
      final champ = champs.at(entree.$1);
      await tester.ensureVisible(champ);
      await tester.enterText(champ, entree.$2);
    }

    final boutonGenerer = find.text('Générer le PDF');
    await tester.ensureVisible(boutonGenerer);
    await tester.tap(boutonGenerer);
    await tester.pumpAndSettle();
    expect(find.text('Saisissez un montant supérieur à zéro.'), findsOneWidget);

    final champPrix = champs.at(3);
    await tester.ensureVisible(champPrix);
    await tester.enterText(champPrix, '0');
    await tester.ensureVisible(boutonGenerer);
    await tester.tap(boutonGenerer);
    await tester.pumpAndSettle();
    expect(find.text('Saisissez un montant supérieur à zéro.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('modifie le numéro sans erreur Flutter', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      FlutterSecureStorage.setMockInitialValues({
        'session_token': 'access-token',
        'session_refresh_token': 'refresh-token',
        'session_user': jsonEncode({
          'id': 'user-1',
          'nom': 'Ben Salah',
          'prenom': 'Sami',
          'telephone': '22123456',
          'role': 'superadmin',
          'numero_client': '00000001',
          'biometrie_activee': false,
        }),
        'session_client_number': '00000001',
      });
      await AuthService.instance.restaurerSession();

      await http.runWithClient(() async {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('fr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const AnnuaireTelephoniquePage(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Modifier mon numéro'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);

        await tester.enterText(find.byType(TextFormField), '999001122');
        await tester.tap(find.text('Enregistrer'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('999001122'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }, () => _client());
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

MockClient _client({
  List<Map<String, String>> contacts = const [
    {
      'id': 'user-1',
      'nom': 'Ben Salah',
      'prenom': 'Sami',
      'telephone': '+216 22 9987 11',
    },
    {
      'id': 'user-2',
      'nom': 'Trabelsi',
      'prenom': 'Amel',
      'telephone': '+216 55 1200 34',
    },
  ],
}) => MockClient((request) async {
  if (request.method == 'PATCH' &&
      request.url.path.endsWith('/messagerie/annuaire/telephone')) {
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    return http.Response(
      jsonEncode({'telephone': body['telephone']}),
      200,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );
  }
  if (request.url.path.endsWith('/messagerie/annuaire')) {
    return http.Response(
      jsonEncode({'contacts': contacts}),
      200,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );
  }
  return http.Response('Not found', 404);
});
