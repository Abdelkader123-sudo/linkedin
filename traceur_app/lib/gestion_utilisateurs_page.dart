// lib/gestion_utilisateurs_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'auth_service.dart';
import 'utilisateurs_cache_service.dart';
import 'ws_service.dart';

const Color _encre = Color(0xFF12301F);
const Color _secondaire = Color(0xFF4F6157);
const Color _rouge = Color(0xFFB33C42);

const Color _gestionVertForet = Color(0xFF145A3A);
const Color _gestionVert = Color(0xFF16845A);
const Color _gestionMenthe = Color(0xFFE0F2E8);
const Color _gestionFondChamp = Color(0xFFF7FAF8);
const Color _gestionTexte = Color(0xFF244536);
const Color _gestionTexteSecondaire = Color(0xFF718096);
const Color _gestionBordure = Color(0xFFE2EBE5);
const Color _gestionErreur = Color(0xFFD94B50);

const double _largeurMax = 640;

const Map<String, List<String>> _groupesPagesAutorisees = {
  'tracking': ['map', 'history', 'worktime'],
  'herd': ['herds', 'animals', 'health', 'animal_sales'],
  'communication': ['alerts', 'notifications', 'messages'],
  'assistant': ['assistant'],
  'other': ['settings'],
};

const List<BoxShadow> _ombreLegere = [
  BoxShadow(color: Color(0x0B145A3A), blurRadius: 10, offset: Offset(0, 3)),
];

String _traduireErreurApi(String message, AppLocalizations loc) {
  if (message ==
      'Connexion impossible. Vérifiez votre réseau puis réessayez.') {
    return loc.authNetworkError;
  }
  if (message == 'Certaines informations sont invalides.') {
    return loc.authInvalidInformation;
  }
  if (message == erreurPageNotificationsNonSupportee) {
    return loc.usersNotificationsBackendUnsupported;
  }
  final erreurChamp = RegExp(r'^validation_nouvel_utilisateur:([^:]+):([^:]+)$')
      .firstMatch(message);
  if (erreurChamp != null) {
    final champ = erreurChamp.group(1)!;
    final type = erreurChamp.group(2)!;
    if (champ == 'age' && type == 'missing') {
      return loc.usersBackendRequiresAge;
    }
    final libelle = switch (champ) {
      'nom' => loc.authName,
      'prenom' => loc.usersFirstName,
      'residence' => loc.usersResidence,
      'telephone' => loc.usersPhone,
      'cin' => loc.usersCinPassword,
      _ => loc.usersAccessiblePages,
    };
    if (type == 'string_too_long') {
      final limite = switch (champ) {
        'nom' || 'prenom' => 60,
        'residence' => 120,
        'telephone' => 20,
        'cin' => 8,
        _ => 0,
      };
      return loc.usersFieldTooLong(libelle, limite);
    }
    return switch (champ) {
      'telephone' => loc.usersPhoneInvalid,
      'cin' => loc.usersCinInvalid,
      'pages_autorisees' => loc.usersSelectPage,
      _ => loc.settingsInvalidValue(libelle),
    };
  }
  final code = RegExp(r'^Erreur serveur \((\d+)\)\.$').firstMatch(message);
  if (code != null) {
    return loc.authServerError(int.parse(code.group(1)!));
  }
  return message;
}

String _libellePage(String page, AppLocalizations loc) => switch (page) {
  'map' => loc.mapTab,
  'herds' => loc.herdsTab,
  'alerts' => loc.alertsTab,
  'notifications' => loc.notificationsTitle,
  'animals' => loc.animalsTab,
  'health' => loc.healthTab,
  'history' => loc.historyTab,
  'worktime' => loc.workTimeTab,
  'messages' => loc.messengerTab,
  'assistant' => loc.assistantTitle,
  'settings' => loc.settingsTab,
  'animal_sales' => loc.animalSaleTab,
  _ => throw StateError('Page inconnue : $page'),
};

// ---------------------------------------------------------------------------
// Liste des utilisateurs (réservée au super admin)
// ---------------------------------------------------------------------------
class GestionUtilisateursPage extends StatefulWidget {
  const GestionUtilisateursPage({super.key, required this.service});

  final WsService service;

  @override
  State<GestionUtilisateursPage> createState() =>
      _GestionUtilisateursPageState();
}

class _GestionUtilisateursPageState extends State<GestionUtilisateursPage> {
  final ScrollController _controleurListe = ScrollController();
  final TextEditingController _rechercheController = TextEditingController();
  final _utilisateurs = UtilisateursCacheService();
  late Future<List<Utilisateur>> _futur;
  String _recherche = '';
  bool _connexionEtaitActive = false;

  @override
  void initState() {
    super.initState();
    _connexionEtaitActive = widget.service.connecte;
    widget.service.addListener(_gererConnexionRetablie);
    _futur = _utilisateurs.lister();
  }

  void _gererConnexionRetablie() {
    final connecte = widget.service.connecte;
    if (connecte && !_connexionEtaitActive) _recharger();
    _connexionEtaitActive = connecte;
  }

  @override
  void dispose() {
    widget.service.removeListener(_gererConnexionRetablie);
    _controleurListe.dispose();
    _rechercheController.dispose();
    super.dispose();
  }

  void _recharger() {
    setState(() {
      _futur = _utilisateurs.lister();
    });
  }

  Future<List<Utilisateur>> _listeActuelle() async {
    try {
      return await _futur;
    } catch (_) {
      return [];
    }
  }

  Future<void> _ajouter() async {
    final cree = await Navigator.of(context).push<Utilisateur>(
      MaterialPageRoute(builder: (_) => const FormulaireUtilisateurPage()),
    );
    if (cree == null || !mounted) return;
    setState(() {
      _futur = _utilisateurs.lister().then((utilisateurs) async {
        final autres = utilisateurs.where((u) {
          final memeNom =
              u.nom.trim().toLowerCase() == cree.nom.trim().toLowerCase();
          final memePrenom =
              u.prenom.trim().toLowerCase() == cree.prenom.trim().toLowerCase();
          return u.id != cree.id && !(memeNom && memePrenom);
        });
        final maj = [cree, ...autres];
        await _utilisateurs.enregistrerCache(maj);
        return maj;
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controleurListe.hasClients) _controleurListe.jumpTo(0);
    });
  }

  Future<void> _supprimer(Utilisateur u) async {
    final loc = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        icon: const Icon(Icons.delete_outline_rounded, color: _rouge, size: 30),
        title: Text(
          loc.usersDeleteTitle,
          style: const TextStyle(
            color: _encre,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        content: Text(
          loc.usersDeleteMessage(u.nomComplet),
          textAlign: TextAlign.center,
          style: const TextStyle(color: _secondaire, height: 1.4),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(loc.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _rouge),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(loc.usersDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await AuthService.instance.supprimerUtilisateur(u.id);
      final actuelle = await _listeActuelle();
      if (!mounted) return;
      final maj = actuelle.where((x) => x.id != u.id).toList();
      await _utilisateurs.enregistrerCache(maj);
      setState(() {
        _futur = Future.value(maj);
      });
    } on ErreurApi catch (e) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_traduireErreurApi(e.message, loc))),
      );
    }
  }

  Future<void> _modifierPermissions(Utilisateur utilisateur) async {
    final loc = AppLocalizations.of(context)!;
    final selection = utilisateur.pagesAutorisees.toSet();
    var envoi = false;
    String? erreur;
    final modifie = await showDialog<Utilisateur>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, actualiser) => AlertDialog(
          title: Text(loc.usersAccessiblePages),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final page in pagesApplication)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_libellePage(page, loc)),
                    value: selection.contains(page),
                    onChanged: envoi
                        ? null
                        : (value) => actualiser(
                            () => value == true
                                ? selection.add(page)
                                : selection.remove(page),
                          ),
                  ),
                if (erreur != null)
                  Text(
                    erreur!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: envoi ? null : () => Navigator.pop(dialogContext),
              child: Text(loc.cancel),
            ),
            FilledButton(
              onPressed: envoi || selection.isEmpty
                  ? null
                  : () async {
                      actualiser(() {
                        envoi = true;
                        erreur = null;
                      });
                      try {
                        final resultat = await AuthService.instance
                            .modifierPermissionsUtilisateur(
                              utilisateur.id,
                              selection.toList(),
                            );
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, resultat);
                        }
                      } on ErreurApi catch (e) {
                        actualiser(() {
                          erreur = _traduireErreurApi(e.message, loc);
                          envoi = false;
                        });
                      }
                    },
              child: Text(loc.save),
            ),
          ],
        ),
      ),
    );
    if (modifie == null || !mounted) return;
    final actuelle = await _listeActuelle();
    if (!mounted) return;
    final maj = [
      for (final utilisateur in actuelle)
        if (utilisateur.id == modifie.id) modifie else utilisateur,
    ];
    await _utilisateurs.enregistrerCache(maj);
    setState(() {
      _futur = Future.value(maj);
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ajouter,
        backgroundColor: _gestionVert,
        foregroundColor: Colors.white,
        elevation: 2,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(loc.usersAdd),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _largeurMax),
            child: Column(
              children: [
                _entete(loc),
                Expanded(
                  child: RefreshIndicator(
                    color: _gestionVert,
                    backgroundColor: Colors.white,
                    onRefresh: () async {
                      _recharger();
                      try {
                        await _futur;
                      } catch (_) {}
                    },
                    child: FutureBuilder<List<Utilisateur>>(
                      future: _futur,
                      builder: (context, snap) {
                        if (snap.connectionState != ConnectionState.done) {
                          return ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(
                                height: 220,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: _gestionVert,
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                        if (snap.hasError) {
                          return _etat(
                            icone: Icons.cloud_off_outlined,
                            couleur: _gestionErreur,
                            message: _traduireErreurApi('${snap.error}', loc),
                            action: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: _gestionVert,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: _recharger,
                              icon: const Icon(Icons.refresh_rounded),
                              label: Text(loc.retry),
                            ),
                          );
                        }

                        final tous = snap.data ?? [];
                        if (tous.isEmpty) {
                          return _etat(
                            icone: Icons.group_add_outlined,
                            couleur: _gestionVert,
                            message: loc.usersEmpty,
                          );
                        }

                        final recherche = _recherche.trim().toLowerCase();
                        final visibles = tous.where((utilisateur) {
                          return [
                            utilisateur.nomComplet,
                            utilisateur.nom,
                            utilisateur.prenom,
                            utilisateur.residence,
                            utilisateur.telephone,
                          ].any(
                            (valeur) =>
                                valeur.toLowerCase().contains(recherche),
                          );
                        }).toList();

                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                              child: _resume(tous.length),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                              child: TextField(
                                controller: _rechercheController,
                                onChanged: (value) =>
                                    setState(() => _recherche = value),
                                textInputAction: TextInputAction.search,
                                decoration: InputDecoration(
                                  hintText: loc.usersSearch,
                                  hintStyle: const TextStyle(
                                    color: _gestionTexteSecondaire,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.search_rounded,
                                    color: _gestionVert,
                                  ),
                                  suffixIcon: _recherche.trim().isEmpty
                                      ? null
                                      : IconButton(
                                          tooltip: MaterialLocalizations.of(
                                            context,
                                          ).closeButtonTooltip,
                                          onPressed: () {
                                            _rechercheController.clear();
                                            setState(() => _recherche = '');
                                          },
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            color: _gestionTexteSecondaire,
                                          ),
                                        ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(15),
                                    borderSide: const BorderSide(
                                      color: _gestionBordure,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(15),
                                    borderSide: const BorderSide(
                                      color: _gestionVert,
                                      width: 1.4,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: visibles.isEmpty
                                  ? _etat(
                                      icone: Icons.search_off_rounded,
                                      couleur: _gestionTexteSecondaire,
                                      message: loc.noSearchResults,
                                    )
                                  : ListView.builder(
                                      controller: _controleurListe,
                                      keyboardDismissBehavior:
                                          ScrollViewKeyboardDismissBehavior
                                              .onDrag,
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        4,
                                        16,
                                        96,
                                      ),
                                      itemCount: visibles.length,
                                      itemBuilder: (context, index) =>
                                          _carte(visibles[index]),
                                    ),
                            ),
                          ],
                        );
                      },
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

  Widget _entete(AppLocalizations loc) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: _gestionVert,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.groups_rounded,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                loc.manageUsers,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _gestionVertForet,
                  fontSize: 20,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                loc.usersSubtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _gestionTexteSecondaire,
                  fontSize: 12,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  // ---- États (erreur / vide) -----------------------------------------------
  Widget _etat({
    required IconData icone,
    required Color couleur,
    required String message,
    Widget? action,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 40),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _gestionBordure),
                boxShadow: _ombreLegere,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: couleur == _gestionTexteSecondaire
                          ? const Color(0xFFF4F8F5)
                          : couleur.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(icone, color: couleur, size: 27),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _gestionTexte,
                      fontSize: 14,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (action != null) ...[const SizedBox(height: 18), action],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---- Bandeau de résumé ---------------------------------------------------
  Widget _resume(int nbUtilisateurs) {
    final loc = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _gestionBordure),
        boxShadow: _ombreLegere,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: _gestionMenthe,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.groups_rounded,
              color: _gestionVert,
              size: 22,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              loc.usersTitle,
              style: const TextStyle(
                color: _gestionTexte,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: _gestionVertForet,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$nbUtilisateurs',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right_rounded,
            color: _gestionVertForet,
            size: 24,
          ),
        ],
      ),
    );
  }

  // ---- Carte d'un utilisateur ----------------------------------------------
  String _initiales(Utilisateur u) {
    String premiere(String s) =>
        s.trim().isEmpty ? '' : s.trim().characters.first.toUpperCase();
    final i = premiere(u.prenom) + premiere(u.nom);
    return i.isEmpty ? '?' : i;
  }

  Widget _carte(Utilisateur u) {
    final loc = AppLocalizations.of(context)!;
    final peutSupprimer = u.role != 'superadmin';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsetsDirectional.fromSTEB(11, 10, 7, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _gestionBordure),
        boxShadow: _ombreLegere,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              color: _gestionMenthe,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              _initiales(u),
              style: const TextStyle(
                color: _gestionVertForet,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  u.nomComplet,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _gestionTexte,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                _ligne(
                  Icons.location_on_outlined,
                  u.residence.isEmpty ? '—' : u.residence,
                ),
                _ligne(
                  Icons.phone_outlined,
                  u.telephone.isEmpty ? '—' : u.telephone,
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (peutSupprimer)
                PopupMenuButton<String>(
                  tooltip: loc.usersActions,
                  padding: EdgeInsets.zero,
                  icon: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: _gestionMenthe,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.more_horiz_rounded,
                      color: _gestionVertForet,
                      size: 21,
                    ),
                  ),
                  color: Colors.white,
                  surfaceTintColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onSelected: (v) {
                    if (v == 'permissions') _modifierPermissions(u);
                    if (v == 'supprimer') _supprimer(u);
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'permissions',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.tune_rounded,
                            color: _gestionVert,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(loc.usersAccessiblePages),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'supprimer',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.delete_outline_rounded,
                            color: _gestionErreur,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(loc.usersDelete),
                        ],
                      ),
                    ),
                  ],
                )
              else
                const SizedBox(width: 36, height: 36),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ligne(IconData icone, String texte) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Row(
      children: [
        Icon(icone, size: 14, color: _gestionVert),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            texte,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _gestionTexteSecondaire,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Formulaire d'ajout (le CIN sert de mot de passe)
// ---------------------------------------------------------------------------
class FormulaireUtilisateurPage extends StatefulWidget {
  const FormulaireUtilisateurPage({super.key});

  @override
  State<FormulaireUtilisateurPage> createState() =>
      _FormulaireUtilisateurPageState();
}

class _FormulaireUtilisateurPageState extends State<FormulaireUtilisateurPage> {
  final _cle = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _prenom = TextEditingController();
  final _residence = TextEditingController();
  final _telephone = TextEditingController();
  final _cin = TextEditingController();
  final Set<String> _pagesAutorisees = pagesApplication
      // Les serveurs en production peuvent ne pas encore accepter cet identifiant.
      .where((page) => page != 'notifications' && page != 'assistant')
      .toSet();
  bool _envoi = false;
  bool _cinVisible = false;
  String? _erreur;

  @override
  void dispose() {
    for (final c in [_nom, _prenom, _residence, _telephone, _cin]) {
      c.dispose();
    }
    super.dispose();
  }

  InputDecoration _deco(
    String label,
    IconData icone, {
    String? aide,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder bord(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(15),
      borderSide: BorderSide(color: c, width: w),
    );
    return InputDecoration(
      labelText: label,
      helperText: aide,
      helperMaxLines: 2,
      helperStyle: const TextStyle(
        color: _gestionTexteSecondaire,
        fontSize: 11,
      ),
      prefixIcon: Icon(icone, color: _gestionVert, size: 21),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _gestionFondChamp,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      counterStyle: const TextStyle(
        color: _gestionTexteSecondaire,
        fontSize: 10,
      ),
      border: bord(_gestionBordure),
      enabledBorder: bord(_gestionBordure),
      focusedBorder: bord(_gestionVert, 1.5),
      errorBorder: bord(_gestionErreur),
      focusedErrorBorder: bord(_gestionErreur, 1.5),
      errorStyle: const TextStyle(color: _gestionErreur, fontSize: 12),
    );
  }

  Widget _section({
    required IconData icone,
    required String titre,
    String? description,
    required Widget child,
  }) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _gestionBordure),
      boxShadow: _ombreLegere,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: _gestionMenthe,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(icone, color: _gestionVertForet, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                titre,
                style: const TextStyle(
                  color: _gestionTexte,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        if (description != null) ...[
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              color: _gestionTexteSecondaire,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
        const SizedBox(height: 16),
        child,
      ],
    ),
  );

  String _libelleGroupe(String groupe, AppLocalizations loc) =>
      switch (groupe) {
        'tracking' => loc.usersPermissionGroupTracking,
        'herd' => loc.usersPermissionGroupHerd,
        'communication' => loc.usersPermissionGroupCommunication,
        'assistant' => loc.usersPermissionGroupAssistant,
        'other' => loc.usersPermissionGroupOther,
        _ => throw StateError('Groupe de permissions inconnu : $groupe'),
      };

  IconData _iconePage(String page) => switch (page) {
    'map' => Icons.map_outlined,
    'herds' => Icons.groups_2_outlined,
    'alerts' => Icons.warning_amber_rounded,
    'notifications' => Icons.notifications_none_rounded,
    'animals' => Icons.pets_outlined,
    'health' => Icons.favorite_border_rounded,
    'history' => Icons.history_rounded,
    'worktime' => Icons.schedule_rounded,
    'messages' => Icons.chat_bubble_outline_rounded,
    'assistant' => Icons.auto_awesome_rounded,
    'settings' => Icons.settings_outlined,
    'animal_sales' => Icons.sell_outlined,
    _ => throw StateError('Page inconnue : $page'),
  };

  void _basculerPage(String page, bool? value) {
    setState(() {
      if (value == true) {
        _pagesAutorisees.add(page);
      } else {
        _pagesAutorisees.remove(page);
      }
    });
  }

  Widget _lignePermission(String page, AppLocalizations loc) {
    final selectionnee = _pagesAutorisees.contains(page);
    final bordure = selectionnee
        ? _gestionVert.withValues(alpha: 0.3)
        : _gestionBordure;

    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () => _basculerPage(page, !selectionnee),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 170),
            curve: Curves.easeOut,
            padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 5, 4),
            decoration: BoxDecoration(
              color: selectionnee
                  ? _gestionMenthe.withValues(alpha: 0.55)
                  : Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: bordure),
            ),
            child: Row(
              children: [
                Icon(
                  _iconePage(page),
                  color: selectionnee
                      ? _gestionVertForet
                      : _gestionTexteSecondaire,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _libellePage(page, loc),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _gestionTexte,
                      fontSize: 13,
                      fontWeight: selectionnee
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
                Checkbox(
                  key: ValueKey('permission-$page'),
                  value: selectionnee,
                  onChanged: (value) => _basculerPage(page, value),
                  activeColor: _gestionVert,
                  side: BorderSide(
                    color: selectionnee
                        ? _gestionVert
                        : _gestionTexteSecondaire.withValues(alpha: 0.55),
                    width: 1.4,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _obligatoire(String? v, AppLocalizations loc) =>
      (v == null || v.trim().isEmpty) ? loc.usersRequiredField : null;

  Future<void> _enregistrer() async {
    if (!_cle.currentState!.validate()) return;
    if (_pagesAutorisees.isEmpty) {
      setState(() => _erreur = AppLocalizations.of(context)!.usersSelectPage);
      return;
    }
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      final cree = await AuthService.instance.ajouterUtilisateur(
        nom: _nom.text.trim(),
        prenom: _prenom.text.trim(),
        residence: _residence.text.trim(),
        telephone: _telephone.text.trim(),
        cin: _cin.text.trim(),
        pagesAutorisees: _pagesAutorisees.toList(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(cree);
    } on ErreurApi catch (e) {
      if (!mounted) return;
      setState(() {
        _erreur = _traduireErreurApi(e.message, AppLocalizations.of(context)!);
        _envoi = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: _gestionVertForet,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 72,
        leadingWidth: 62,
        leading: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 4, 12),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: _gestionMenthe,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_rounded, size: 20),
            ),
          ),
        ),
        titleSpacing: 4,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              loc.usersNewUser,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _gestionVertForet,
                fontSize: 19,
                height: 1.15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              loc.usersNewUserSubtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _gestionTexteSecondaire,
                fontSize: 11,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: _cle,
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _section(
                        icone: Icons.person_outline_rounded,
                        titre: loc.profilePersonalDetails,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              key: const ValueKey('user-name'),
                              controller: _nom,
                              maxLength: 60,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              decoration: _deco(
                                loc.authName,
                                Icons.badge_outlined,
                                aide: loc.usersLoginNameHint,
                              ),
                              validator: (v) => _obligatoire(v, loc),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              key: const ValueKey('user-first-name'),
                              controller: _prenom,
                              maxLength: 60,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              decoration: _deco(
                                loc.usersFirstName,
                                Icons.person_outline_rounded,
                              ),
                              validator: (v) => _obligatoire(v, loc),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              key: const ValueKey('user-residence'),
                              controller: _residence,
                              maxLength: 120,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              decoration: _deco(
                                loc.usersResidence,
                                Icons.location_on_outlined,
                              ),
                              validator: (v) => _obligatoire(v, loc),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              key: const ValueKey('user-phone'),
                              controller: _telephone,
                              maxLength: 20,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9+ ]'),
                                ),
                              ],
                              decoration: _deco(
                                loc.usersPhone,
                                Icons.phone_outlined,
                              ),
                              validator: (v) {
                                final t = (v ?? '').replaceAll(' ', '');
                                if (t.length < 6) return loc.usersPhoneInvalid;
                                return null;
                              },
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              key: const ValueKey('user-cin'),
                              controller: _cin,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.done,
                              maxLength: 8,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              obscureText: !_cinVisible,
                              decoration: _deco(
                                loc.usersCinPassword,
                                Icons.key_outlined,
                                aide: loc.usersCinHint,
                                suffixIcon: IconButton(
                                  tooltip: _cinVisible
                                      ? loc.authHidePassword
                                      : loc.authShowPassword,
                                  onPressed: () => setState(
                                    () => _cinVisible = !_cinVisible,
                                  ),
                                  icon: Icon(
                                    _cinVisible
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: _gestionTexteSecondaire,
                                  ),
                                ),
                              ),
                              validator: (v) => (v ?? '').trim().length == 8
                                  ? null
                                  : loc.usersCinInvalid,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _section(
                        icone: Icons.key_rounded,
                        titre: loc.usersAccessiblePages,
                        description: loc.usersPagesDescription,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final groupe
                                in _groupesPagesAutorisees.entries) ...[
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 8,
                                  top: 2,
                                ),
                                child: Text(
                                  _libelleGroupe(groupe.key, loc),
                                  style: const TextStyle(
                                    color: _gestionVertForet,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              for (final page in groupe.value)
                                _lignePermission(page, loc),
                              if (groupe.key != 'other')
                                const SizedBox(height: 8),
                            ],
                          ],
                        ),
                      ),
                      if (_erreur != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _gestionErreur.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _gestionErreur.withValues(alpha: 0.24),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: _gestionErreur,
                                size: 19,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _erreur!,
                                  style: const TextStyle(
                                    color: _gestionErreur,
                                    fontSize: 13,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 54,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _gestionVert,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: _gestionVert.withValues(
                              alpha: 0.55,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 1,
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: _envoi ? null : _enregistrer,
                          icon: _envoi
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.person_add_alt_1_rounded),
                          label: Text(
                            _envoi ? loc.usersSaving : loc.usersCreateUser,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
