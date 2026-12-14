import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/auth_service.dart';
import 'package:traceur_app/messagerie_service.dart';
import 'package:traceur_app/offline_storage.dart';

class _MemoryOfflineStorage implements OfflineStorageDriver {
  final Map<String, Object?> valeurs = {};

  @override
  Future<Object?> read(String scope, String key) async =>
      valeurs['$scope\u0000$key'];

  @override
  Future<void> write(String scope, String key, Object? value) async {
    valeurs['$scope\u0000$key'] = value;
  }

  @override
  Future<void> delete(String scope, String key) async {
    valeurs.remove('$scope\u0000$key');
  }

  @override
  Future<Map<String, Object?>> readAll(String scope, String prefix) async {
    final start = '$scope\u0000';
    return {
      for (final entry in valeurs.entries)
        if (entry.key.startsWith('$start$prefix'))
          entry.key.substring(start.length): entry.value,
    };
  }
}

void main() {
  test('une suppression pour moi retire le message du cache local', () async {
    final stockage = OfflineStorage(
      driver: _MemoryOfflineStorage(),
      scopeForTesting: () => 'ferme:utilisateur',
    );
    final reponses = <Object>[
      [
        {
          'id': 'conversation-1',
          'type': 'direct',
          'titre': '',
          'membres': [
            {'id': 'me'},
            {'id': 'other'},
          ],
          'dernier_message': {
            'id': 'message-1',
            'conversation_id': 'conversation-1',
            'sender_id': 'me',
            'texte': 'À supprimer',
            'cree_le': '2026-11-20T10:01:00.000Z',
          },
        },
      ],
      [
        {
          'id': 'message-0',
          'conversation_id': 'conversation-1',
          'sender_id': 'other',
          'texte': 'À garder',
          'cree_le': '2026-11-20T10:00:00.000Z',
        },
        {
          'id': 'message-1',
          'conversation_id': 'conversation-1',
          'sender_id': 'me',
          'texte': 'À supprimer',
          'cree_le': '2026-11-20T10:01:00.000Z',
        },
      ],
      true,
    ];
    var horsConnexion = false;
    final service = MessagerieService(
      utilisateurId: 'me',
      stockage: stockage,
      requeteApi: (_) async {
        if (horsConnexion) throw const ErreurConnexionApi();
        return reponses.removeAt(0);
      },
    );

    await service.listerConversations();
    await service.listerMessages('conversation-1');
    await service.supprimerMessage(
      'conversation-1',
      'message-1',
      portee: PorteeSuppressionMessage.moi,
    );
    horsConnexion = true;

    expect(
      (await service.listerMessages('conversation-1')).single.texte,
      'À garder',
    );
    expect(
      (await service.listerConversations()).single.dernierMessage?.texte,
      'À garder',
    );
  });

  test(
    'une suppression pour tous conserve un tombstone dans le cache',
    () async {
      final stockage = OfflineStorage(
        driver: _MemoryOfflineStorage(),
        scopeForTesting: () => 'ferme:utilisateur',
      );
      final reponses = <Object>[
        [
          {
            'id': 'conversation-1',
            'type': 'direct',
            'titre': '',
            'membres': [
              {'id': 'me'},
              {'id': 'other'},
            ],
            'dernier_message': {
              'id': 'message-1',
              'conversation_id': 'conversation-1',
              'sender_id': 'me',
              'texte': 'À supprimer',
              'cree_le': '2026-11-20T10:00:00.000Z',
            },
          },
        ],
        [
          {
            'id': 'message-1',
            'conversation_id': 'conversation-1',
            'sender_id': 'me',
            'texte': 'À supprimer',
            'cree_le': '2026-11-20T10:00:00.000Z',
          },
        ],
        true,
      ];
      var horsConnexion = false;
      final service = MessagerieService(
        utilisateurId: 'me',
        stockage: stockage,
        requeteApi: (_) async {
          if (horsConnexion) throw const ErreurConnexionApi();
          return reponses.removeAt(0);
        },
      );

      await service.listerConversations();
      await service.listerMessages('conversation-1');
      await service.supprimerMessage(
        'conversation-1',
        'message-1',
        portee: PorteeSuppressionMessage.tous,
      );
      horsConnexion = true;
      final message = (await service.listerMessages('conversation-1')).single;

      expect(message.texte, isEmpty);
      expect(message.supprimePourTous, isTrue);
      final conversation = (await service.listerConversations()).single;
      expect(conversation.dernierMessage?.texte, isEmpty);
      expect(conversation.dernierMessage?.supprimePourTous, isTrue);
    },
  );

  test('les contacts sont disponibles hors connexion et actualisés au retour du réseau', () async {
    final stockage = OfflineStorage(
      driver: _MemoryOfflineStorage(),
      scopeForTesting: () => 'ferme:utilisateur',
    );
    final reponses = <Object>[
      [
        {'id': 'me', 'nom': 'Utilisateur'},
        {'id': 'other', 'nom': 'Contact'},
      ],
      [
        {'id': 'me', 'nom': 'Utilisateur'},
        {'id': 'other', 'nom': 'Contact mis à jour'},
      ],
    ];
    var horsConnexion = false;
    final service = MessagerieService(
      utilisateurId: 'me',
      stockage: stockage,
      requeteApi: (_) async {
        if (horsConnexion) throw const ErreurConnexionApi();
        return reponses.removeAt(0);
      },
    );

    expect((await service.listerContacts()).single.nom, 'Contact');
    horsConnexion = true;
    expect((await service.listerContacts()).single.nom, 'Contact');

    horsConnexion = false;
    expect((await service.listerContacts()).single.nom, 'Contact mis à jour');
    horsConnexion = true;
    expect((await service.listerContacts()).single.nom, 'Contact mis à jour');
  });

  test(
    'les conversations et leurs messages restent lisibles hors connexion',
    () async {
      final stockage = OfflineStorage(
        driver: _MemoryOfflineStorage(),
        scopeForTesting: () => 'ferme:utilisateur',
      );
      final reponses = <Object>[
        [
          {
            'id': 'conversation-1',
            'type': 'direct',
            'titre': 'Discussion',
            'membres': [
              {'id': 'me', 'nom': 'Utilisateur'},
              {'id': 'other', 'nom': 'Contact'},
            ],
            'dernier_message': {
              'id': 'message-1',
              'conversation_id': 'conversation-1',
              'sender_id': 'other',
              'texte': 'Bonjour',
              'cree_le': '2026-11-20T10:00:00.000Z',
            },
          },
        ],
        [
          {
            'id': 'message-1',
            'conversation_id': 'conversation-1',
            'sender_id': 'other',
            'texte': 'Bonjour',
            'cree_le': '2026-11-20T10:00:00.000Z',
          },
        ],
      ];
      var horsConnexion = false;
      final service = MessagerieService(
        utilisateurId: 'me',
        stockage: stockage,
        requeteApi: (_) async {
          if (horsConnexion) throw const ErreurConnexionApi();
          return reponses.removeAt(0);
        },
      );

      await service.listerConversations();
      await service.listerMessages('conversation-1');
      horsConnexion = true;

      expect((await service.listerConversations()).single.id, 'conversation-1');
      expect(
        (await service.listerMessages('conversation-1')).single.texte,
        'Bonjour',
      );
    },
  );
}
