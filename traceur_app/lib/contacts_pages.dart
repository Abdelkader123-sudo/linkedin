import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:traceur_app/l10n/app_localizations.dart';

import 'auth_service.dart';
import 'contacts_service.dart';
import 'fond_page.dart';
import 'locale_controller.dart';
import 'native/canaux.dart';
import 'user_avatar.dart';

const _vertContact = Color(0xFF23845B);
const _encreContact = Color(0xFF18352C);
const _texteContact = Color(0xFF56665D);
const _annuaireVertForet = Color(0xFF145A3A);
const _annuaireVert = Color(0xFF16845A);
const _annuaireMenthe = Color(0xFFE0F2E8);
const _annuaireTexte = Color(0xFF244536);
const _annuaireTexteSecondaire = Color(0xFF718096);
const _annuaireBordure = Color(0xFFE2EBE5);

class AnnuaireTelephoniquePage extends StatefulWidget {
  const AnnuaireTelephoniquePage({super.key});

  @override
  State<AnnuaireTelephoniquePage> createState() =>
      _AnnuaireTelephoniquePageState();
}

class _AnnuaireTelephoniquePageState extends State<AnnuaireTelephoniquePage> {
  final _service = ContactsService();
  final _rechercheController = TextEditingController();
  EtatAnnuaire? _annuaire;
  String? _erreur;
  String _recherche = '';
  bool _chargement = true;
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _rechercheController.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final annuaire = await _service.chargerAnnuaire();
      if (!mounted) return;
      setState(() => _annuaire = annuaire);
    } on ErreurApi catch (erreur) {
      if (mounted) setState(() => _erreur = erreur.message);
    } on FormatException catch (erreur) {
      if (mounted) setState(() => _erreur = erreur.message);
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  String? _validerTelephone(String? texte, AppLocalizations loc) {
    final chiffres = (texte ?? '').replaceAll(RegExp(r'\s'), '');
    return chiffres.length < 6 ? loc.usersPhoneInvalid : null;
  }

  Future<void> _modifierTelephone() async {
    final loc = AppLocalizations.of(context)!;
    final utilisateur = AuthService.instance.utilisateur;
    if (utilisateur == null || _enregistrement) return;

    final telephone = await showDialog<String>(
      context: context,
      builder: (_) => _DialogueModificationTelephone(
        telephoneInitial: utilisateur.telephone,
        loc: loc,
        validerTelephone: (texte) => _validerTelephone(texte, loc),
      ),
    );
    if (telephone == null || !mounted) return;
    await _enregistrerTelephone(telephone);
  }

  Future<void> _supprimerTelephone() async {
    final loc = AppLocalizations.of(context)!;
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(loc.phoneDirectoryNumberDelete),
        content: Text(loc.phoneDirectoryDeleteConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(loc.usersDelete),
          ),
        ],
      ),
    );
    if (confirme == true && mounted) await _enregistrerTelephone('');
  }

  Future<void> _enregistrerTelephone(String telephone) async {
    final loc = AppLocalizations.of(context)!;
    setState(() => _enregistrement = true);
    try {
      await _service.modifierMonTelephone(telephone);
      if (mounted) {
        _afficher(
          telephone.isEmpty
              ? loc.phoneDirectoryNumberRemoved
              : loc.phoneDirectoryNumberSaved,
        );
      }
    } on ErreurApi catch (erreur) {
      if (mounted) {
        _afficher('${loc.phoneDirectoryUpdateError} ${erreur.message}');
      }
    } on FormatException catch (erreur) {
      if (mounted) {
        _afficher('${loc.phoneDirectoryUpdateError} ${erreur.message}');
      }
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  void _afficher(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _copier(String telephone) async {
    await Clipboard.setData(ClipboardData(text: telephone));
    if (mounted) _afficher(AppLocalizations.of(context)!.phoneDirectoryCopied);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final annuaire = _annuaire;
    final utilisateur = AuthService.instance.utilisateur;
    final telephone = utilisateur?.telephone.trim() ?? '';
    final nomUtilisateur = utilisateur?.nomComplet ?? '';
    final requete = _recherche.trim().toLowerCase();
    final tousContacts = annuaire?.contacts ?? const <ContactAnnuaire>[];
    final contacts = tousContacts.where((contact) {
      return contact.nomComplet.toLowerCase().contains(requete) ||
          contact.telephone.toLowerCase().contains(requete);
    }).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: _annuaireVertForet,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 68,
        leadingWidth: 56,
        titleSpacing: 8,
        leading: Center(
          child: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).maybePop(),
            style: IconButton.styleFrom(
              backgroundColor: _annuaireMenthe,
              foregroundColor: _annuaireVertForet,
              shape: const CircleBorder(),
              fixedSize: const Size(42, 42),
            ),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            loc.phoneDirectoryTitle,
            style: const TextStyle(
              color: _annuaireVertForet,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: _boutonLangue(loc),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: _annuaireMenthe,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.phone_outlined,
                color: _annuaireVert,
                size: 21,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: _annuaireVert,
          backgroundColor: Colors.white,
          onRefresh: _charger,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: _decorationContact(),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: const BoxDecoration(
                            color: _annuaireMenthe,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.phone_rounded,
                            color: _annuaireVert,
                            size: 25,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                loc.phoneDirectoryMyNumber,
                                style: const TextStyle(
                                  color: _annuaireVertForet,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (nomUtilisateur.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  nomUtilisateur,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _annuaireTexte,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 3),
                              Text(
                                telephone.isEmpty
                                    ? loc.phoneDirectoryNoPhone
                                    : telephone,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: telephone.isEmpty
                                      ? _annuaireTexteSecondaire
                                      : _annuaireVertForet,
                                  fontSize: 13,
                                  height: 1.25,
                                  fontWeight: telephone.isEmpty
                                      ? FontWeight.normal
                                      : FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          children: [
                            _boutonRond(
                              Icons.edit_outlined,
                              loc.phoneDirectoryNumberEdit,
                              _enregistrement ? null : _modifierTelephone,
                            ),
                            if (telephone.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              _boutonRond(
                                Icons.delete_outline_rounded,
                                loc.phoneDirectoryNumberDelete,
                                _enregistrement ? null : _supprimerTelephone,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: _annuaireMenthe,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: _annuaireVert,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              loc.phoneDirectoryPrivacyHint,
                              style: const TextStyle(
                                color: _annuaireTexte,
                                fontSize: 12,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_enregistrement) ...[
                      const SizedBox(height: 10),
                      const LinearProgressIndicator(
                        minHeight: 2,
                        color: _annuaireVert,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: _annuaireMenthe,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.groups_rounded,
                      color: _annuaireVert,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      loc.phoneDirectoryContacts,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _annuaireVertForet,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (annuaire != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _annuaireBordure),
                      ),
                      child: Text(
                        '${annuaire.contacts.length}',
                        style: const TextStyle(
                          color: _annuaireVert,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _rechercheController,
                onChanged: (value) => setState(() => _recherche = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: loc.phoneDirectorySearch,
                  hintStyle: const TextStyle(
                    color: _annuaireTexteSecondaire,
                    fontSize: 14,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: _annuaireVert,
                  ),
                  suffixIcon: _recherche.isEmpty
                      ? null
                      : IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .closeButtonTooltip,
                          onPressed: () {
                            _rechercheController.clear();
                            setState(() => _recherche = '');
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            color: _annuaireTexteSecondaire,
                          ),
                        ),
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 13),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(color: _annuaireBordure),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: const BorderSide(
                      color: _annuaireVert,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (_chargement)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(
                    child: CircularProgressIndicator(color: _annuaireVert),
                  ),
                )
              else if (_erreur != null)
                _EtatContact(
                  texte: '${loc.phoneDirectoryLoadError} $_erreur',
                  icone: Icons.cloud_off_outlined,
                  action: _charger,
                  libelleAction: loc.retry,
                )
              else if (annuaire == null || annuaire.contacts.isEmpty)
                _EtatContact(
                  texte: loc.phoneDirectoryEmpty,
                  icone: Icons.contacts_outlined,
                )
              else if (contacts.isEmpty)
                _EtatContact(
                  texte: loc.noSearchResults,
                  icone: Icons.search_off_rounded,
                )
              else
                for (final contact in contacts)
                  _CarteContact(
                    contact: contact,
                    onCopier: () => _copier(contact.telephone),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _boutonLangue(AppLocalizations loc) {
    final estArabe = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: _annuaireMenthe,
        borderRadius: BorderRadius.circular(14),
      ),
      child: IconButton(
        tooltip: loc.languageSelection,
        onPressed: () => appLocaleController.changer(estArabe ? 'fr' : 'ar'),
        color: _annuaireVert,
        iconSize: 21,
        icon: const Icon(Icons.language_rounded),
      ),
    );
  }

  Widget _boutonRond(IconData icone, String info, VoidCallback? onPressed) {
    return Tooltip(
      message: info,
      child: IconButton(
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: _annuaireMenthe,
          foregroundColor: _annuaireVert,
          shape: const CircleBorder(),
          fixedSize: const Size(42, 42),
        ),
        icon: Icon(icone, size: 20),
      ),
    );
  }
}

class _DialogueModificationTelephone extends StatefulWidget {
  const _DialogueModificationTelephone({
    required this.telephoneInitial,
    required this.loc,
    required this.validerTelephone,
  });

  final String telephoneInitial;
  final AppLocalizations loc;
  final String? Function(String?) validerTelephone;

  @override
  State<_DialogueModificationTelephone> createState() =>
      _DialogueModificationTelephoneState();
}

class _DialogueModificationTelephoneState
    extends State<_DialogueModificationTelephone> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.telephoneInitial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.loc.phoneDirectoryMyNumber),
    content: Form(
      key: _formKey,
      child: TextFormField(
        controller: _controller,
        autofocus: true,
        maxLength: 20,
        keyboardType: TextInputType.phone,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
        ],
        decoration: InputDecoration(
          labelText: widget.loc.usersPhone,
          prefixIcon: const Icon(Icons.phone_outlined),
        ),
        validator: widget.validerTelephone,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(widget.loc.cancel),
      ),
      FilledButton(
        onPressed: () {
          if (_formKey.currentState!.validate()) {
            Navigator.pop(context, _controller.text.trim());
          }
        },
        child: Text(widget.loc.save),
      ),
    ],
  );
}

class _CarteContact extends StatelessWidget {
  const _CarteContact({required this.contact, required this.onCopier});

  final ContactAnnuaire contact;
  final VoidCallback onCopier;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: _decorationContact(),
      child: Row(
        children: [
          UserAvatar(name: contact.nomComplet, radius: 23),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contact.nomComplet,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _annuaireTexte,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                SelectableText(
                  contact.telephone,
                  maxLines: 1,
                  style: const TextStyle(
                    color: _annuaireTexteSecondaire,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: AppLocalizations.of(context)!.phoneDirectoryCopy,
            child: IconButton(
              onPressed: onCopier,
              style: IconButton.styleFrom(
                backgroundColor: _annuaireMenthe,
                foregroundColor: _annuaireVert,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
                fixedSize: const Size(42, 42),
              ),
              icon: const Icon(Icons.copy_rounded, size: 19),
            ),
          ),
        ],
      ),
    );
  }
}

class FichesVentePage extends StatefulWidget {
  const FichesVentePage({super.key});

  @override
  State<FichesVentePage> createState() => _FichesVentePageState();
}

class _FichesVentePageState extends State<FichesVentePage> {
  Future<void> _creerContratVente(_SaisieContratVente saisie) async {
    final loc = AppLocalizations.of(context)!;
    try {
      await CanauxNatifs.imprimerContratVente(
        saisie.donneesPdf(
          loc,
          MaterialLocalizations.of(context),
          Localizations.localeOf(context).languageCode == 'ar',
        ),
      );
      if (mounted) _afficher(loc.animalContractPrintDialogOpened);
    } on PlatformException catch (erreur) {
      if (mounted) {
        final detail = erreur.message;
        _afficher(
          detail == null || detail.isEmpty
              ? loc.animalContractPdfError
              : '${loc.animalContractPdfError} $detail',
        );
      }
    }
  }

  void _afficher(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return FondPage(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: _encreContact,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(
            loc.animalContractTitle,
            style: const TextStyle(
              color: _encreContact,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: SafeArea(
          child: _FormulaireContratVente(onGenerer: _creerContratVente),
        ),
      ),
    );
  }
}

class _SaisieContratVente {
  const _SaisieContratVente({
    required this.vendeur,
    required this.acheteur,
    required this.animaux,
    required this.prix,
    required this.date,
    required this.heure,
    required this.lieu,
  });

  final String vendeur;
  final String acheteur;
  final List<String> animaux;
  final String prix;
  final DateTime date;
  final TimeOfDay heure;
  final String lieu;

  Map<String, Object?> donneesPdf(
    AppLocalizations loc,
    MaterialLocalizations formats,
    bool rightToLeft,
  ) => {
    'title': loc.animalContractTitle,
    'subtitle': loc.animalContractPdfSubtitle,
    'sellerHeading': loc.animalContractSellerData,
    'sellerLabel': loc.animalContractSeller,
    'seller': vendeur,
    'buyerHeading': loc.animalContractBuyerData,
    'buyerLabel': loc.animalContractBuyer,
    'buyer': acheteur,
    'animalsHeading': loc.animalContractAnimalsSection,
    'animals': animaux,
    'saleDetailsHeading': loc.animalContractSaleDetails,
    'priceLabel': loc.animalContractPrice,
    'price': prix,
    'dateLabel': loc.animalContractDate,
    'date': formats.formatMediumDate(date),
    'timeLabel': loc.animalContractTime,
    'time': formats.formatTimeOfDay(heure),
    'placeLabel': loc.animalContractPlace,
    'place': lieu,
    'statement': loc.animalContractStatement,
    'sellerSignature': loc.animalContractSellerSignature,
    'buyerSignature': loc.animalContractBuyerSignature,
    'rightToLeft': rightToLeft,
  };
}

class _FormulaireContratVente extends StatefulWidget {
  const _FormulaireContratVente({required this.onGenerer});

  final Future<void> Function(_SaisieContratVente) onGenerer;

  @override
  State<_FormulaireContratVente> createState() =>
      _FormulaireContratVenteState();
}

class _FormulaireContratVenteState extends State<_FormulaireContratVente> {
  final _formKey = GlobalKey<FormState>();
  final _vendeur = TextEditingController();
  final _acheteur = TextEditingController();
  final _animaux = TextEditingController();
  final _prix = TextEditingController();
  final _lieu = TextEditingController();
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  TimeOfDay _heure = TimeOfDay.now();
  bool _generationEnCours = false;

  @override
  void dispose() {
    _vendeur.dispose();
    _acheteur.dispose();
    _animaux.dispose();
    _prix.dispose();
    _lieu.dispose();
    super.dispose();
  }

  List<String> get _identifiantsAnimaux => _animaux.text
      .split(RegExp(r'[,;\n]+'))
      .map((identifiant) => identifiant.trim())
      .where((identifiant) => identifiant.isNotEmpty)
      .toSet()
      .toList();

  String? _validerPrix(String? valeur, AppLocalizations loc) {
    final prix = double.tryParse((valeur ?? '').trim().replaceAll(',', '.'));
    return prix == null || !prix.isFinite || prix <= 0
        ? loc.animalContractPriceInvalid
        : null;
  }

  Future<void> _choisirDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _choisirHeure() async {
    final heure = await showTimePicker(context: context, initialTime: _heure);
    if (heure != null && mounted) setState(() => _heure = heure);
  }

  Future<void> _generer() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _generationEnCours = true);
    try {
      await widget.onGenerer(
        _SaisieContratVente(
          vendeur: _vendeur.text.trim(),
          acheteur: _acheteur.text.trim(),
          animaux: _identifiantsAnimaux,
          prix: _prix.text.trim(),
          date: _date,
          heure: _heure,
          lieu: _lieu.text.trim(),
        ),
      );
    } finally {
      if (mounted) setState(() => _generationEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final formats = MaterialLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F3EC),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFD8E9DE)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.description_outlined,
                        color: _vertContact,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loc.animalContractTitle,
                            style: const TextStyle(
                              color: _encreContact,
                              fontSize: 19,
                              height: 1.25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            loc.animalContractFormIntro,
                            style: const TextStyle(
                              color: _texteContact,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _sectionContrat(
                title: loc.animalContractPartiesSection,
                icon: Icons.people_outline_rounded,
                children: [
                  _champContrat(
                    controller: _vendeur,
                    label: loc.animalContractSeller,
                    requiredField: true,
                  ),
                  _champContrat(
                    controller: _acheteur,
                    label: loc.animalContractBuyer,
                    requiredField: true,
                  ),
                ],
              ),
              _sectionContrat(
                title: loc.animalContractAnimalsSection,
                icon: Icons.pets_outlined,
                children: [
                  _champContrat(
                    controller: _animaux,
                    label: loc.animalContractAnimals,
                    hint: loc.animalContractAnimalsHint,
                    maxLines: 3,
                    validator: (value) {
                      final identifiants = (value ?? '')
                          .split(RegExp(r'[,;\n]+'))
                          .where(
                            (identifiant) => identifiant.trim().isNotEmpty,
                          );
                      return identifiants.isEmpty ? loc.requiredField : null;
                    },
                  ),
                ],
              ),
              _sectionContrat(
                title: loc.animalContractSaleDetails,
                icon: Icons.payments_outlined,
                children: [
                  _champContrat(
                    controller: _prix,
                    label: loc.animalContractPrice,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    validator: (value) => _validerPrix(value, loc),
                  ),
                ],
              ),
              _sectionContrat(
                title: loc.animalContractMeetingSection,
                icon: Icons.event_available_outlined,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _champDateContrat(
                          label: loc.animalContractDate,
                          value: formats.formatMediumDate(_date),
                          icon: Icons.calendar_today_outlined,
                          onTap: _choisirDate,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _champDateContrat(
                          label: loc.animalContractTime,
                          value: formats.formatTimeOfDay(_heure),
                          icon: Icons.schedule_outlined,
                          onTap: _choisirHeure,
                        ),
                      ),
                    ],
                  ),
                  _champContrat(
                    controller: _lieu,
                    label: loc.animalContractPlace,
                    requiredField: true,
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: _generationEnCours ? null : _generer,
                style: FilledButton.styleFrom(
                  backgroundColor: _vertContact,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _generationEnCours
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.picture_as_pdf_outlined),
                label: Text(loc.animalContractGeneratePdf),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionContrat({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFDDE7E0)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0B183A2C),
          blurRadius: 12,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: _vertContact),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: _vertContact,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...children,
      ],
    ),
  );

  Widget _champContrat({
    required TextEditingController controller,
    required String label,
    String? hint,
    bool requiredField = false,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      maxLines: maxLines,
      maxLength: maxLines > 1 ? 600 : 150,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      cursorColor: _vertContact,
      style: const TextStyle(
        color: _encreContact,
        fontSize: 16,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: _texteContact),
        floatingLabelStyle: const TextStyle(
          color: _vertContact,
          fontWeight: FontWeight.w700,
        ),
        hintStyle: const TextStyle(color: _texteContact),
        filled: true,
        fillColor: const Color(0xFFFAFCFB),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD6E1D9)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD6E1D9)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _vertContact, width: 1.6),
        ),
      ),
      validator:
          validator ??
          (requiredField
              ? (value) => value == null || value.trim().isEmpty
                    ? AppLocalizations.of(context)!.requiredField
                    : null
              : null),
    ),
  );

  Widget _champDateContrat({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: _texteContact),
          floatingLabelStyle: const TextStyle(
            color: _vertContact,
            fontWeight: FontWeight.w700,
          ),
          prefixIcon: Icon(icon, color: _vertContact),
          filled: true,
          fillColor: const Color(0xFFFAFCFB),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD6E1D9)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFD6E1D9)),
          ),
        ),
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: _encreContact,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

class _EtatContact extends StatelessWidget {
  const _EtatContact({
    required this.texte,
    this.icone = Icons.contacts_outlined,
    this.action,
    this.libelleAction,
  });

  final String texte;
  final IconData icone;
  final VoidCallback? action;
  final String? libelleAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: _annuaireMenthe,
              shape: BoxShape.circle,
            ),
            child: Icon(icone, color: _annuaireVert, size: 30),
          ),
          const SizedBox(height: 12),
          Text(
            texte,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _annuaireTexteSecondaire,
              fontSize: 14,
            ),
          ),
          if (action != null && libelleAction != null) ...[
            const SizedBox(height: 10),
            FilledButton.tonal(
              onPressed: action,
              style: FilledButton.styleFrom(
                foregroundColor: _annuaireVertForet,
                backgroundColor: _annuaireMenthe,
              ),
              child: Text(libelleAction!),
            ),
          ],
        ],
      ),
    ),
  );
}

BoxDecoration _decorationContact() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: _annuaireBordure),
  boxShadow: [
    BoxShadow(
      color: _annuaireVertForet.withValues(alpha: 0.035),
      blurRadius: 10,
      offset: const Offset(0, 3),
    ),
  ],
);
