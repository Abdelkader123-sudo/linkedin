import 'package:flutter/material.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'app_theme.dart';
import 'assistant_service.dart';
import 'auth_service.dart';
import 'locale_controller.dart';

class AssistantPage extends StatefulWidget {
  const AssistantPage({super.key, this.service});

  final ServiceConversationAgent? service;

  @override
  State<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends State<AssistantPage> {
  final _saisie = TextEditingController();
  final _defilement = ScrollController();
  final List<MessageAgent> _messages = [];
  bool _envoiEnCours = false;
  String? _erreur;

  ServiceConversationAgent get _service =>
      widget.service ?? const AssistantApiService();

  String _messageErreurApi(ErreurApi erreur, AppLocalizations loc) =>
      switch (erreur.message) {
        'L’assistant IA n’est pas configuré sur le serveur.' =>
          loc.assistantNotConfigured,
        'La requête Gemini ou la clé configurée sur le serveur est invalide.' =>
          loc.assistantInvalidKey,
        'La clé Gemini configurée sur le serveur est invalide.' =>
          loc.assistantInvalidKey,
        'Le quota ou la limite de requêtes Gemini est atteint.' =>
          loc.assistantQuota,
        'Le modèle Gemini configuré sur le serveur est introuvable.' =>
          loc.assistantModelMissing,
        'Erreur serveur (404).' => loc.assistantBackendMissing,
        _ => loc.assistantError,
      };

  @override
  void dispose() {
    _saisie.dispose();
    _defilement.dispose();
    super.dispose();
  }

  Future<void> _envoyer({
    String? questionSuggeree,
    bool nouvelleQuestion = true,
  }) async {
    if (_envoiEnCours) return;
    String? question;
    if (nouvelleQuestion) {
      question = (questionSuggeree ?? _saisie.text).trim();
      if (question.isEmpty) return;
    } else if (_messages.isEmpty || _messages.last.role != 'user') {
      return;
    }

    setState(() {
      if (nouvelleQuestion) {
        _messages.add(MessageAgent(role: 'user', content: question!));
        _saisie.clear();
      }
      _envoiEnCours = true;
      _erreur = null;
    });
    _allerEnBas();

    try {
      final reponse = await _service.repondre(List.unmodifiable(_messages));
      if (!mounted) return;
      setState(() {
        _messages.add(MessageAgent(role: 'assistant', content: reponse));
      });
    } on ErreurConnexionApi {
      if (mounted) {
        setState(
          () => _erreur = AppLocalizations.of(context)!.assistantNetworkError,
        );
      }
    } on ErreurApi catch (erreur) {
      debugPrint('Requête assistant refusée : ${erreur.message}');
      if (mounted) {
        final loc = AppLocalizations.of(context)!;
        setState(() => _erreur = _messageErreurApi(erreur, loc));
      }
    } on FormatException {
      if (mounted) {
        setState(
          () =>
              _erreur = AppLocalizations.of(context)!.assistantInvalidResponse,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _envoiEnCours = false);
        _allerEnBas();
      }
    }
  }

  Future<void> _retenter() => _envoyer(nouvelleQuestion: false);

  void _allerEnBas() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_defilement.hasClients) return;
      _defilement.animateTo(
        _defilement.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Widget _message(MessageAgent message, FermePalette palette) {
    final utilisateur = message.role == 'user';
    return Align(
      alignment: utilisateur
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 340),
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: utilisateur ? palette.primary : palette.surface,
          borderRadius: BorderRadius.circular(18),
          border: utilisateur ? null : Border.all(color: palette.border),
        ),
        child: SelectableText(
          message.content,
          style: TextStyle(
            color: utilisateur
                ? Theme.of(context).colorScheme.onPrimary
                : palette.textPrimary,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _accueil(AppLocalizations loc, FermePalette palette) =>
      SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 44,
                color: palette.primary,
              ),
              const SizedBox(height: 12),
              Text(
                loc.assistantWelcome,
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.textPrimary, height: 1.45),
              ),
              const SizedBox(height: 20),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  loc.assistantExamplesTitle,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              for (final exemple in [
                loc.assistantExampleAnimals,
                loc.assistantExampleCattle,
                loc.assistantExampleUsers,
              ])
                SizedBox(
                  width: double.infinity,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ActionChip(
                      avatar: Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 16,
                        color: palette.primary,
                      ),
                      label: Text(exemple),
                      onPressed: _envoiEnCours
                          ? null
                          : () => _envoyer(questionSuggeree: exemple),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );

  Widget _erreurWidget(AppLocalizations loc, FermePalette palette) => Container(
    margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: palette.error.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: palette.error.withValues(alpha: 0.25)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(_erreur!, style: TextStyle(color: palette.error)),
        ),
        TextButton(
          onPressed: _envoiEnCours ? null : _retenter,
          child: Text(loc.assistantRetry),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final palette = FermePalette.of(context);
    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        surfaceTintColor: Colors.transparent,
        title: Text(loc.assistantTitle),
        actions: [
          IconButton(
            tooltip: loc.languageSelection,
            onPressed: () {
              final estArabe =
                  Localizations.localeOf(context).languageCode == 'ar';
              appLocaleController.changer(estArabe ? 'fr' : 'ar');
            },
            icon: const Icon(Icons.language_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _accueil(loc, palette)
                : ListView.builder(
                    controller: _defilement,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                    itemCount: _messages.length + (_envoiEnCours ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            loc.assistantThinking,
                            style: TextStyle(color: palette.textSecondary),
                          ),
                        );
                      }
                      return _message(_messages[index], palette);
                    },
                  ),
          ),
          if (_erreur != null) _erreurWidget(loc, palette),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border(top: BorderSide(color: palette.border)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _saisie,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _envoyer(),
                      decoration: InputDecoration(
                        hintText: loc.assistantInputHint,
                        filled: true,
                        fillColor: palette.surfaceSecondary,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(color: palette.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(color: palette.border),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    tooltip: loc.assistantSend,
                    onPressed: _envoiEnCours ? null : () => _envoyer(),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
