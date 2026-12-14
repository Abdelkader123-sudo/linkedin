import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:traceur_app/auth_service.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/profil_client_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'valide et enregistre le profil sans exposer le mot de passe actuel',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        FlutterSecureStorage.setMockInitialValues({
          'session_token': 'access-token',
          'session_refresh_token': 'refresh-token',
          'session_user': jsonEncode(_proprietaire),
          'session_client_number': '00000001',
        });
        await AuthService.instance.restaurerSession();

        var nombreRequetes = 0;
        Map<String, dynamic>? corpsEnvoye;
        await http.runWithClient(
          () async {
            await tester.pumpWidget(_application());
            await tester.pumpAndSettle();

            expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
            expect(
              tester
                  .widget<TextFormField>(
                    find.byKey(const ValueKey('profile-name')),
                  )
                  .controller!
                  .text,
              'Ferme Test',
            );
            expect(_obscurci(tester, 'profile-current-password'), isTrue);
            expect(_obscurci(tester, 'profile-new-password'), isTrue);
            expect(
              tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
              isNull,
            );

            final afficher = find.byTooltip('Afficher').first;
            await _rendreVisible(tester, afficher);
            await tester.tap(afficher);
            await tester.pump();
            expect(_obscurci(tester, 'profile-new-password'), isFalse);
            expect(_obscurci(tester, 'profile-current-password'), isTrue);
            final masquer = find.byTooltip('Masquer').first;
            await _rendreVisible(tester, masquer);
            await tester.tap(masquer);
            await tester.pump();
            expect(_obscurci(tester, 'profile-new-password'), isTrue);

            await _saisir(tester, 'profile-name', 'Ferme Modifiée');
            await _saisir(tester, 'profile-current-password', 'mauvais-secret');
            await _saisir(tester, 'profile-new-password', 'court');
            await _saisir(tester, 'profile-confirm-password', 'différent');
            await _enregistrer(tester);

            expect(
              find.text(
                'Le nouveau mot de passe doit contenir au moins 8 caractères.',
              ),
              findsOneWidget,
            );
            expect(
              find.text('Les mots de passe ne correspondent pas.'),
              findsOneWidget,
            );
            expect(nombreRequetes, 0);

            await _saisir(tester, 'profile-new-password', 'nouveau-secret');
            await _saisir(tester, 'profile-confirm-password', 'nouveau-secret');
            await _enregistrer(tester);
            expect(nombreRequetes, 1);
            expect(
              find.text('Le mot de passe actuel est incorrect.'),
              findsOneWidget,
            );

            await _saisir(tester, 'profile-current-password', 'ancien-secret');
            final bouton = find.text('Enregistrer les modifications');
            await _rendreVisible(tester, bouton);
            expect(
              tester.getRect(bouton).bottom,
              lessThanOrEqualTo(
                tester.view.physicalSize.height - tester.view.viewInsets.bottom,
              ),
            );
            await _enregistrer(tester);

            expect(nombreRequetes, 2);
            expect(corpsEnvoye, isNotNull);
            expect(corpsEnvoye!['nom'], 'Ferme Modifiée');
            expect(corpsEnvoye!['telephone'], _proprietaire['telephone']);
            expect(corpsEnvoye!['residence'], _proprietaire['residence']);
            expect(corpsEnvoye!['mot_de_passe_actuel'], 'ancien-secret');
            expect(corpsEnvoye!['nouveau_mot_de_passe'], 'nouveau-secret');
            expect(
              corpsEnvoye!.containsKey('confirmation_mot_de_passe'),
              isFalse,
            );
            expect(
              find.text(
                'Profil et mot de passe enregistrés. Les autres appareils devront se reconnecter.',
              ),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          },
          () => MockClient((request) async {
            expect(request.method, 'PATCH');
            expect(request.url.path, endsWith('/auth/profil'));
            nombreRequetes++;
            corpsEnvoye = jsonDecode(request.body) as Map<String, dynamic>;
            if (nombreRequetes == 1) {
              return http.Response(
                jsonEncode({'detail': 'Le mot de passe actuel est incorrect.'}),
                400,
                headers: const {
                  'content-type': 'application/json; charset=utf-8',
                },
              );
            }
            return http.Response(
              jsonEncode({..._proprietaire, 'nom': corpsEnvoye!['nom']}),
              200,
              headers: const {
                'content-type': 'application/json; charset=utf-8',
              },
            );
          }),
        );
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );
}

Widget _application() => MaterialApp(
  locale: const Locale('fr'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: const ProfilClientPage(),
);

Future<void> _rendreVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
}

Future<void> _saisir(WidgetTester tester, String cle, String valeur) async {
  final champ = find.byKey(ValueKey(cle));
  await _rendreVisible(tester, champ);
  await tester.enterText(champ, valeur);
  await tester.pump();
}

bool _obscurci(WidgetTester tester, String cle) => tester
    .widget<TextField>(
      find.descendant(
        of: find.byKey(ValueKey(cle)),
        matching: find.byType(TextField),
      ),
    )
    .obscureText;

Future<void> _enregistrer(WidgetTester tester) async {
  final bouton = find.text('Enregistrer les modifications');
  await _rendreVisible(tester, bouton);
  await tester.tap(bouton);
  await tester.pumpAndSettle();
}

final _proprietaire = <String, Object>{
  'id': 'owner-1',
  'nom': 'Ferme Test',
  'prenom': '',
  'residence': 'Gafsa',
  'telephone': '22123456',
  'role': 'client',
  'numero_client': '00000001',
  'biometrie_activee': false,
  'pages_autorisees': <String>[],
};
