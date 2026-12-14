import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:traceur_app/auth_service.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/offline_storage.dart';
import 'package:traceur_app/parametres_page.dart';
import 'package:traceur_app/theme_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'affiche les préférences et conserve le chargement et l’enregistrement',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        appThemeController.value = ThemeMode.light;
        FlutterSecureStorage.setMockInitialValues({
          'session_token': 'access-token',
          'session_refresh_token': 'refresh-token',
          'session_user': jsonEncode(_proprietaire),
          'session_client_number': '00000001',
        });
        await AuthService.instance.restaurerSession();

        var getCount = 0;
        var putCount = 0;
        Map<String, dynamic>? corpsEnregistre;
        final stockage = OfflineStorage(
          driver: _StockageMemoire(),
          scopeForTesting: () => 'test',
        );
        await http.runWithClient(
          () async {
            await tester.pumpWidget(_application(stockage));
            await tester.pumpAndSettle();

            expect(
              find.text(
                'Personnalisez votre expérience et le suivi de votre troupeau',
              ),
              findsOneWidget,
            );
            expect(find.text('Surveillance du troupeau'), findsOneWidget);
            expect(find.text('Regroupement du troupeau'), findsOneWidget);
            expect(find.text('Distance de regroupement'), findsOneWidget);
            expect(find.text('3 paramètres disponibles'), findsOneWidget);
            expect(find.text('Français'), findsOneWidget);
            expect(find.text('العربية'), findsOneWidget);
            expect(find.text('Clair'), findsOneWidget);
            expect(find.text('Sombre'), findsOneWidget);
            expect(
              tester
                  .widget<TextFormField>(
                    find.byKey(const ValueKey('settings-eps_troupeau_m')),
                  )
                  .controller!
                  .text,
              '50',
            );
            expect(
              tester
                  .getTopLeft(
                    find.byKey(const ValueKey('settings-eps_troupeau_m')),
                  )
                  .dx,
              lessThan(60),
            );
            expect(getCount, 1);

            await tester.scrollUntilVisible(
              find.text('Alertes de distance'),
              180,
              scrollable: find.byType(Scrollable).first,
            );
            expect(find.text('Alertes de distance'), findsOneWidget);

            final distance = find.byKey(
              const ValueKey('settings-eps_troupeau_m'),
            );
            await tester.ensureVisible(distance);
            await tester.enterText(distance, '75');
            await tester.pump();

            final enregistrer = find.text('Enregistrer les paramètres');
            await tester.ensureVisible(enregistrer);
            await tester.tap(enregistrer);
            await tester.pumpAndSettle();

            expect(putCount, 1);
            expect(corpsEnregistre, {
              'eps_troupeau_m': 75,
              'distance_alerte_m': 200,
              'min_animaux_troupeau': 3,
            });
            expect(
              find.text('Les paramètres ont bien été enregistrés.'),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);

            await tester.pumpWidget(
              _application(stockage, locale: const Locale('ar')),
            );
            await tester.pumpAndSettle();
            final champArabe = tester.widget<TextField>(
              find.descendant(
                of: find.byKey(const ValueKey('settings-eps_troupeau_m')),
                matching: find.byType(TextField),
              ),
            );
            expect(champArabe.textDirection, TextDirection.rtl);
            expect(champArabe.textAlign, TextAlign.start);
            expect(tester.takeException(), isNull);
          },
          () => MockClient((requete) async {
            if (requete.method == 'GET' &&
                requete.url.path.endsWith('/parametres')) {
              getCount++;
              return http.Response(
                jsonEncode({
                  'valeurs': {
                    'eps_troupeau_m': 50,
                    'distance_alerte_m': 200,
                    'min_animaux_troupeau': 3,
                  },
                }),
                200,
                headers: const {
                  'content-type': 'application/json; charset=utf-8',
                },
              );
            }
            if (requete.method == 'PUT' &&
                requete.url.path.endsWith('/parametres')) {
              putCount++;
              corpsEnregistre =
                  jsonDecode(requete.body) as Map<String, dynamic>;
              return http.Response('{}', 200);
            }
            return http.Response('{}', 404);
          }),
        );
      } finally {
        appThemeController.value = ThemeMode.light;
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );
}

Widget _application(
  OfflineStorage stockage, {
  Locale locale = const Locale('fr'),
}) => MaterialApp(
  locale: locale,
  theme: ThemeData(
    colorSchemeSeed: Colors.green,
    brightness: Brightness.light,
    useMaterial3: true,
  ),
  darkTheme: ThemeData(
    colorSchemeSeed: Colors.green,
    brightness: Brightness.dark,
    useMaterial3: true,
  ),
  themeMode: appThemeController.value,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: ParametresPage(stockageHorsLigne: stockage),
);

class _StockageMemoire implements OfflineStorageDriver {
  final Map<String, Object?> _valeurs = {};

  @override
  Future<Object?> read(String scope, String key) async => _valeurs[key];

  @override
  Future<void> write(String scope, String key, Object? value) async {
    _valeurs[key] = value;
  }

  @override
  Future<void> delete(String scope, String key) async {
    _valeurs.remove(key);
  }

  @override
  Future<Map<String, Object?>> readAll(String scope, String prefix) async =>
      Map.fromEntries(
        _valeurs.entries.where((entry) => entry.key.startsWith(prefix)),
      );
}

final _proprietaire = <String, Object>{
  'id': 'owner-settings',
  'nom': 'Ferme Test',
  'prenom': '',
  'residence': 'Gafsa',
  'telephone': '22123456',
  'role': 'client',
  'numero_client': '00000001',
  'biometrie_activee': false,
  'pages_autorisees': <String>[],
};
