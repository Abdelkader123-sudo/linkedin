import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:traceur_app/auth_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('restaure la session sauvegardée au lancement', () async {
    FlutterSecureStorage.setMockInitialValues({
      'session_token': 'token-acces',
      'session_refresh_token': 'token-renouvellement',
      'session_user': jsonEncode({
        'id': 'user-1',
        'nom': 'Alice',
        'prenom': '',
        'role': 'superadmin',
        'numero_client': '00000001',
        'biometrie_activee': false,
      }),
    });

    final service = AuthService.instance;
    await service.restaurerSession();

    expect(service.connecte, isTrue);
    expect(service.utilisateur?.id, 'user-1');
    expect(service.utilisateur?.role, 'client');
    expect(service.estClient, isTrue);
    expect(service.utilisateur?.numeroClient, '00000001');
    expect(service.numeroClientAssocie, '00000001');
    expect(service.entetesAutorisation['Authorization'], 'Bearer token-acces');
  });

  test('une requête binaire conserve les octets de la réponse', () async {
    final service = AuthService.instance;
    final reponse = await service.requeteApiBrute(
      () async => http.Response.bytes([0xFF, 0xD8, 0xFF, 0x01], 200),
    );

    expect(reponse.bodyBytes, [0xFF, 0xD8, 0xFF, 0x01]);
  });

  test(
    'explique quand le serveur ne reconnaît pas la permission Notifications',
    () async {
      final service = AuthService.instance;
      await expectLater(
        service.requeteApi(
          () async => http.Response(
            jsonEncode({
              'detail': [
                {
                  'loc': ['body', 'pages_autorisees', 7],
                  'type': 'literal_error',
                  'input': 'notifications',
                },
              ],
            }),
            422,
          ),
        ),
        throwsA(
          isA<ErreurApi>().having(
            (erreur) => erreur.message,
            'message',
            erreurPageNotificationsNonSupportee,
          ),
        ),
      );
    },
  );

  test(
    'conserve le champ fautif dans les erreurs de validation du serveur',
    () async {
      final service = AuthService.instance;
      await expectLater(
        service.requeteApi(
          () async => http.Response(
            jsonEncode({
              'detail': [
                {
                  'loc': ['body', 'residence'],
                  'type': 'string_too_long',
                  'input': List.filled(121, 'x').join(),
                },
              ],
            }),
            422,
          ),
        ),
        throwsA(
          isA<ErreurApi>().having(
            (erreur) => erreur.message,
            'message',
            'validation_nouvel_utilisateur:residence:string_too_long',
          ),
        ),
      );
    },
  );

  test(
    'explique que le CIN existe déjà lorsqu’un autre utilisateur le possède',
    () async {
      final service = AuthService.instance;
      await expectLater(
        service.requeteApi(
          () async => http.Response(
            jsonEncode({
              'detail': 'Ce CIN est déjà utilisé par un autre utilisateur.',
            }),
            409,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
        throwsA(
          isA<ErreurApi>().having(
            (erreur) => erreur.message,
            'message',
            'Ce CIN est déjà utilisé par un autre utilisateur.',
          ),
        ),
      );
    },
  );

  test(
    'identifie un backend utilisateur qui exige encore le champ âge',
    () async {
      final service = AuthService.instance;
      await expectLater(
        service.requeteApi(
          () async => http.Response(
            jsonEncode({
              'detail': [
                {
                  'loc': ['body', 'age'],
                  'type': 'missing',
                  'msg': 'Field required',
                },
              ],
            }),
            422,
          ),
        ),
        throwsA(
          isA<ErreurApi>().having(
            (erreur) => erreur.message,
            'message',
            'validation_nouvel_utilisateur:age:missing',
          ),
        ),
      );
    },
  );
}
