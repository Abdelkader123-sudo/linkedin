import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:traceur_app/auth_service.dart';
import 'package:traceur_app/gestion_utilisateurs_page.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

void main() {
  testWidgets('valide les champs sans envoyer de données invalides', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var nombreEnvois = 0;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(_application());
        await tester.tap(find.text('Ouvrir le formulaire'));
        await tester.pumpAndSettle();

        expect(find.text('Informations personnelles'), findsOneWidget);
        expect(find.text('Pages accessibles'), findsOneWidget);
        expect(find.byType(Checkbox), findsNWidgets(12));
        expect(
          find.byKey(const ValueKey('permission-assistant')),
          findsOneWidget,
        );

        await _scrollTo(tester, find.text("Créer l'utilisateur"));
        await tester.tap(find.text("Créer l'utilisateur"));
        await tester.pumpAndSettle();

        expect(find.text('Champ obligatoire.'), findsNWidgets(3));
        expect(find.text('Numéro invalide.'), findsOneWidget);
        expect(find.text('Le CIN doit contenir 8 chiffres.'), findsOneWidget);
        expect(nombreEnvois, 0);
        expect(tester.takeException(), isNull);
      },
      () => MockClient((_) async {
        nombreEnvois++;
        return http.Response('{}', 500);
      }),
    );
  });

  testWidgets(
    'crée un utilisateur avec les permissions réelles sélectionnées',
    (tester) async {
      tester.view.physicalSize = const Size(360, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Map<String, dynamic>? corpsEnvoye;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(_application());
          await tester.tap(find.text('Ouvrir le formulaire'));
          await tester.pumpAndSettle();

          expect(
            tester
                .widget<Checkbox>(find.byKey(const ValueKey('permission-map')))
                .value,
            isTrue,
          );
          expect(
            tester
                .widget<Checkbox>(
                  find.byKey(const ValueKey('permission-notifications')),
                )
                .value,
            isFalse,
          );
          expect(
            tester
                .widget<Checkbox>(
                  find.byKey(const ValueKey('permission-assistant')),
                )
                .value,
            isFalse,
          );
          expect(
            tester
                .widget<TextField>(
                  find.descendant(
                    of: find.byKey(const ValueKey('user-phone')),
                    matching: find.byType(TextField),
                  ),
                )
                .keyboardType,
            TextInputType.phone,
          );
          expect(
            tester
                .widget<TextField>(
                  find.descendant(
                    of: find.byKey(const ValueKey('user-cin')),
                    matching: find.byType(TextField),
                  ),
                )
                .keyboardType,
            TextInputType.number,
          );

          Future<void> remplir(String cle, String valeur) async {
            final champ = find.byKey(ValueKey(cle));
            await _scrollTo(tester, champ);
            await tester.enterText(champ, valeur);
            await tester.pump();
          }

          await remplir('user-name', 'Ben Salah');
          await remplir('user-first-name', 'Sami');
          await remplir('user-residence', 'Tunis');
          await remplir('user-phone', '22123456');
          await remplir('user-cin', '12345678');

          final animaux = find.byKey(const ValueKey('permission-animals'));
          await _scrollTo(tester, animaux);
          await tester.tap(animaux);
          await tester.pumpAndSettle();
          expect(tester.widget<Checkbox>(animaux).value, isFalse);

          await _scrollTo(tester, find.text("Créer l'utilisateur"));
          await tester.tap(find.text("Créer l'utilisateur"));
          await tester.pumpAndSettle();

          expect(find.text('Sami Ben Salah'), findsOneWidget);
          expect(corpsEnvoye, isNotNull);
          expect(corpsEnvoye!['nom'], 'Ben Salah');
          expect(corpsEnvoye!['prenom'], 'Sami');
          expect(corpsEnvoye!['residence'], 'Tunis');
          expect(corpsEnvoye!['telephone'], '22123456');
          expect(corpsEnvoye!['cin'], '12345678');
          final pages = corpsEnvoye!['pages_autorisees'] as List<dynamic>;
          expect(pages, contains('map'));
          expect(pages, isNot(contains('animals')));
          expect(pages, isNot(contains('notifications')));
          expect(tester.takeException(), isNull);
        },
        () => MockClient((request) async {
          if (request.method != 'POST' ||
              !request.url.path.endsWith('/utilisateurs')) {
            return http.Response('Not found', 404);
          }
          corpsEnvoye = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              ...corpsEnvoye!,
              'id': 'created-user',
              'role': 'utilisateur',
            }),
            201,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
    },
  );

  testWidgets('affiche la traduction arabe sur un grand écran', (tester) async {
    tester.view.physicalSize = const Size(900, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_application(locale: const Locale('ar')));
    await tester.tap(find.text('افتح النموذج'));
    await tester.pumpAndSettle();

    expect(find.text('المعلومات الشخصية'), findsOneWidget);
    expect(find.text('الصفحات المتاحة'), findsOneWidget);
    expect(find.text('التنقل والتتبع'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Widget _application({Locale locale = const Locale('fr')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: const _FormHost(),
);

Future<void> _scrollTo(WidgetTester tester, Finder target) =>
    tester.ensureVisible(target).then((_) => tester.pump());

class _FormHost extends StatefulWidget {
  const _FormHost();

  @override
  State<_FormHost> createState() => _FormHostState();
}

class _FormHostState extends State<_FormHost> {
  String? _createdUser;

  Future<void> _openForm() async {
    final created = await Navigator.of(context).push<Utilisateur>(
      MaterialPageRoute(builder: (_) => const FormulaireUtilisateurPage()),
    );
    if (!mounted || created == null) return;
    setState(() => _createdUser = created.nomComplet);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: _openForm,
            child: Text(
              Localizations.localeOf(context).languageCode == 'ar'
                  ? 'افتح النموذج'
                  : 'Ouvrir le formulaire',
            ),
          ),
          if (_createdUser != null) Text(_createdUser!),
        ],
      ),
    ),
  );
}
