import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_service.dart';

class MessageAgent {
  const MessageAgent({required this.role, required this.content});

  final String role;
  final String content;

  Map<String, String> toJson() => {'role': role, 'content': content};
}

abstract interface class ServiceConversationAgent {
  Future<String> repondre(List<MessageAgent> messages);
}

class AssistantApiService implements ServiceConversationAgent {
  const AssistantApiService();

  @override
  Future<String> repondre(List<MessageAgent> messages) async {
    final debut = messages.length > 8 ? messages.length - 8 : 0;
    final conversation = messages.sublist(debut);
    while (conversation.isNotEmpty && conversation.first.role != 'user') {
      conversation.removeAt(0);
    }
    if (conversation.isEmpty || conversation.last.role != 'user') {
      throw const FormatException(
        'La conversation ne contient aucune question.',
      );
    }

    final auth = AuthService.instance;
    final resultat = await auth.requeteApi(
      () => http
          .post(
            auth.uriApi('/assistant/chat'),
            headers: auth.entetesAutorisation,
            body: jsonEncode({
              'messages': conversation
                  .map((message) => message.toJson())
                  .toList(),
            }),
          )
          .timeout(const Duration(seconds: 70)),
    );
    if (resultat is! Map || resultat['answer'] is! String) {
      throw const FormatException('La réponse de l’assistant est invalide.');
    }
    final answer = (resultat['answer'] as String).trim();
    if (answer.isEmpty) {
      throw const FormatException('La réponse de l’assistant est vide.');
    }
    return answer;
  }
}
