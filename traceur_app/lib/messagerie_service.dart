import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'auth_service.dart';
import 'offline_storage.dart';

class ContactMessagerie {
  const ContactMessagerie({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.role,
  });

  final String id;
  final String nom;
  final String prenom;
  final String role;

  String get nomComplet => prenom.isEmpty ? nom : '$prenom $nom';

  Map<String, dynamic> toJson() => {
    'id': id,
    'nom': nom,
    'prenom': prenom,
    'role': role,
  };

  factory ContactMessagerie.fromJson(Map<String, dynamic> json) =>
      ContactMessagerie(
        id: '${json['id'] ?? ''}',
        nom: '${json['nom'] ?? ''}',
        prenom: '${json['prenom'] ?? ''}',
        role: '${json['role'] ?? 'utilisateur'}',
      );
}

class ConversationMessagerie {
  const ConversationMessagerie({
    required this.id,
    required this.type,
    required this.titre,
    required this.membres,
    required this.dernierMessage,
  });

  final String id;
  final String type;
  final String titre;
  final List<ContactMessagerie> membres;
  final MessageMessagerie? dernierMessage;

  bool get estGroupe => type == 'groupe';

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'titre': titre,
    'membres': membres.map((membre) => membre.toJson()).toList(),
    'dernier_message': dernierMessage?.toJson(),
  };

  factory ConversationMessagerie.fromJson(Map<String, dynamic> json) {
    final membresJson = json['membres'] as List<dynamic>? ?? const [];
    final dernierJson = json['dernier_message'];
    return ConversationMessagerie(
      id: '${json['id'] ?? ''}',
      type: '${json['type'] ?? 'direct'}',
      titre: '${json['titre'] ?? ''}',
      membres: membresJson
          .whereType<Map>()
          .map(
            (membre) =>
                ContactMessagerie.fromJson(Map<String, dynamic>.from(membre)),
          )
          .toList(),
      dernierMessage: dernierJson is Map
          ? MessageMessagerie.fromJson(Map<String, dynamic>.from(dernierJson))
          : null,
    );
  }
}

class MessageMessagerie {
  const MessageMessagerie({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.texte,
    required this.creeLe,
    this.supprimePourTous = false,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String texte;
  final DateTime creeLe;
  final bool supprimePourTous;

  MessageMessagerie copierAvec({String? texte, bool? supprimePourTous}) =>
      MessageMessagerie(
        id: id,
        conversationId: conversationId,
        senderId: senderId,
        texte: texte ?? this.texte,
        creeLe: creeLe,
        supprimePourTous: supprimePourTous ?? this.supprimePourTous,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'conversation_id': conversationId,
    'sender_id': senderId,
    'texte': texte,
    'cree_le': creeLe.toIso8601String(),
    'supprime_pour_tous': supprimePourTous,
  };

  factory MessageMessagerie.fromJson(Map<String, dynamic> json) {
    final supprimePourTous = json['supprime_pour_tous'] ?? false;
    if (supprimePourTous is! bool) {
      throw const FormatException('État de suppression du message invalide.');
    }
    return MessageMessagerie(
      id: '${json['id'] ?? ''}',
      conversationId: '${json['conversation_id'] ?? ''}',
      senderId: '${json['sender_id'] ?? ''}',
      texte: '${json['texte'] ?? ''}',
      creeLe: _dateTime(json['cree_le']),
      supprimePourTous: supprimePourTous,
    );
  }

  static DateTime _dateTime(dynamic valeur) {
    final date = valeur is String ? DateTime.tryParse(valeur) : null;
    if (date == null) {
      throw const FormatException('Date de message invalide.');
    }
    return date.toLocal();
  }
}

enum PorteeSuppressionMessage { moi, tous }

typedef RequeteMessagerie = Future<dynamic> Function(
  Future<http.Response> Function() envoi,
);

class MessagerieService {
  MessagerieService({
    AuthService? authService,
    this.utilisateurId,
    OfflineStorage? stockage,
    this.requeteApi,
  }) : _authService = authService ?? AuthService.instance,
       _stockage = stockage ?? OfflineStorage.instance;

  final AuthService _authService;
  final String? utilisateurId;
  final OfflineStorage _stockage;
  final RequeteMessagerie? requeteApi;

  static const _cleConversations = 'messagerie_conversations';
  static const _cleContacts = 'messagerie_contacts';

  String? get _identifiantUtilisateur =>
      utilisateurId ?? _authService.utilisateur?.id;

  String _cleMessages(String conversationId) =>
      'messagerie_messages_${_cle(conversationId)}';

  Future<List<ContactMessagerie>> listerContacts() async {
    final utilisateurId = _identifiantUtilisateur;
    try {
      final contacts = _decoderContacts(await _get('/messagerie/utilisateurs'))
          .where((contact) => contact.id != utilisateurId)
          .toList();
      await _sauvegarderCache(
        _cleContacts,
        contacts.map((contact) => contact.toJson()).toList(),
      );
      return contacts;
    } on ErreurConnexionApi {
      final cache = await _stockage.lireJson(_cleContacts);
      if (cache == null) rethrow;
      return _decoderContacts(cache)
          .where((contact) => contact.id != utilisateurId)
          .toList();
    }
  }

  List<ContactMessagerie> _decoderContacts(Object? resultat) {
    if (resultat is! List) {
      throw const FormatException('La liste des contacts est invalide.');
    }
    return resultat
        .whereType<Map>()
        .map(
          (json) => ContactMessagerie.fromJson(Map<String, dynamic>.from(json)),
        )
        .toList();
  }

  Future<List<ConversationMessagerie>> listerConversations() async {
    final utilisateurId = _identifiantUtilisateur;
    try {
      final resultat = await _get('/messagerie/conversations');
      final conversations = _decoderConversations(resultat)
          .where(
            (conversation) =>
                conversation.estGroupe ||
                conversation.membres.isEmpty ||
                conversation.membres.any(
                  (membre) => membre.id != utilisateurId,
                ),
          )
          .toList();
      await _sauvegarderCache(
        _cleConversations,
        conversations.map((conversation) => conversation.toJson()).toList(),
      );
      return conversations;
    } on ErreurConnexionApi {
      final cache = await _stockage.lireJson(_cleConversations);
      if (cache == null) rethrow;
      if (cache is! List) {
        throw const FormatException('Le cache des conversations est invalide.');
      }
      return _decoderConversations(cache)
          .where(
            (conversation) =>
                conversation.estGroupe ||
                conversation.membres.isEmpty ||
                conversation.membres.any(
                  (membre) => membre.id != utilisateurId,
                ),
          )
          .toList();
    }
  }

  List<ConversationMessagerie> _decoderConversations(Object? resultat) {
    if (resultat is! List) {
      throw const FormatException('La liste des conversations est invalide.');
    }
    return resultat
        .whereType<Map>()
        .map(
          (json) =>
              ConversationMessagerie.fromJson(Map<String, dynamic>.from(json)),
        )
        .toList();
  }

  Future<ConversationMessagerie> ouvrirConversation(String destinataireId) {
    if (destinataireId == _identifiantUtilisateur) {
      throw const ErreurApi('Vous ne pouvez pas vous écrire à vous-même.');
    }
    return _postConversation('/messagerie/conversations/direct', {
      'destinataire_id': destinataireId,
    });
  }

  Future<ConversationMessagerie> creerGroupe({
    required String titre,
    required List<String> membres,
  }) => _postConversation('/messagerie/conversations/groupe', {
    'titre': titre,
    'membres': membres,
  });

  Future<List<MessageMessagerie>> listerMessages(String conversationId) async {
    final cle = _cleMessages(conversationId);
    try {
      final resultat = await _get(
        '/messagerie/conversations/$conversationId/messages?limite=200',
      );
      final messages = _decoderMessages(resultat);
      await _sauvegarderCache(
        cle,
        messages.map((message) => message.toJson()).toList(),
      );
      return messages;
    } on ErreurConnexionApi {
      final cache = await _stockage.lireJson(cle);
      if (cache == null) rethrow;
      return _decoderMessages(cache);
    }
  }

  List<MessageMessagerie> _decoderMessages(Object? resultat) {
    if (resultat is! List) {
      throw const FormatException('La liste des messages est invalide.');
    }
    return resultat
        .whereType<Map>()
        .map(
          (json) => MessageMessagerie.fromJson(Map<String, dynamic>.from(json)),
        )
        .toList();
  }

  Future<MessageMessagerie> envoyerMessage(
    String conversationId,
    String texte,
  ) async {
    final resultat = await _post(
      '/messagerie/conversations/$conversationId/messages',
      {'texte': texte},
    );
    return MessageMessagerie.fromJson(
      Map<String, dynamic>.from(resultat as Map),
    );
  }

  Future<void> supprimerMessage(
    String conversationId,
    String messageId, {
    required PorteeSuppressionMessage portee,
  }) async {
    final uri = _authService
        .uriApi('/messagerie/conversations/$conversationId/messages/$messageId')
        .replace(queryParameters: {'portee': portee.name});
    await _requete(
      () => http.delete(uri, headers: _authService.entetesAutorisation),
    );

    var messagesActualises = <MessageMessagerie>[];
    final cle = _cleMessages(conversationId);
    final cache = await _stockage.lireJson(cle);
    if (cache != null) {
      if (cache is! List) {
        throw const FormatException('Le cache des messages est invalide.');
      }
      final messages = _decoderMessages(cache);
      messagesActualises = portee == PorteeSuppressionMessage.moi
          ? messages.where((message) => message.id != messageId).toList()
          : messages
                .map(
                  (message) => message.id == messageId
                      ? message.copierAvec(texte: '', supprimePourTous: true)
                      : message,
                )
                .toList();
      await _sauvegarderCache(
        cle,
        messagesActualises.map((message) => message.toJson()).toList(),
      );
    }
    await _actualiserCacheConversation(
      conversationId,
      messageId,
      portee,
      messagesActualises,
    );
  }

  Future<ConversationMessagerie> ajouterMembres(
    String conversationId,
    List<String> membres,
  ) async {
    final resultat = await _post(
      '/messagerie/conversations/$conversationId/membres',
      {'membres': membres},
    );
    return ConversationMessagerie.fromJson(
      Map<String, dynamic>.from(resultat as Map),
    );
  }

  Future<ConversationMessagerie> _postConversation(
    String path,
    Map<String, Object> body,
  ) async {
    final resultat = await _post(path, body);
    return ConversationMessagerie.fromJson(
      Map<String, dynamic>.from(resultat as Map),
    );
  }

  Future<dynamic> _get(String path) => _requete(
    () => http.get(
      _authService.uriApi(path),
      headers: _authService.entetesAutorisation,
    ),
  );

  Future<dynamic> _post(String path, Map<String, Object> body) => _requete(
    () => http.post(
      _authService.uriApi(path),
      headers: _authService.entetesAutorisation,
      body: jsonEncode(body),
    ),
  );

  Future<dynamic> _requete(Future<http.Response> Function() envoi) =>
      requeteApi?.call(envoi) ?? _authService.requeteApi(envoi);

  Future<void> _sauvegarderCache(String cle, Object valeur) async {
    try {
      await _stockage.ecrireJson(cle, valeur);
    } on PlatformException catch (erreur) {
      debugPrint(
        'Écriture du cache de messagerie impossible : ${erreur.message}',
      );
    } on MissingPluginException catch (erreur) {
      debugPrint(
        'Canal du cache de messagerie indisponible : ${erreur.message}',
      );
    } on ErreurApi catch (erreur) {
      debugPrint('Écriture du cache de messagerie impossible : $erreur');
    }
  }

  Future<void> _actualiserCacheConversation(
    String conversationId,
    String messageId,
    PorteeSuppressionMessage portee,
    List<MessageMessagerie> messages,
  ) async {
    final cache = await _stockage.lireJson(_cleConversations);
    if (cache == null) return;
    if (cache is! List) {
      throw const FormatException('Le cache des conversations est invalide.');
    }

    final conversations = _decoderConversations(cache).map((conversation) {
      if (conversation.id != conversationId ||
          conversation.dernierMessage?.id != messageId) {
        return conversation;
      }
      final dernierMessage = portee == PorteeSuppressionMessage.moi
          ? messages.lastOrNull
          : messages.where((message) => message.id == messageId).firstOrNull ??
                conversation.dernierMessage?.copierAvec(
                  texte: '',
                  supprimePourTous: true,
                );
      return ConversationMessagerie(
        id: conversation.id,
        type: conversation.type,
        titre: conversation.titre,
        membres: conversation.membres,
        dernierMessage: dernierMessage,
      );
    }).toList();
    await _sauvegarderCache(
      _cleConversations,
      conversations.map((conversation) => conversation.toJson()).toList(),
    );
  }

  static String _cle(String valeur) =>
      base64Url.encode(utf8.encode(valeur)).replaceAll('=', '');
}
