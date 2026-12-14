import 'package:flutter/material.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'app_theme.dart';
import 'auth_service.dart';

const List<BoxShadow> _ombreProfil = [
  BoxShadow(color: Color(0x0B145A3A), blurRadius: 12, offset: Offset(0, 4)),
];

class ProfilClientPage extends StatefulWidget {
  const ProfilClientPage({super.key});

  @override
  State<ProfilClientPage> createState() => _ProfilClientPageState();
}

class _ProfilClientPageState extends State<ProfilClientPage> {
  FermePalette get _palette => FermePalette.of(context);
  bool get _modeSombre => Theme.of(context).brightness == Brightness.dark;
  Color get _profilVertForet =>
      _modeSombre ? _palette.primaryDark : const Color(0xFF145A3A);
  Color get _profilVert =>
      _modeSombre ? _palette.primary : const Color(0xFF16845A);
  Color get _profilMenthe =>
      _modeSombre ? _palette.surfaceSecondary : const Color(0xFFE0F2E8);
  Color get _profilFondChamp =>
      _modeSombre ? _palette.surfaceSecondary : const Color(0xFFF7FAF8);
  Color get _profilTexte =>
      _modeSombre ? _palette.textPrimary : const Color(0xFF244536);
  Color get _profilTexteSecondaire =>
      _modeSombre ? _palette.textSecondary : const Color(0xFF718096);
  Color get _profilBordure =>
      _modeSombre ? _palette.border : const Color(0xFFE2EBE5);
  Color get _erreurProfil =>
      _modeSombre ? _palette.error : const Color(0xFFD94B50);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nom;
  final _motDePasseActuel = TextEditingController();
  final _nouveauMotDePasse = TextEditingController();
  final _confirmationMotDePasse = TextEditingController();
  String? _nomInitial;
  bool _envoi = false;
  bool _nouveauMotDePasseVisible = false;
  bool _confirmationMotDePasseVisible = false;
  String? _erreur;

  bool get _aModifications =>
      _nom.text.trim() != _nomInitialPourComparaison ||
      _motDePasseActuel.text.isNotEmpty ||
      _nouveauMotDePasse.text.isNotEmpty ||
      _confirmationMotDePasse.text.isNotEmpty;

  String get _nomInitialPourComparaison =>
      (_nomInitial ?? AuthService.instance.utilisateur?.nom ?? '').trim();

  bool get _demandeChangementMotDePasse =>
      _motDePasseActuel.text.isNotEmpty ||
      _nouveauMotDePasse.text.isNotEmpty ||
      _confirmationMotDePasse.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final utilisateur = AuthService.instance.utilisateur;
    _nomInitial = utilisateur?.nom ?? '';
    _nom = TextEditingController(text: _nomInitial);
  }

  void _actualiserEtat() {
    if (!mounted) return;
    setState(() => _erreur = null);
  }

  @override
  void dispose() {
    _nom.dispose();
    _motDePasseActuel.dispose();
    _nouveauMotDePasse.dispose();
    _confirmationMotDePasse.dispose();
    super.dispose();
  }

  String? _validerNom(String? texte, AppLocalizations loc) {
    final nom = texte?.trim() ?? '';
    if (nom.length < 2 || nom.length > 60) return loc.profileNameInvalid;
    return null;
  }

  String? _validerMotDePasseActuel(String? texte, AppLocalizations loc) {
    if (!_demandeChangementMotDePasse) return null;
    if (texte == null || texte.isEmpty) {
      return loc.profileCurrentPasswordRequired;
    }
    return null;
  }

  String? _validerNouveauMotDePasse(String? texte, AppLocalizations loc) {
    if (!_demandeChangementMotDePasse) return null;
    if ((texte?.length ?? 0) < 8) return loc.profileNewPasswordInvalid;
    return null;
  }

  String? _validerConfirmation(String? texte, AppLocalizations loc) {
    if (!_demandeChangementMotDePasse) return null;
    if (texte != _nouveauMotDePasse.text) return loc.profilePasswordMismatch;
    return null;
  }

  String _traduireErreur(String message, AppLocalizations loc) {
    return switch (message) {
      'Le nom doit contenir au moins 2 caractères.' => loc.profileNameInvalid,
      'Le mot de passe actuel est incorrect.' => loc.profilePasswordIncorrect,
      'Saisissez le mot de passe actuel et le nouveau mot de passe.' =>
        loc.profilePasswordFieldsRequired,
      'Un compte avec ce nom existe déjà pour ce client.' =>
        loc.profileDuplicateName,
      _ => message,
    };
  }

  void _afficherMessage(String texte, {bool erreur = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: erreur ? _erreurProfil : _profilVertForet,
          content: Text(texte),
        ),
      );
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = AuthService.instance;
    final utilisateur = auth.utilisateur;
    if (utilisateur == null || !auth.estClient) return;

    final changerMotDePasse = _nouveauMotDePasse.text.isNotEmpty;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _envoi = true;
      _erreur = null;
    });

    try {
      await auth.modifierProfilClient(
        nom: _nom.text.trim(),
        telephone: utilisateur.telephone,
        residence: utilisateur.residence,
        motDePasseActuel: changerMotDePasse ? _motDePasseActuel.text : null,
        nouveauMotDePasse: changerMotDePasse ? _nouveauMotDePasse.text : null,
      );
      if (!mounted) return;
      _nomInitial = _nom.text.trim();
      _motDePasseActuel.clear();
      _nouveauMotDePasse.clear();
      _confirmationMotDePasse.clear();
      setState(() => _envoi = false);
      final loc = AppLocalizations.of(context)!;
      _afficherMessage(
        changerMotDePasse ? loc.profilePasswordSaved : loc.profileSaved,
      );
    } on ErreurApi catch (erreur) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context)!;
      setState(() {
        _erreur = _traduireErreur(erreur.message, loc);
        _envoi = false;
      });
    }
  }

  InputDecoration _decoration({required IconData icone, Widget? suffixIcon}) {
    OutlineInputBorder bord(Color couleur, [double largeur = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: couleur, width: largeur),
        );

    return InputDecoration(
      prefixIcon: Icon(icone, color: _profilVert, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _profilFondChamp,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      counterStyle: TextStyle(color: _profilTexteSecondaire, fontSize: 10),
      errorStyle: TextStyle(color: _erreurProfil, fontSize: 12),
      border: bord(_profilBordure),
      enabledBorder: bord(_profilBordure),
      focusedBorder: bord(_profilVert, 1.5),
      errorBorder: bord(_erreurProfil),
      focusedErrorBorder: bord(_erreurProfil, 1.5),
    );
  }

  Widget _etiquette(String texte) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      texte,
      style: TextStyle(
        color: _profilTexte,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _champSecret({
    required Key key,
    required String label,
    required TextEditingController controller,
    required String? Function(String?) validator,
    required bool visible,
    required AppLocalizations loc,
    VoidCallback? onVisibilityChanged,
    TextInputAction textInputAction = TextInputAction.next,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _etiquette(label),
        TextFormField(
          key: key,
          controller: controller,
          obscureText: !visible,
          maxLength: 72,
          enabled: !_envoi,
          textInputAction: textInputAction,
          onChanged: (_) => _actualiserEtat(),
          decoration: _decoration(
            icone: Icons.lock_outline_rounded,
            suffixIcon: onVisibilityChanged == null
                ? null
                : IconButton(
                    tooltip: visible
                        ? loc.authHidePassword
                        : loc.authShowPassword,
                    onPressed: onVisibilityChanged,
                    icon: Icon(
                      visible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: _profilTexteSecondaire,
                    ),
                  ),
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _carteSection({
    required IconData icone,
    required String titre,
    required Widget contenu,
    bool securite = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _profilBordure),
        boxShadow: _ombreProfil,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: securite
                  ? _profilFondChamp
                  : (_modeSombre ? _palette.surface : Colors.white),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _profilMenthe,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(icone, color: _profilVertForet, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    titre,
                    style: TextStyle(
                      color: _profilTexte,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: _profilBordure),
          Padding(padding: const EdgeInsets.all(16), child: contenu),
        ],
      ),
    );
  }

  Widget _construireFormulaire(AppLocalizations loc) {
    final utilisateur = AuthService.instance.utilisateur;
    if (utilisateur == null || !AuthService.instance.estClient) {
      return Center(child: Text(loc.profileClientUnavailable));
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Form(
          key: _formKey,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _carteSection(
                    icone: Icons.person_outline_rounded,
                    titre: loc.profilePersonalDetails,
                    contenu: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _etiquette(loc.authName),
                        TextFormField(
                          key: const ValueKey('profile-name'),
                          controller: _nom,
                          enabled: !_envoi,
                          maxLength: 60,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => _actualiserEtat(),
                          style: TextStyle(
                            color: _profilTexte,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: _decoration(
                            icone: Icons.person_outline_rounded,
                          ),
                          validator: (texte) => _validerNom(texte, loc),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _carteSection(
                    icone: Icons.shield_outlined,
                    titre: loc.profileSecurity,
                    securite: true,
                    contenu: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          loc.profilePasswordChangeHint,
                          style: TextStyle(
                            color: _profilTexteSecondaire,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _champSecret(
                          key: const ValueKey('profile-current-password'),
                          label: loc.profileCurrentPassword,
                          controller: _motDePasseActuel,
                          validator: (texte) =>
                              _validerMotDePasseActuel(texte, loc),
                          visible: false,
                          loc: loc,
                        ),
                        const SizedBox(height: 10),
                        _champSecret(
                          key: const ValueKey('profile-new-password'),
                          label: loc.profileNewPassword,
                          controller: _nouveauMotDePasse,
                          validator: (texte) =>
                              _validerNouveauMotDePasse(texte, loc),
                          visible: _nouveauMotDePasseVisible,
                          loc: loc,
                          onVisibilityChanged: () => setState(
                            () => _nouveauMotDePasseVisible =
                                !_nouveauMotDePasseVisible,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _champSecret(
                          key: const ValueKey('profile-confirm-password'),
                          label: loc.profileConfirmPassword,
                          controller: _confirmationMotDePasse,
                          validator: (texte) =>
                              _validerConfirmation(texte, loc),
                          visible: _confirmationMotDePasseVisible,
                          loc: loc,
                          textInputAction: TextInputAction.done,
                          onVisibilityChanged: () => setState(
                            () => _confirmationMotDePasseVisible =
                                !_confirmationMotDePasseVisible,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_erreur != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _erreurProfil.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _erreurProfil.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            color: _erreurProfil,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _erreur!,
                              style: TextStyle(
                                color: _erreurProfil,
                                fontSize: 13,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _BoutonEnregistrer(
                    envoi: _envoi,
                    libelle: _envoi ? loc.usersSaving : loc.profileSaveChanges,
                    onPressed: _envoi || !_aModifications ? null : _enregistrer,
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: _profilVertForet,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 78,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              loc.profileTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _profilVertForet,
                fontSize: 18,
                height: 1.15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              loc.profileDescription,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _profilTexteSecondaire,
                fontSize: 10.5,
                height: 1.2,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _profilMenthe,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.person_outline_rounded,
                color: _profilVertForet,
                size: 22,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(child: _construireFormulaire(loc)),
    );
  }
}

class _BoutonEnregistrer extends StatelessWidget {
  const _BoutonEnregistrer({
    required this.envoi,
    required this.libelle,
    required this.onPressed,
  });

  final bool envoi;
  final String libelle;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = FermePalette.of(context);
    final modeSombre = Theme.of(context).brightness == Brightness.dark;
    final vert = modeSombre ? palette.primary : const Color(0xFF16845A);
    return SizedBox(
      height: 56,
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: vert,
          foregroundColor: modeSombre ? palette.background : Colors.white,
          disabledBackgroundColor: vert.withValues(alpha: 0.45),
          disabledForegroundColor: modeSombre
              ? palette.background.withValues(alpha: 0.85)
              : Colors.white.withValues(alpha: 0.85),
          elevation: onPressed == null ? 0 : 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        icon: envoi
            ? const SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.save_outlined),
        label: Text(libelle, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
