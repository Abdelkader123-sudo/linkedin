import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:traceur_app/gestion_utilisateurs_page.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/ws_service.dart';

void main() {
  testWidgets('recherche les utilisateurs sur petit écran sans faux statut', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await http.runWithClient(() async {
      await tester.pumpWidget(_application());
      await tester.pumpAndSettle();

      expect(find.text('Gestion des utilisateurs'), findsOneWidget);
      expect(
        find.text('Gérez les utilisateurs de votre application'),
        findsOneWidget,
      );
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Ajouter'), findsOneWidget);
      expect(find.text('Sami Ben Salah'), findsOneWidget);
      expect(find.text('Amel Trabelsi'), findsOneWidget);
      expect(find.text('En ligne'), findsNothing);
      expect(find.text('Hors ligne'), findsNothing);

      await tester.enterText(find.byType(TextField), 'Sami');
      await tester.pumpAndSettle();
      expect(find.text('Sami Ben Salah'), findsOneWidget);
      expect(find.text('Amel Trabelsi'), findsNothing);

      await tester.enterText(find.byType(TextField), '9987');
      await tester.pumpAndSettle();
      expect(find.text('Sami Ben Salah'), findsOneWidget);
      expect(find.text('Amel Trabelsi'), findsNothing);

      await tester.enterText(find.byType(TextField), 'introuvable');
      await tester.pumpAndSettle();
      expect(find.text('Aucun résultat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, () => _client());
  });

  testWidgets('affiche l’état sans utilisateur', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(_application());
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Aucun utilisateur pour le moment.'),
        findsOneWidget,
      );
    }, () => _client(utilisateurs: const []));
  });

  testWidgets('affiche une erreur et permet de réessayer', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(_application());
      await tester.pumpAndSettle();
      expect(find.text('Erreur serveur (500).'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
    }, () => _client(statusCode: 500));
  });
}

Widget _application() => MaterialApp(
  locale: const Locale('fr'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: GestionUtilisateursPage(service: WsService()),
);

MockClient _client({
  List<Map<String, Object?>>? utilisateurs,
  int statusCode = 200,
}) => MockClient((request) async {
  if (!request.url.path.endsWith('/utilisateurs')) {
    return http.Response('Not found', 404);
  }
  if (statusCode != 200) {
    return http.Response(
      jsonEncode({'detail': 'Erreur serveur (500).'}),
      statusCode,
    );
  }
  return http.Response(
    jsonEncode(utilisateurs ?? _utilisateurs),
    200,
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
});

final _utilisateurs = <Map<String, Object?>>[
  {
    'id': 'user-1',
    'nom': 'Ben Salah',
    'prenom': 'Sami',
    'residence': 'Tunis Nord',
    'telephone': '+216 22 9987 11',
    'role': 'utilisateur',
  },
  {
    'id': 'user-2',
    'nom': 'Trabelsi',
    'prenom': 'Amel',
    'residence': 'Sousse',
    'telephone': '+216 55 1200 34',
    'role': 'superadmin',
  },
];
