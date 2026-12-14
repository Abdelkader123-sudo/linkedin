import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/messagerie_page.dart';
import 'package:traceur_app/ws_service.dart';

void main() {
  testWidgets('affiche et filtre les conversations réelles', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _afficherPage(tester, _client(conversations: _conversations));

    expect(find.text('Contacts récents'), findsOneWidget);
    expect(find.text('Sami Ben Salah'), findsOneWidget);
    expect(find.text('Ferme TN'), findsOneWidget);
    expect(find.text('Dernier message'), findsOneWidget);
    final couleursSami = _couleursAvatar(tester, 'S');
    final couleursAmel = _couleursAvatar(tester, 'A');
    expect(couleursSami, hasLength(2));
    expect(couleursSami[0], equals(couleursSami[1]));
    expect(couleursAmel.single, isNot(equals(couleursSami.first)));

    await tester.tap(find.text('Privés'));
    await tester.pumpAndSettle();
    expect(find.text('Sami Ben Salah'), findsOneWidget);
    expect(find.text('Ferme TN'), findsNothing);

    await tester.tap(find.text('Groupes'));
    await tester.pumpAndSettle();
    expect(find.text('Ferme TN'), findsOneWidget);
    expect(find.text('Sami Ben Salah'), findsNothing);

    await tester.enterText(find.byType(TextField), 'introuvable');
    await tester.pumpAndSettle();
    expect(find.text('Aucun résultat trouvé'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('distingue la liste vide des résultats de recherche absents', (
    tester,
  ) async {
    await _afficherPage(tester, _client(conversations: const []));

    expect(find.text('Aucune conversation pour le moment.'), findsOneWidget);
    expect(find.text('Vos conversations apparaîtront ici.'), findsOneWidget);
  });
}

List<List<Color>> _couleursAvatar(WidgetTester tester, String initial) => tester
    .widgetList<Container>(find.byType(Container))
    .where((container) {
      final decoration = container.decoration;
      return decoration is BoxDecoration &&
          decoration.shape == BoxShape.circle &&
          container.child is Text &&
          (container.child! as Text).data == initial;
    })
    .map(
      (container) =>
          ((container.decoration! as BoxDecoration).gradient! as LinearGradient)
              .colors,
    )
    .toList();

Future<void> _afficherPage(WidgetTester tester, http.Client client) async {
  await http.runWithClient(() async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MessageriePage(wsService: WsService()),
      ),
    );
    await tester.pumpAndSettle();
  }, () => client);
}

MockClient _client({required List<Map<String, Object?>> conversations}) =>
    MockClient((request) async {
      if (request.url.path.endsWith('/messagerie/conversations')) {
        return _jsonResponse(conversations);
      }
      if (request.url.path.endsWith('/messagerie/utilisateurs')) {
        return _jsonResponse(_contacts);
      }
      return http.Response('Not found', 404);
    });

http.Response _jsonResponse(Object body) => http.Response(
  jsonEncode(body),
  200,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

final _contacts = <Map<String, Object?>>[
  {'id': 'contact-1', 'nom': 'Ben Salah', 'prenom': 'Sami', 'role': 'client'},
  {'id': 'contact-2', 'nom': 'Trabelsi', 'prenom': 'Amel', 'role': 'client'},
];

final _conversations = <Map<String, Object?>>[
  {
    'id': 'conversation-privee',
    'type': 'direct',
    'titre': '',
    'membres': [
      {'id': 'contact-1', 'nom': 'Ben Salah', 'prenom': 'Sami'},
    ],
    'dernier_message': {
      'id': 'message-prive',
      'conversation_id': 'conversation-privee',
      'sender_id': 'contact-1',
      'texte': 'Dernier message',
      'cree_le': DateTime.now().toIso8601String(),
    },
  },
  {
    'id': 'conversation-groupe',
    'type': 'groupe',
    'titre': 'Ferme TN',
    'membres': [
      {'id': 'contact-1', 'nom': 'Ben Salah', 'prenom': 'Sami'},
      {'id': 'contact-2', 'nom': 'Trabelsi', 'prenom': 'Amel'},
    ],
    'dernier_message': {
      'id': 'message-groupe',
      'conversation_id': 'conversation-groupe',
      'sender_id': 'contact-2',
      'texte': 'Bonjour le groupe',
      'cree_le': DateTime.now().toIso8601String(),
    },
  },
];
