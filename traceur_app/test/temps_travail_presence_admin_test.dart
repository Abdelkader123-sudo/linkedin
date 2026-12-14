import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/temps_travail_page.dart';
import 'package:traceur_app/ws_service.dart';

void main() {
  testWidgets('ne superpose pas les actualisations de présence en attente', (
    tester,
  ) async {
    final secondeReponse = Completer<http.Response>();
    var appelsPresence = 0;
    final client = MockClient((requete) async {
      if (requete.url.path.endsWith('/admin/temps-travail/presence')) {
        appelsPresence++;
        if (appelsPresence == 2) return secondeReponse.future;
        return _reponsePresence();
      }
      return http.Response('[]', 200);
    });

    await http.runWithClient(() async {
      final service = WsService();
      addTearDown(service.dispose);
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
          home: TempsTravailAdminPage(wsService: service),
        ),
      );
      await tester.pumpAndSettle();

      expect(appelsPresence, 1);

      await tester.pump(const Duration(seconds: 30));
      await tester.pump();
      expect(appelsPresence, 2);

      await tester.pump(const Duration(seconds: 30));
      await tester.pump();
      expect(appelsPresence, 2);

      secondeReponse.complete(_reponsePresence());
      await tester.pumpAndSettle();
    }, () => client);
  });
}

http.Response _reponsePresence() => http.Response(
  jsonEncode({
    'zone': null,
    'utilisateurs': [
      {
        'utilisateur_id': 'user-1',
        'nom': 'Employé test',
        'journee_active': true,
        'tache_active': null,
        'statut': 'dans_ferme',
        'presence_verifiee': true,
        'derniere_verification_utc': DateTime.now().toUtc().toIso8601String(),
        'demande_localisation_statut': 'en_attente',
        'latitude': null,
        'longitude': null,
      },
    ],
  }),
  200,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);
