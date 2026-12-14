import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'auth_service.dart';
import 'contacts_pages.dart';
import 'messagerie_service.dart';
import 'ws_service.dart';

const _vertForet = Color(0xFF145A3A);
const _vert = Color(0xFF16845A);
const _menthe = Color(0xFFE0F2E8);
const _fondSecondaire = Color(0xFFF4F8F5);
const _textePrincipal = Color(0xFF244536);
const _texteSecondaire = Color(0xFF718096);
const _bordure = Color(0xFFE2EBE5);

const _vertMessagerie = [_vert, _vertForet];

List<Color> _degradePour(String identite) {
  var hash = 0x811c9dc5;
  for (final codeUnit in identite.codeUnits) {
    hash = ((hash ^ codeUnit) * 0x01000193) & 0xFFFFFFFF;
  }
  final teinte = (hash % 360).toDouble();
  final saturation = 0.62 + ((hash >> 9) % 20) / 100;
  final luminosite = 0.34 + ((hash >> 16) % 12) / 100;
  return [
    HSLColor.fromAHSL(1, teinte, saturation, luminosite).toColor(),
    HSLColor.fromAHSL(
      1,
      (teinte + 14) % 360,
      saturation,
      luminosite + 0.1,
    ).toColor(),
  ];
}

String _langue(BuildContext context) =>
    Localizations.localeOf(context).languageCode;

String _heureCourte(BuildContext context, DateTime date) {
  final langue = _langue(context);
  final now = DateTime.now();
  final aujourdhui = DateTime(now.year, now.month, now.day);
  final jour = DateTime(date.year, date.month, date.day);
  final ecart = aujourdhui.difference(jour).inDays;
  if (ecart == 0) return DateFormat.Hm(langue).format(date);
  if (ecart < 7) return DateFormat.E(langue).format(date);
  return DateFormat.Md(langue).format(date);
}

String _separateurDate(BuildContext context, DateTime date) {
  final langue = _langue(context);
  final now = DateTime.now();
  final meme =
      now.year == date.year && now.month == date.month && now.day == date.day;
  final heure = DateFormat.Hm(langue).format(date);
  if (meme) return heure;
  return '${DateFormat.MMMEd(langue).format(date)} · $heure';
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.nom,
    this.identite,
    this.groupe = false,
    this.radius = 26,
  });

  final String nom;
  final String? identite;
  final bool groupe;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final identitePropre = identite?.trim();
    final couleurs = _degradePour(
      identitePropre == null || identitePropre.isEmpty ? nom : identitePropre,
    );
    final propre = nom.trim();
    return Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: couleurs,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: groupe
          ? Icon(Icons.groups_rounded, color: Colors.white, size: radius * 1.05)
          : Text(
              propre.isEmpty ? '?' : propre.characters.first.toUpperCase(),
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: radius * 0.85,
              ),
            ),
    );
  }
}

class _BoutonRond extends StatelessWidget {
  const _BoutonRond({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: _menthe,
        foregroundColor: _vertForet,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: Icon(icon, size: 22),
    );
  }
}

/// Conteneur translucide flouté (glassmorphism).
class _Verre extends StatelessWidget {
  const _Verre({required this.child, this.rayon = 24, this.padding});

  final Widget child;
  final double rayon;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(rayon),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: couleurs.surface.withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(rayon),
            border: Border.all(
              color: couleurs.onSurface.withValues(alpha: 0.08),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Liste des discussions
// ---------------------------------------------------------------------------

class MessageriePage extends StatefulWidget {
  const MessageriePage({
    super.key,
    required this.wsService,
    this.conversationIdInitial,
  });

  final WsService wsService;
  final String? conversationIdInitial;

  @override
  State<MessageriePage> createState() => _MessageriePageState();
}

class _MessageriePageState extends State<MessageriePage> {
  final MessagerieService _service = MessagerieService();
  final TextEditingController _recherche = TextEditingController();
  List<ConversationMessagerie> _conversations = [];
  List<ContactMessagerie> _contacts = [];
  String _filtre = 'tout';
  String _requete = '';
  String? _erreur;
  String? _conversationInitialeTraitee;
  bool _chargement = true;
  bool _connexionEtaitActive = false;

  @override
  void initState() {
    super.initState();
    _connexionEtaitActive = widget.wsService.connecte;
    widget.wsService.addListener(_gererConnexionRetablie);
    _charger();
  }

  void _gererConnexionRetablie() {
    final connecte = widget.wsService.connecte;
    if (connecte && !_connexionEtaitActive) unawaited(_charger());
    _connexionEtaitActive = connecte;
  }

  @override
  void dispose() {
    widget.wsService.removeListener(_gererConnexionRetablie);
    _recherche.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    try {
      final conversations = await _service.listerConversations();
      if (!mounted) return;
      setState(() {
        _conversations = conversations;
        _erreur = null;
        _chargement = false;
      });
      _chargerContactsRapides();
      unawaited(_ouvrirConversationInitiale());
    } on ErreurApi catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e.message;
        _chargement = false;
      });
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e.message;
        _chargement = false;
      });
    }
  }

  /// Contacts affichés en haut de la liste (accès rapide). Erreurs ignorées.
  Future<void> _chargerContactsRapides() async {
    try {
      final contacts = await _service.listerContacts();
      if (!mounted) return;
      setState(() => _contacts = contacts);
    } on ErreurApi catch (_) {
    } on FormatException catch (_) {}
  }

  /// Exécute [action] en affichant les erreurs dans un SnackBar.
  Future<T?> _garde<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ErreurApi catch (e) {
      if (mounted) _afficherErreur(e.message);
    } on FormatException catch (e) {
      if (mounted) _afficherErreur(e.message);
    }
    return null;
  }

  Future<void> _nouvelleDiscussion() async {
    final loc = AppLocalizations.of(context)!;
    final contacts = await _garde(_service.listerContacts);
    if (!mounted || contacts == null) return;
    if (contacts.isEmpty) {
      _afficherErreur(loc.messengerNoUsers);
      return;
    }
    final choix = await _selectionnerContacts(
      context,
      contacts: contacts,
      multiple: false,
      titre: loc.messengerNewDiscussion,
      action: loc.messengerContinue,
    );
    if (choix == null || choix.contacts.isEmpty) return;
    await _ouvrirAvec(choix.contacts.single);
  }

  Future<void> _ouvrirAvec(ContactMessagerie contact) async {
    final conversation = await _garde(
      () => _service.ouvrirConversation(contact.id),
    );
    if (!mounted || conversation == null) return;
    await _ouvrirConversation(conversation);
  }

  Future<void> _ouvrirConversationInitiale() async {
    final id = widget.conversationIdInitial;
    if (id == null || id.isEmpty || _conversationInitialeTraitee == id) return;

    final conversation = _conversations
        .where((conversation) => conversation.id == id)
        .firstOrNull;
    _conversationInitialeTraitee = id;
    if (conversation != null) await _ouvrirConversation(conversation);
  }

  Future<void> _nouveauGroupe() async {
    final loc = AppLocalizations.of(context)!;
    final contacts = await _garde(_service.listerContacts);
    if (!mounted || contacts == null) return;
    if (contacts.isEmpty) {
      _afficherErreur(loc.messengerNoUsers);
      return;
    }
    final choix = await _selectionnerContacts(
      context,
      contacts: contacts,
      multiple: true,
      titre: loc.messengerCreateGroup,
      action: loc.messengerCreate,
      demandeTitre: true,
    );
    if (choix == null) return;
    if (choix.contacts.isEmpty) {
      _afficherErreur(loc.messengerSelectOne);
      return;
    }
    if (choix.titre.trim().isEmpty) {
      _afficherErreur(loc.messengerGroupNameRequired);
      return;
    }
    final conversation = await _garde(
      () => _service.creerGroupe(
        titre: choix.titre.trim(),
        membres: choix.contacts.map((contact) => contact.id).toList(),
      ),
    );
    if (!mounted || conversation == null) return;
    await _ouvrirConversation(conversation);
  }

  Future<void> _ouvrirConversation(ConversationMessagerie conversation) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            ConversationPage(service: _service, conversation: conversation),
      ),
    );
    if (mounted) await _charger();
  }

  void _afficherErreur(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
      );
  }

  String _nomContact(ConversationMessagerie c, String? utilisateurId) {
    if (c.estGroupe) return c.titre;
    final autre = c.membres
        .where((membre) => membre.id != utilisateurId)
        .firstOrNull;
    return autre?.nomComplet ?? c.titre;
  }

  String _identiteAvatar(
    ConversationMessagerie conversation,
    String? utilisateurId,
  ) {
    if (conversation.estGroupe) return conversation.id;
    return conversation.membres
            .where((membre) => membre.id != utilisateurId)
            .firstOrNull
            ?.id ??
        _nomContact(conversation, utilisateurId);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final utilisateurId = AuthService.instance.utilisateur?.id;

    final conversations =
        _conversations.where((conversation) {
          if (_filtre == 'prives' && conversation.estGroupe) return false;
          if (_filtre == 'groupes' && !conversation.estGroupe) return false;
          return _nomContact(
            conversation,
            utilisateurId,
          ).toLowerCase().contains(_requete);
        }).toList()..sort((a, b) {
          final da = a.dernierMessage?.creeLe;
          final db = b.dernierMessage?.creeLe;
          if (da == null && db == null) return 0;
          if (da == null) return 1;
          if (db == null) return -1;
          return db.compareTo(da);
        });

    final contactsRapides = _contacts
        .where((contact) => contact.id != utilisateurId)
        .take(15)
        .toList();
    final afficherContacts =
        _requete.isEmpty && _filtre == 'tout' && contactsRapides.isNotEmpty;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 16, 6),
                  child: Row(
                    children: [
                      if (Navigator.of(context).canPop())
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          style: IconButton.styleFrom(
                            backgroundColor: _menthe,
                            foregroundColor: _vertForet,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.arrow_back_rounded),
                        )
                      else
                        const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          loc.messengerTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _vertForet,
                            fontSize: 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      _BoutonRond(
                        icon: Icons.contact_phone_outlined,
                        tooltip: loc.phoneDirectoryTitle,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AnnuaireTelephoniquePage(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _BoutonRond(
                        icon: Icons.edit_square,
                        tooltip: loc.messengerNewConversation,
                        onPressed: _afficherNouveauMenu,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                  child: TextField(
                    controller: _recherche,
                    onChanged: (value) =>
                        setState(() => _requete = value.trim().toLowerCase()),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: loc.messengerSearch,
                      hintStyle: const TextStyle(color: _texteSecondaire),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: _vert,
                      ),
                      suffixIcon: _requete.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _recherche.clear();
                                setState(() => _requete = '');
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                color: _texteSecondaire,
                              ),
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(17),
                        borderSide: const BorderSide(color: _bordure),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(17),
                        borderSide: const BorderSide(color: _vert, width: 1.4),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _chipFiltre('tout', loc.messengerAll),
                      _chipFiltre('prives', loc.messengerPrivate),
                      _chipFiltre('groupes', loc.messengerGroups),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: _chargement
                      ? const Center(
                          child: CircularProgressIndicator(color: _vert),
                        )
                      : _erreur != null
                      ? _etatErreur(loc)
                      : RefreshIndicator(
                          color: _vert,
                          backgroundColor: Colors.white,
                          onRefresh: _charger,
                          child: CustomScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            slivers: [
                              if (afficherContacts)
                                SliverToBoxAdapter(
                                  child: _rangeeContacts(contactsRapides, loc),
                                ),
                              if (conversations.isEmpty)
                                SliverFillRemaining(
                                  hasScrollBody: false,
                                  child: _etatVide(
                                    titre:
                                        _conversations.isEmpty &&
                                            _requete.isEmpty
                                        ? loc.messengerNoConversations
                                        : loc.messengerNoSearchResults,
                                    description:
                                        _conversations.isEmpty &&
                                            _requete.isEmpty
                                        ? loc.messengerNoConversationsDescription
                                        : null,
                                    icone:
                                        _conversations.isEmpty &&
                                            _requete.isEmpty
                                        ? Icons.forum_outlined
                                        : Icons.search_off_rounded,
                                  ),
                                )
                              else
                                SliverPadding(
                                  padding: const EdgeInsets.fromLTRB(
                                    14,
                                    4,
                                    14,
                                    24,
                                  ),
                                  sliver: SliverList.builder(
                                    itemCount: conversations.length,
                                    itemBuilder: (context, index) =>
                                        _tuileConversation(
                                          conversations[index],
                                          utilisateurId,
                                        ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chipFiltre(String valeur, String label) {
    final actif = _filtre == valeur;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: actif,
        showCheckmark: false,
        onSelected: (_) => setState(() => _filtre = valeur),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        shape: const StadiumBorder(),
        side: BorderSide(color: actif ? _vert : _bordure),
        backgroundColor: Colors.white,
        selectedColor: _vert,
        pressElevation: 0,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: actif ? Colors.white : _vertForet,
        ),
      ),
    );
  }

  Widget _rangeeContacts(
    List<ContactMessagerie> contacts,
    AppLocalizations loc,
  ) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            children: [
              const Icon(Icons.people_alt_outlined, size: 19, color: _vert),
              const SizedBox(width: 8),
              Text(
                loc.messengerRecentContacts,
                style: const TextStyle(
                  color: _textePrincipal,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 88,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: contacts.length,
            itemBuilder: (context, index) {
              final contact = contacts[index];
              final prenom = contact.prenom.isEmpty
                  ? contact.nom
                  : contact.prenom;
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _ouvrirAvec(contact),
                  child: SizedBox(
                    width: 64,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Avatar(
                          nom: contact.nomComplet,
                          identite: contact.id,
                          radius: 23,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          prenom,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _textePrincipal,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _etatErreur(AppLocalizations loc) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 48,
            color: _texteSecondaire,
          ),
          const SizedBox(height: 12),
          Text(
            _erreur ?? loc.messengerLoadingError,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _textePrincipal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              setState(() => _chargement = true);
              _charger();
            },
            icon: const Icon(Icons.refresh_rounded),
            label: Text(loc.messengerRetry),
            style: FilledButton.styleFrom(
              backgroundColor: _vert,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _etatVide({
    required String titre,
    String? description,
    required IconData icone,
  }) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: _fondSecondaire,
              shape: BoxShape.circle,
            ),
            child: Icon(icone, size: 36, color: _vert),
          ),
          const SizedBox(height: 16),
          Text(
            titre,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _textePrincipal,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          if (description != null) ...[
            const SizedBox(height: 6),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _texteSecondaire),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _tuileConversation(
    ConversationMessagerie conversation,
    String? utilisateurId,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: Colors.white,
        elevation: 0.6,
        shadowColor: _vertForet.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: _bordure),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _ouvrirConversation(conversation),
          child: _contenuTuile(conversation, utilisateurId),
        ),
      ),
    );
  }

  Widget _contenuTuile(
    ConversationMessagerie conversation,
    String? utilisateurId,
  ) {
    final loc = AppLocalizations.of(context)!;
    final titre = _nomContact(conversation, utilisateurId);
    final dernier = conversation.dernierMessage;
    final apercu = dernier == null
        ? loc.messengerNoMessages
        : dernier.supprimePourTous
        ? loc.messengerMessageDeleted
        : '${dernier.senderId == utilisateurId ? '${loc.messengerYou} : ' : ''}'
              '${dernier.texte}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          _Avatar(
            nom: titre,
            identite: _identiteAvatar(conversation, utilisateurId),
            groupe: conversation.estGroupe,
            radius: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        titre.isEmpty ? loc.messengerTitle : titre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _textePrincipal,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (dernier != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        _heureCourte(context, dernier.creeLe),
                        style: const TextStyle(
                          color: _texteSecondaire,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  apercu,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _texteSecondaire, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _afficherNouveauMenu() async {
    final loc = AppLocalizations.of(context)!;
    final choix = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_add_alt_1)),
              title: Text(
                loc.messengerNewDiscussion,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () => Navigator.pop(context, 'discussion'),
            ),
            ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.group_add_outlined),
              ),
              title: Text(
                loc.messengerCreateGroup,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () => Navigator.pop(context, 'groupe'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (choix == 'discussion') await _nouvelleDiscussion();
    if (choix == 'groupe') await _nouveauGroupe();
  }
}

// ---------------------------------------------------------------------------
// Page de conversation
// ---------------------------------------------------------------------------

class ConversationPage extends StatefulWidget {
  const ConversationPage({
    super.key,
    required this.service,
    required this.conversation,
  });

  final MessagerieService service;
  final ConversationMessagerie conversation;

  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  final TextEditingController _message = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final Set<String> _heuresVisibles = {};
  late ConversationMessagerie _conversation;
  List<MessageMessagerie> _messages = [];
  bool _chargement = true;
  bool _envoiEnCours = false;
  bool _chargementMessagesEnCours = false;
  bool _afficherBoutonBas = false;
  String? _erreur;
  Timer? _actualisation;

  @override
  void initState() {
    super.initState();
    _conversation = widget.conversation;
    _scroll.addListener(_surDefilement);
    _chargerMessages(initial: true);
    _actualisation = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _chargerMessages(),
    );
  }

  @override
  void dispose() {
    _actualisation?.cancel();
    _message.dispose();
    _scroll.removeListener(_surDefilement);
    _scroll.dispose();
    super.dispose();
  }

  void _surDefilement() {
    if (!_scroll.hasClients) return;
    final loin =
        _scroll.position.maxScrollExtent - _scroll.position.pixels > 400;
    if (loin != _afficherBoutonBas) setState(() => _afficherBoutonBas = loin);
  }

  Future<void> _chargerMessages({bool initial = false}) async {
    if (_chargementMessagesEnCours) return;
    _chargementMessagesEnCours = true;
    final presDuBas =
        !_scroll.hasClients ||
        _scroll.position.maxScrollExtent - _scroll.position.pixels < 180;
    try {
      final messages = await widget.service.listerMessages(
        widget.conversation.id,
      );
      if (!mounted) return;
      final nouvelArrivant = messages.length > _messages.length;
      setState(() {
        _messages = messages;
        _erreur = null;
        _chargement = false;
      });
      if (initial || (presDuBas && nouvelArrivant)) _allerEnBas(!initial);
    } on ErreurApi catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e.message;
        if (initial || _messages.isEmpty) _chargement = false;
      });
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = e.message;
        if (initial || _messages.isEmpty) _chargement = false;
      });
    } finally {
      _chargementMessagesEnCours = false;
    }
  }

  void _allerEnBas([bool animer = true]) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final cible = _scroll.position.maxScrollExtent;
      if (animer) {
        _scroll.animateTo(
          cible,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      } else {
        _scroll.jumpTo(cible);
      }
    });
  }

  Future<void> _envoyer() async {
    final texte = _message.text.trim();
    if (texte.isEmpty || _envoiEnCours) return;
    setState(() => _envoiEnCours = true);
    try {
      await widget.service.envoyerMessage(widget.conversation.id, texte);
      if (!mounted) return;
      _message.clear();
      await _chargerMessages();
      _allerEnBas();
    } on ErreurApi catch (e) {
      if (mounted) _afficherErreur(e.message);
    } on FormatException catch (e) {
      if (mounted) _afficherErreur(e.message);
    } finally {
      if (mounted) setState(() => _envoiEnCours = false);
    }
  }

  Future<void> _ouvrirOptionsSuppression(MessageMessagerie message) async {
    if (message.senderId != AuthService.instance.utilisateur?.id ||
        message.supprimePourTous) {
      return;
    }
    final loc = AppLocalizations.of(context)!;
    final portee = await showModalBottomSheet<PorteeSuppressionMessage>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text(
                loc.messengerDeleteMessage,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: Text(loc.messengerDeleteForMe),
              onTap: () => Navigator.pop(context, PorteeSuppressionMessage.moi),
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever_outlined),
              title: Text(loc.messengerDeleteForEveryone),
              onTap: () =>
                  Navigator.pop(context, PorteeSuppressionMessage.tous),
            ),
          ],
        ),
      ),
    );
    if (portee == null || !mounted) return;
    try {
      await widget.service.supprimerMessage(
        _conversation.id,
        message.id,
        portee: portee,
      );
      await _chargerMessages();
    } on ErreurApi catch (e) {
      if (mounted) _afficherErreur(e.message);
    } on FormatException catch (e) {
      if (mounted) _afficherErreur(e.message);
    }
  }

  Future<void> _ajouterParticipants() async {
    final loc = AppLocalizations.of(context)!;
    try {
      final contacts = await widget.service.listerContacts();
      if (!mounted) return;
      final membresActuels = _conversation.membres
          .map((membre) => membre.id)
          .toSet();
      final disponibles = contacts
          .where((contact) => !membresActuels.contains(contact.id))
          .toList();
      if (disponibles.isEmpty) {
        _afficherErreur(loc.messengerNoUsers);
        return;
      }
      final choix = await _selectionnerContacts(
        context,
        contacts: disponibles,
        multiple: true,
        titre: loc.messengerAddMembers,
        action: loc.messengerAddMembers,
      );
      if (choix == null || choix.contacts.isEmpty) return;
      final conversation = await widget.service.ajouterMembres(
        _conversation.id,
        choix.contacts.map((contact) => contact.id).toList(),
      );
      if (!mounted) return;
      setState(() => _conversation = conversation);
      await _chargerMessages();
    } on ErreurApi catch (e) {
      if (mounted) _afficherErreur(e.message);
    } on FormatException catch (e) {
      if (mounted) _afficherErreur(e.message);
    }
  }

  void _afficherErreur(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
      );
  }

  ContactMessagerie? _autreMembre() {
    final moi = AuthService.instance.utilisateur?.id;
    return _conversation.membres
        .where((membre) => membre.id != moi)
        .firstOrNull;
  }

  String _nomConversation() {
    if (_conversation.estGroupe) return _conversation.titre;
    return _autreMembre()?.nomComplet ?? widget.conversation.titre;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final couleurs = Theme.of(context).colorScheme;
    final moi = AuthService.instance.utilisateur?.id;
    final nom = _nomConversation();
    final sousTitre = _conversation.estGroupe
        ? '${_conversation.membres.length} ${loc.messengerMembers}'
        : _autreMembre()?.role;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(color: couleurs.surface.withValues(alpha: 0.6)),
          ),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            _Avatar(
              nom: nom,
              identite: _conversation.estGroupe
                  ? _conversation.id
                  : _autreMembre()?.id ?? nom,
              groupe: _conversation.estGroupe,
              radius: 19,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                    ),
                  ),
                  if (sousTitre != null && sousTitre.isNotEmpty)
                    Text(
                      sousTitre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: couleurs.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (_conversation.estGroupe)
            IconButton(
              tooltip: loc.messengerAddMembers,
              onPressed: _ajouterParticipants,
              icon: Icon(Icons.person_add_alt_1, color: couleurs.primary),
            ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
            ),
          ),
          Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(child: _corps(loc, moi)),
                    Positioned(
                      right: 16,
                      bottom: 12,
                      child: AnimatedScale(
                        scale: _afficherBoutonBas ? 1 : 0,
                        duration: const Duration(milliseconds: 150),
                        child: FloatingActionButton.small(
                          heroTag: null,
                          elevation: 2,
                          onPressed: _allerEnBas,
                          child: const Icon(Icons.keyboard_arrow_down_rounded),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _barreSaisie(loc),
            ],
          ),
        ],
      ),
    );
  }

  Widget _corps(AppLocalizations loc, String? moi) {
    if (_chargement) return const Center(child: CircularProgressIndicator());
    if (_erreur != null && _messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_erreur!),
            TextButton(
              onPressed: () {
                setState(() => _chargement = true);
                _chargerMessages(initial: true);
              },
              child: Text(loc.messengerRetry),
            ),
          ],
        ),
      );
    }
    if (_messages.isEmpty) {
      final nom = _nomConversation();
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Avatar(
              nom: nom,
              identite: _conversation.estGroupe
                  ? _conversation.id
                  : _autreMembre()?.id ?? nom,
              groupe: _conversation.estGroupe,
              radius: 40,
            ),
            const SizedBox(height: 12),
            Text(
              nom,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            const SizedBox(height: 4),
            Text(loc.messengerNoMessages),
          ],
        ),
      );
    }
    return Column(
      children: [
        if (_erreur != null)
          MaterialBanner(
            content: Text(_erreur!),
            actions: [
              TextButton(
                onPressed: () => _chargerMessages(),
                child: Text(loc.messengerRetry),
              ),
            ],
          ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(
              10,
              MediaQuery.paddingOf(context).top + kToolbarHeight + 8,
              10,
              12,
            ),
            itemCount: _messages.length,
            itemBuilder: (context, index) => _elementMessage(index, moi),
          ),
        ),
      ],
    );
  }

  static const _ecartSeparateur = Duration(minutes: 30);

  Widget _elementMessage(int index, String? moi) {
    final message = _messages[index];
    final precedent = index > 0 ? _messages[index - 1] : null;
    final suivant = index < _messages.length - 1 ? _messages[index + 1] : null;

    final separateur =
        precedent == null ||
        message.creeLe.difference(precedent.creeLe) >= _ecartSeparateur;
    final groupeAvecPrecedent =
        !separateur &&
        // ignore: unnecessary_null_comparison
        precedent != null &&
        precedent.senderId == message.senderId;
    final groupeAvecSuivant =
        suivant != null &&
        suivant.senderId == message.senderId &&
        suivant.creeLe.difference(message.creeLe) < _ecartSeparateur;

    return Column(
      children: [
        if (separateur)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: _Verre(
              rayon: 14,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Text(
                _separateurDate(context, message.creeLe),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        _bulle(
          message,
          moi,
          premier: !groupeAvecPrecedent,
          dernier: !groupeAvecSuivant,
        ),
      ],
    );
  }

  Widget _bulle(
    MessageMessagerie message,
    String? utilisateurId, {
    required bool premier,
    required bool dernier,
  }) {
    final estMoi = message.senderId == utilisateurId;
    final loc = AppLocalizations.of(context)!;
    final membre = _conversation.membres
        .where((contact) => contact.id == message.senderId)
        .firstOrNull;
    final couleurs = Theme.of(context).colorScheme;
    const grand = Radius.circular(20);
    const petit = Radius.circular(5);

    final rayon = BorderRadiusDirectional.only(
      topStart: estMoi ? grand : (premier ? grand : petit),
      bottomStart: estMoi ? grand : (dernier ? grand : petit),
      topEnd: estMoi ? (premier ? grand : petit) : grand,
      bottomEnd: estMoi ? (dernier ? grand : petit) : grand,
    );

    final afficherAvatar = !estMoi && _conversation.estGroupe;
    final heureVisible = _heuresVisibles.contains(message.id);

    final bulle = GestureDetector(
      onTap: () => setState(() {
        if (!_heuresVisibles.remove(message.id)) {
          _heuresVisibles.add(message.id);
        }
      }),
      onLongPress: estMoi && !message.supprimePourTous
          ? () => _ouvrirOptionsSuppression(message)
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: rayon,
          color: estMoi && !message.supprimePourTous
              ? null
              : couleurs.surface.withValues(alpha: 0.94),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
          gradient: estMoi && !message.supprimePourTous
              ? const LinearGradient(
                  colors: _vertMessagerie,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
        ),
        child: Text(
          message.supprimePourTous
              ? loc.messengerMessageDeleted
              : message.texte,
          style: TextStyle(
            fontSize: 15.5,
            height: 1.25,
            color: message.supprimePourTous
                ? couleurs.onSurfaceVariant
                : estMoi
                ? Colors.white
                : couleurs.onSurface,
            fontStyle: message.supprimePourTous
                ? FontStyle.italic
                : FontStyle.normal,
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(top: premier ? 6 : 0, bottom: dernier ? 2 : 2),
      child: Row(
        mainAxisAlignment: estMoi
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (afficherAvatar)
            SizedBox(
              width: 34,
              child: dernier
                  ? _Avatar(
                      nom: membre?.nomComplet ?? '',
                      identite: membre?.id,
                      radius: 14,
                    )
                  : null,
            ),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.75,
              ),
              child: Column(
                crossAxisAlignment: estMoi
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  if (afficherAvatar && premier)
                    Padding(
                      padding: const EdgeInsets.only(left: 12, bottom: 2),
                      child: Text(
                        membre?.nomComplet ?? '',
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: couleurs.onSurfaceVariant),
                      ),
                    ),
                  bulle,
                  AnimatedSize(
                    duration: const Duration(milliseconds: 150),
                    child: heureVisible
                        ? Padding(
                            padding: const EdgeInsets.only(
                              top: 3,
                              left: 6,
                              right: 6,
                            ),
                            child: Text(
                              DateFormat.Hm(_langue(context))
                                  .format(message.creeLe),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: couleurs.onSurfaceVariant),
                            ),
                          )
                        : const SizedBox(width: 0, height: 0),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _barreSaisie(AppLocalizations loc) {
    final couleurs = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: _Verre(
                rayon: 26,
                child: TextField(
                  controller: _message,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    hintText: loc.messengerMessageHint,
                    filled: false,
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                  ),
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _message,
              builder: (context, valeur, _) {
                final actif = valeur.text.trim().isNotEmpty || _envoiEnCours;
                return Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: Tooltip(
                    message: loc.messengerSend,
                    child: GestureDetector(
                      onTap: _envoiEnCours ? null : _envoyer,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: actif
                              ? const LinearGradient(
                                  colors: _vertMessagerie,
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : null,
                          color: actif
                              ? null
                              : couleurs.surface.withValues(alpha: 0.7),
                          boxShadow: actif
                              ? [
                                  BoxShadow(
                                    color: _vertMessagerie.first.withValues(
                                      alpha: 0.4,
                                    ),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: _envoiEnCours
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(
                                  Icons.send_rounded,
                                  size: 22,
                                  color: actif
                                      ? Colors.white
                                      : couleurs.onSurfaceVariant,
                                ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sélecteur de contacts (bottom sheet)
// ---------------------------------------------------------------------------

class _ChoixContacts {
  const _ChoixContacts({required this.contacts, this.titre = ''});

  final List<ContactMessagerie> contacts;
  final String titre;
}

Future<_ChoixContacts?> _selectionnerContacts(
  BuildContext context, {
  required List<ContactMessagerie> contacts,
  required bool multiple,
  required String titre,
  required String action,
  bool demandeTitre = false,
}) {
  return showModalBottomSheet<_ChoixContacts>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _SelecteurContacts(
      contacts: contacts,
      multiple: multiple,
      titre: titre,
      action: action,
      demandeTitre: demandeTitre,
    ),
  );
}

class _SelecteurContacts extends StatefulWidget {
  const _SelecteurContacts({
    required this.contacts,
    required this.multiple,
    required this.titre,
    required this.action,
    required this.demandeTitre,
  });

  final List<ContactMessagerie> contacts;
  final bool multiple;
  final String titre;
  final String action;
  final bool demandeTitre;

  @override
  State<_SelecteurContacts> createState() => _SelecteurContactsState();
}

class _SelecteurContactsState extends State<_SelecteurContacts> {
  final Set<String> _selection = {};
  final TextEditingController _titreGroupe = TextEditingController();
  String _requete = '';
  String? _erreurTitre;

  @override
  void dispose() {
    _titreGroupe.dispose();
    super.dispose();
  }

  void _valider() {
    final loc = AppLocalizations.of(context)!;
    if (widget.demandeTitre && _titreGroupe.text.trim().isEmpty) {
      setState(() => _erreurTitre = loc.messengerGroupNameRequired);
      return;
    }
    Navigator.pop(
      context,
      _ChoixContacts(
        contacts: widget.contacts
            .where((contact) => _selection.contains(contact.id))
            .toList(),
        titre: _titreGroupe.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final couleurs = Theme.of(context).colorScheme;
    final visibles = widget.contacts
        .where((c) => c.nomComplet.toLowerCase().contains(_requete))
        .toList();
    final selectionnes = widget.contacts
        .where((contact) => _selection.contains(contact.id))
        .toList();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  widget.titre,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            if (widget.demandeTitre)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: TextField(
                  controller: _titreGroupe,
                  maxLength: 80,
                  onChanged: (_) {
                    if (_erreurTitre != null) {
                      setState(() => _erreurTitre = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: loc.messengerGroupName,
                    errorText: _erreurTitre,
                    counterText: '',
                    prefixIcon: const Icon(Icons.group_outlined),
                    filled: true,
                    fillColor: couleurs.surfaceContainerHighest,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                onChanged: (v) =>
                    setState(() => _requete = v.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: loc.messengerSearch,
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: couleurs.surfaceContainerHighest,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            if (selectionnes.isNotEmpty)
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: selectionnes.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final contact = selectionnes[index];
                    return InputChip(
                      avatar: _Avatar(
                        nom: contact.nomComplet,
                        identite: contact.id,
                        radius: 12,
                      ),
                      label: Text(contact.nomComplet),
                      onDeleted: () =>
                          setState(() => _selection.remove(contact.id)),
                    );
                  },
                ),
              ),
            Expanded(
              child: ListView.builder(
                itemCount: visibles.length,
                itemBuilder: (context, index) {
                  final contact = visibles[index];
                  final choisi = _selection.contains(contact.id);
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    leading: _Avatar(
                      nom: contact.nomComplet,
                      identite: contact.id,
                      radius: 22,
                    ),
                    title: Text(
                      contact.nomComplet,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      contact.role == 'superadmin'
                          ? loc.usersClientRole
                          : loc.usersTitle,
                    ),
                    trailing: widget.multiple
                        ? Icon(
                            choisi
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: choisi ? couleurs.primary : couleurs.outline,
                          )
                        : null,
                    onTap: () {
                      if (!widget.multiple) {
                        Navigator.pop(
                          context,
                          _ChoixContacts(contacts: [contact]),
                        );
                        return;
                      }
                      setState(() {
                        if (choisi) {
                          _selection.remove(contact.id);
                        } else {
                          _selection.add(contact.id);
                        }
                      });
                    },
                  );
                },
              ),
            ),
            if (widget.multiple)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _selection.isEmpty ? null : _valider,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        _selection.isEmpty
                            ? widget.action
                            : '${widget.action} (${_selection.length})',
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
