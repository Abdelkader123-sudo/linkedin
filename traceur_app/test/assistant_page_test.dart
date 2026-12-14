import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/assistant_page.dart';
import 'package:traceur_app/assistant_service.dart';
import 'package:traceur_app/auth_service.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

class FauxServiceAgent implements ServiceConversationAgent {
  List<MessageAgent>? messagesRecus;
  Object? erreur;

  @override
  Future<String> repondre(List<MessageAgent> messages) async {
    if (erreur != null) throw erreur!;
    messagesRecus = List.of(messages);
    return 'La ferme compte 12 animaux.';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('envoie une question et affiche la réponse de l’agent', (
    tester,
  ) async {
    final service = FauxServiceAgent();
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
        home: AssistantPage(service: service),
      ),
    );

    expect(find.text('Assistant de la ferme'), findsOneWidget);
    expect(find.textContaining('envoyés à Google Gemini'), findsNothing);
    expect(find.byTooltip('Choisir la langue'), findsOneWidget);
    expect(find.byIcon(Icons.info_outline_rounded), findsNothing);
    await tester.tap(find.text('Combien d’animaux sont enregistrés ?'));
    await tester.pumpAndSettle();

    expect(service.messagesRecus, hasLength(1));
    expect(
      service.messagesRecus!.single.content,
      'Combien d’animaux sont enregistrés ?',
    );
    expect(find.text('La ferme compte 12 animaux.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('affiche une aide claire si Gemini n’est pas configuré', (
    tester,
  ) async {
    final service = FauxServiceAgent()
      ..erreur = const ErreurApi(
        'L’assistant IA n’est pas configuré sur le serveur.',
      );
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
        home: AssistantPage(service: service),
      ),
    );

    await tester.tap(find.text('Combien d’animaux sont enregistrés ?'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'L’assistant IA n’est pas configuré. L’administrateur doit vérifier la configuration Gemini du serveur.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
