import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:traceur_app/l10n/app_localizations.dart';
import 'package:traceur_app/locale_controller.dart';

import 'app_theme.dart';
import 'assistant_page.dart';
import 'accueil_page.dart'; // AJOUT AUTH : première page de l'application
import 'alertes_page.dart';
import 'animaux_api.dart';
import 'animaux_page.dart';
import 'auth_service.dart'; // AJOUT AUTH
import 'carte_page.dart';
import 'contacts_pages.dart';
import 'gestion_utilisateurs_page.dart'; // AJOUT AUTH
import 'lstm_page.dart'; // AJOUT LSTM
import 'messagerie_page.dart';
import 'meteo_page.dart';
import 'native/canaux.dart';
import 'notifications_page.dart';
import 'offline_storage.dart';
import 'offline_sync_service.dart';
import 'parametres_page.dart';
import 'profil_client_page.dart';
import 'sante_page.dart';
import 'services/historique_activite_page_integrated.dart';
import 'services/history_animal_card.dart';
import 'temps_travail_page.dart';
import 'tableau_bord_page.dart';
import 'theme_controller.dart';
import 'theme_toggle_button.dart';
import 'troupeaux_page.dart';
import 'ws_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  unawaited(AuthService.instance.reveillerServeur());
  await appLocaleController.charger();
  await appThemeController.charger();
  await AuthService.instance.restaurerSession();
  if (AuthService.instance.connecte) {
    await OfflineStorage.instance.migrerAnciennesDonnees();
  }
  runApp(TraceurApp(localeController: appLocaleController));
}

class TraceurApp extends StatefulWidget {
  const TraceurApp({super.key, required this.localeController});

  final LocaleController localeController;

  @override
  State<TraceurApp> createState() => _TraceurAppState();
}

class _TraceurAppState extends State<TraceurApp> {
  final service = WsService();
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    AuthService.instance.addListener(_gererFinSession);
  }

  @override
  void dispose() {
    AuthService.instance.removeListener(_gererFinSession);
    service.dispose();
    super.dispose();
  }

  void _gererFinSession() {
    if (AuthService.instance.connecte) return;
    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => _construireAccueil()),
      (_) => false,
    );
  }

  /// AJOUT AUTH : accueil -> connexion / inscription -> application.
  Widget _construireAccueil() {
    return AccueilPage(versApplication: () => EcranPrincipal(service: service));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.localeController,
      builder: (context, _) {
        return ListenableBuilder(
          listenable: appThemeController,
          builder: (context, _) {
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              title: 'Traceur GPS',
              theme: FermeTheme.clair,
              darkTheme: FermeTheme.sombre,
              themeMode: appThemeController.value,
              locale: widget.localeController.locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              builder: (context, child) => Directionality(
                textDirection:
                    widget.localeController.locale.languageCode == 'ar'
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                child: ThemeModeToggleOverlay(
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
              navigatorKey: _navigatorKey,
              home: AuthService.instance.connecte
                  ? EcranPrincipal(service: service)
                  : _construireAccueil(),
            );
          },
        );
      },
    );
  }
}

/// AJOUT AUTH : ancien contenu de `home:` (pages + barre de navigation),
/// affiché uniquement une fois l'utilisateur connecté.
class EcranPrincipal extends StatefulWidget {
  const EcranPrincipal({super.key, required this.service});

  final WsService service;

  @override
  State<EcranPrincipal> createState() => _EcranPrincipalState();
}

class _EcranPrincipalState extends State<EcranPrincipal>
    with WidgetsBindingObserver {
  String _pageSelectionnee = 'map';
  String? _conversationDepuisNotification;
  String? _demandeLocalisationDepuisNotification;
  int _revisionNotificationMessages = 0;
  int _revisionDemandeLocalisation = 0;
  bool _barreNavigationVisible = true;
  bool _connexionEtaitActive = false;
  bool _synchronisationHorsLigneEnCours = false;
  double _deplacementGlissement = 0;
  Timer? _nouvelleTentativeSynchronisation;
  StreamSubscription<Map<String, Object?>>? _abonnementNotifications;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.service.addListener(_gererConnexionRetablie);
    widget.service.demarrer();
    if (AuthService.instance.connecte) {
      unawaited(_synchroniserDonneesHorsLigne());
    }
    unawaited(widget.service.synchroniserWidgetAlertes());
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _abonnementNotifications = CanauxNatifs.ouverturesNotifications.listen(
        _ouvrirDepuisNotification,
        onError: (Object erreur) {
          debugPrint('Ouverture depuis notification impossible : $erreur');
        },
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        widget.service.reprendre();
        if (AuthService.instance.connecte) {
          unawaited(_synchroniserDonneesHorsLigne());
        }
        unawaited(widget.service.synchroniserWidgetAlertes());
        unawaited(AuthService.instance.synchroniserNotificationsMessages());
        break;
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        widget.service.suspendre();
        break;
      case AppLifecycleState.inactive:
        break;
    }
  }

  void _gererConnexionRetablie() {
    if (!widget.service.connecte) {
      _connexionEtaitActive = false;
      _nouvelleTentativeSynchronisation?.cancel();
      _nouvelleTentativeSynchronisation = null;
      return;
    }
    if (_connexionEtaitActive) return;
    _connexionEtaitActive = true;
    unawaited(_synchroniserDonneesHorsLigne());
  }

  Future<void> _synchroniserDonneesHorsLigne() async {
    if (!AuthService.instance.connecte || _synchronisationHorsLigneEnCours) {
      return;
    }
    _synchronisationHorsLigneEnCours = true;
    try {
      await OfflineSyncService.synchroniser();
      _nouvelleTentativeSynchronisation?.cancel();
      _nouvelleTentativeSynchronisation = null;
    } on Exception catch (erreur) {
      debugPrint('Synchronisation hors connexion impossible : $erreur');
      if (widget.service.connecte) {
        _nouvelleTentativeSynchronisation?.cancel();
        _nouvelleTentativeSynchronisation = Timer(
          const Duration(seconds: 30),
          () {
            _nouvelleTentativeSynchronisation = null;
            if (mounted && widget.service.connecte) {
              unawaited(_synchroniserDonneesHorsLigne());
            }
          },
        );
      }
    } finally {
      _synchronisationHorsLigneEnCours = false;
    }
  }

  void _ouvrirDepuisNotification(Map<String, Object?> donnees) {
    if (!mounted) return;
    final type = donnees['notification_type'] ?? donnees['type'];
    final conversationId = donnees['conversation_id'];
    final demandeId = donnees['demande_id'] ?? donnees['request_id'];
    setState(() {
      if (type == 'nouveau_message') {
        _pageSelectionnee = 'messages';
        if (conversationId is String && conversationId.isNotEmpty) {
          _conversationDepuisNotification = conversationId;
          _revisionNotificationMessages++;
        }
      } else if (type == 'demande_localisation' &&
          demandeId is String &&
          demandeId.isNotEmpty) {
        _pageSelectionnee = 'worktime';
        _demandeLocalisationDepuisNotification = demandeId;
        _revisionDemandeLocalisation++;
      } else {
        _pageSelectionnee = 'alerts';
      }
    });
  }

  void _terminerGlissementBarre({
    required bool barreVisible,
    required double vitesse,
  }) {
    final droiteVersGauche = Directionality.of(context) == TextDirection.rtl;
    final glissement = _deplacementGlissement;
    _deplacementGlissement = 0;
    final versInterieur = droiteVersGauche ? glissement < -48 : glissement > 48;
    final versExterieur = droiteVersGauche ? glissement > 48 : glissement < -48;
    final rapideVersInterieur = droiteVersGauche
        ? vitesse < -500
        : vitesse > 500;
    final rapideVersExterieur = droiteVersGauche
        ? vitesse > 500
        : vitesse < -500;
    if ((!barreVisible && (versInterieur || rapideVersInterieur)) ||
        (barreVisible && (versExterieur || rapideVersExterieur))) {
      setState(() => _barreNavigationVisible = !barreVisible);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.service.removeListener(_gererConnexionRetablie);
    _nouvelleTentativeSynchronisation?.cancel();
    _abonnementNotifications?.cancel();
    widget.service.arreter();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final service = widget.service;
    final utilisateur = AuthService.instance.utilisateur;
    final estClient = AuthService.instance.estClient;
    final pagesAutorisees =
        utilisateur?.pagesAutorisees.toSet() ?? pagesApplication.toSet();
    pagesAutorisees
      ..add('home')
      ..add('worktime')
      ..add('weather');
    if (estClient) {
      pagesAutorisees
        ..add('health')
        ..add('assistant');
    }
    final toutesLesPages = <_DestinationApplication>[
      _DestinationApplication(
        id: 'home',
        icone: Icons.home_rounded,
        libelle: loc.homeTab,
        page: TableauDeBordPage(
          service: service,
          pagesDisponibles: pagesAutorisees,
          onNavigate: (id) {
            if (pagesAutorisees.contains(id)) {
              setState(() => _pageSelectionnee = id);
            }
          },
        ),
      ),
      _DestinationApplication(
        id: 'map',
        icone: Icons.map,
        libelle: loc.mapTab,
        page: CartePage(service: service),
      ),
      _DestinationApplication(
        id: 'weather',
        icone: Icons.cloud_outlined,
        libelle: loc.weatherTitle,
        page: const MeteoPage(),
      ),
      _DestinationApplication(
        id: 'assistant',
        icone: Icons.auto_awesome_rounded,
        libelle: loc.assistantTitle,
        page: const AssistantPage(),
      ),
      _DestinationApplication(
        id: 'herds',
        icone: Icons.groups,
        libelle: loc.herdsTab,
        page: TroupeauxPage(
          service: service,
          onNotifications: pagesAutorisees.contains('alerts')
              ? () => setState(() => _pageSelectionnee = 'alerts')
              : null,
          onChangerLangue: () {
            final langueActuelle = appLocaleController.locale.languageCode;
            unawaited(
              appLocaleController.changer(langueActuelle == 'ar' ? 'fr' : 'ar'),
            );
          },
          onVoirDetails: pagesAutorisees.contains('animals')
              ? () => setState(() => _pageSelectionnee = 'animals')
              : null,
        ),
      ),
      _DestinationApplication(
        id: 'alerts',
        icone: Icons.notifications,
        libelle: loc.alertsTab,
        page: AlertesPage(service: service),
      ),
      _DestinationApplication(
        id: 'notifications',
        icone: Icons.notifications_active_outlined,
        libelle: loc.notificationsTitle,
        page: const NotificationsPage(),
      ),
      _DestinationApplication(
        id: 'animals',
        icone: Icons.pets,
        libelle: loc.animalsTab,
        page: AnimauxPage(service: service),
      ),
      _DestinationApplication(
        id: 'health',
        icone: Icons.medical_services_outlined,
        libelle: loc.healthTab,
        page: SantePage(service: service),
      ),
      _DestinationApplication(
        id: 'history',
        icone: Icons.timeline,
        libelle: loc.historyTab,
        page: HistoriqueSelectionPage(
          service: service,
          active: _pageSelectionnee == 'history',
        ),
      ),
      _DestinationApplication(
        id: 'messages',
        icone: Icons.forum_outlined,
        libelle: loc.messengerTab,
        page: MessageriePage(
          key: ValueKey(_revisionNotificationMessages),
          wsService: service,
          conversationIdInitial: _conversationDepuisNotification,
        ),
      ),
      _DestinationApplication(
        id: 'settings',
        icone: Icons.tune,
        libelle: loc.settingsTab,
        page: const ParametresPage(),
      ),
      _DestinationApplication(
        id: 'worktime',
        icone: Icons.timer_outlined,
        libelle: loc.workTimeTab,
        page: TempsTravailPage(
          key: ValueKey(_revisionDemandeLocalisation),
          demandeLocalisationId: _demandeLocalisationDepuisNotification,
        ),
      ),
      _DestinationApplication(
        id: 'animal_sales',
        icone: Icons.sell_outlined,
        libelle: loc.animalSaleTab,
        page: const FichesVentePage(),
      ),
    ];
    final destinations = toutesLesPages
        .where(
          (page) => pagesAutorisees.contains(page.id),
        )
        .toList();
    if (estClient) {
      destinations.add(
        _DestinationApplication(
          id: 'worktime_admin',
          icone: Icons.query_stats_rounded,
          libelle: loc.workAdminTitle,
          page: TempsTravailAdminPage(wsService: service),
        ),
      );
      destinations.add(
        _DestinationApplication(
          id: 'profile',
          icone: Icons.account_circle_outlined,
          libelle: loc.profileTitle,
          page: const ProfilClientPage(),
        ),
      );
      destinations.add(
        _DestinationApplication(
          id: 'users',
          icone: Icons.manage_accounts_rounded,
          libelle: loc.manageUsers,
          page: GestionUtilisateursPage(service: service),
        ),
      );
    }
    final indexSelectionne = destinations.indexWhere(
      (page) => page.id == _pageSelectionnee,
    );
    final index = indexSelectionne < 0 ? 0 : indexSelectionne;
    if (indexSelectionne < 0 && destinations.isNotEmpty) {
      _pageSelectionnee = destinations.first.id;
    }

    if (MediaQuery.sizeOf(context).width < 700) {
      return Scaffold(
        body: IndexedStack(
          index: index,
          children: [for (final destination in destinations) destination.page],
        ),
        bottomNavigationBar: _NavigationMobile(
          destinations: destinations,
          pageSelectionnee: _pageSelectionnee,
          onSelection: (id) => setState(() => _pageSelectionnee = id),
        ),
      );
    }

    const largeurBarre = 72.0;
    const largeurPanneau = largeurBarre + 1;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedPadding(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              padding: EdgeInsetsDirectional.only(
                start: _barreNavigationVisible ? largeurPanneau : 0,
              ),
              child: IndexedStack(
                index: index,
                children: [
                  for (final destination in destinations) destination.page,
                ],
              ),
            ),
          ),
          AnimatedPositionedDirectional(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            start: _barreNavigationVisible ? 0 : -largeurPanneau,
            top: 0,
            bottom: 0,
            width: largeurPanneau,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (_) => _deplacementGlissement = 0,
              onHorizontalDragUpdate: (details) =>
                  _deplacementGlissement += details.delta.dx,
              onHorizontalDragEnd: (details) => _terminerGlissementBarre(
                barreVisible: true,
                vitesse: details.velocity.pixelsPerSecond.dx,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: largeurBarre,
                    child: Material(
                      color: Theme.of(context).colorScheme.surface,
                      child: SafeArea(
                        child: Column(
                          children: [
                            Expanded(
                              child: ListView(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                children: [
                                  _BoutonNavigation(
                                    icone: rtl
                                        ? Icons.chevron_right_rounded
                                        : Icons.chevron_left_rounded,
                                    libelle: loc.navigationHide,
                                    onPressed: () => setState(
                                      () => _barreNavigationVisible = false,
                                    ),
                                  ),
                                  for (final destination in destinations)
                                    _BoutonNavigation(
                                      icone: destination.icone,
                                      libelle: destination.libelle,
                                      selectionne:
                                          destination.id == _pageSelectionnee,
                                      onPressed: () => setState(
                                        () =>
                                            _pageSelectionnee = destination.id,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const _BoutonCompte(),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                ],
              ),
            ),
          ),
          if (!_barreNavigationVisible)
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              width: 32,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (_) => _deplacementGlissement = 0,
                onHorizontalDragUpdate: (details) =>
                    _deplacementGlissement += details.delta.dx,
                onHorizontalDragEnd: (details) => _terminerGlissementBarre(
                  barreVisible: false,
                  vitesse: details.velocity.pixelsPerSecond.dx,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          if (!_barreNavigationVisible)
            PositionedDirectional(
              start: 8,
              top: MediaQuery.paddingOf(context).top + 8,
              child: IconButton.filled(
                tooltip: loc.navigationShow,
                onPressed: () => setState(() => _barreNavigationVisible = true),
                icon: Icon(
                  rtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DestinationApplication {
  const _DestinationApplication({
    required this.id,
    required this.icone,
    required this.libelle,
    required this.page,
  });

  final String id;
  final IconData icone;
  final String libelle;
  final Widget page;
}

class _NavigationMobile extends StatelessWidget {
  const _NavigationMobile({
    required this.destinations,
    required this.pageSelectionnee,
    required this.onSelection,
  });

  static const _idsPrioritaires = ['map', 'herds', 'alerts', 'animals'];

  final List<_DestinationApplication> destinations;
  final String pageSelectionnee;
  final ValueChanged<String> onSelection;

  @override
  Widget build(BuildContext context) {
    final palette = FermePalette.of(context);
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final prioritaires = <_DestinationApplication>[
      for (final id in _idsPrioritaires)
        for (final destination in destinations.where((item) => item.id == id))
          destination,
    ];
    final secondaires = destinations
        .where(
          (destination) =>
              destination.id != 'home' &&
              !prioritaires.any((item) => item.id == destination.id),
        )
        .toList();
    final destinationsMenu = [
      ...secondaires,
      for (final destination in prioritaires)
        if (destination.id == 'animals') destination,
    ];
    final pageDansMenu = secondaires.any(
      (destination) => destination.id == pageSelectionnee,
    );
    final loc = AppLocalizations.of(context)!;

    return CustomPaint(
      painter: _NavigationMobilePainter(
        couleurFond: sombre ? palette.primaryDark : const Color(0xFF145A3A),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: Row(
              children: [
                for (final destination in prioritaires.take(2))
                  Expanded(
                    child: _OngletNavigationMobile(
                      icone: destination.icone,
                      libelle: destination.libelle,
                      selectionne: destination.id == pageSelectionnee,
                      onTap: () => onSelection(destination.id),
                    ),
                  ),
                if (secondaires.isNotEmpty)
                  Expanded(
                    child: _OngletNavigationMobile(
                      icone: Icons.add_rounded,
                      libelle: loc.navigationMore,
                      selectionne: pageDansMenu,
                      surEleve: true,
                      onTap: () => _ouvrirMenu(context, destinationsMenu, loc),
                    ),
                  ),
                for (final destination in prioritaires.skip(2))
                  Expanded(
                    child: _OngletNavigationMobile(
                      icone: destination.icone,
                      libelle: destination.libelle,
                      selectionne: destination.id == pageSelectionnee,
                      onTap: () => onSelection(destination.id),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _ouvrirMenu(
    BuildContext context,
    List<_DestinationApplication> secondaires,
    AppLocalizations loc,
  ) {
    final palette = FermePalette.of(context);
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final sections = <String, List<String>>{
      loc.plusMenuLivestockSection: [
        'notifications',
        'weather',
        'assistant',
        'animals',
        'health',
        'history',
        'messages',
      ],
      loc.plusMenuActivitySection: [
        'settings',
        'worktime',
        'animal_sales',
        'worktime_admin',
      ],
      loc.plusMenuAdministrationSection: ['users'],
      loc.plusMenuAccountSection: ['profile'],
    };
    final descriptions = <String, String>{
      'notifications': loc.plusMenuNotificationsDescription,
      'animals': loc.plusMenuAnimalsDescription,
      'health': loc.plusMenuHealthDescription,
      'history': loc.plusMenuHistoryDescription,
      'messages': loc.plusMenuMessagesDescription,
      'settings': loc.plusMenuSettingsDescription,
      'worktime': loc.plusMenuWorkTimeDescription,
      'animal_sales': loc.plusMenuSalesDescription,
      'worktime_admin': loc.plusMenuWorkAdminDescription,
      'profile': loc.plusMenuProfileDescription,
      'users': loc.plusMenuUsersDescription,
      'weather': loc.weatherMenuDescription,
      'assistant': loc.assistantMenuDescription,
    };
    final destinationParId = {
      for (final destination in secondaires) destination.id: destination,
    };
    final idsCategorises = sections.values.expand((ids) => ids).toSet();
    final enfantsMenu = <Widget>[];

    for (final section in sections.entries) {
      final destinationsSection = section.value
          .map((id) => destinationParId[id])
          .whereType<_DestinationApplication>()
          .toList();
      if (destinationsSection.isEmpty &&
          section.key != loc.plusMenuAccountSection) {
        continue;
      }

      enfantsMenu.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 5),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  section.key,
                  style: TextStyle(
                    color: sombre
                        ? palette.textSecondary
                        : const Color(0xFF718096),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              if (section.key == loc.plusMenuAccountSection)
                const _BoutonCompte(),
            ],
          ),
        ),
      );

      for (final destination in destinationsSection) {
        enfantsMenu.add(
          _LigneMenuPlus(
            destination: destination,
            description:
                descriptions[destination.id] ?? loc.plusMenuFallbackDescription,
            onTap: () {
              Navigator.of(context).pop();
              onSelection(destination.id);
            },
          ),
        );
      }
    }

    final autresDestinations = secondaires
        .where((destination) => !idsCategorises.contains(destination.id))
        .toList();
    if (autresDestinations.isNotEmpty) {
      enfantsMenu.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 5),
          child: Text(
            loc.plusMenuOtherSection,
            style: const TextStyle(
              color: Color(0xFF718096),
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
        ),
      );
      for (final destination in autresDestinations) {
        enfantsMenu.add(
          _LigneMenuPlus(
            destination: destination,
            description:
                descriptions[destination.id] ?? loc.plusMenuFallbackDescription,
            onTap: () {
              Navigator.of(context).pop();
              onSelection(destination.id);
            },
          ),
        );
      }
    }

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6EEE8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        loc.plusMenuSubtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF145A3A),
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: loc.plusMenuClose,
                      onPressed: () => Navigator.of(context).pop(),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFF2F7F4),
                        foregroundColor: const Color(0xFF244536),
                      ),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.only(bottom: 8),
                    children: enfantsMenu,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LigneMenuPlus extends StatelessWidget {
  const _LigneMenuPlus({
    required this.destination,
    required this.description,
    required this.onTap,
  });

  final _DestinationApplication destination;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = FermePalette.of(context);
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: sombre
                      ? palette.surfaceSecondary
                      : const Color(0xFFE0F2E8),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(
                  destination.icone,
                  color: sombre ? palette.primary : const Color(0xFF16845A),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      destination.libelle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: sombre
                            ? palette.textPrimary
                            : const Color(0xFF244536),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF718096),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                color: sombre ? palette.textSecondary : const Color(0xFF718096),
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavigationMobilePainter extends CustomPainter {
  const _NavigationMobilePainter({required this.couleurFond});

  final Color couleurFond;

  @override
  void paint(Canvas canvas, Size size) {
    const hauteurCourbe = 14.0;
    final centre = size.width / 2;
    final debutCourbe = centre - size.width * 0.16;
    final finCourbe = centre + size.width * 0.16;
    final path = Path()
      ..moveTo(0, hauteurCourbe)
      ..lineTo(debutCourbe, hauteurCourbe)
      ..cubicTo(
        centre - size.width * 0.07,
        hauteurCourbe,
        centre - size.width * 0.11,
        0,
        centre,
        0,
      )
      ..cubicTo(
        centre + size.width * 0.11,
        0,
        centre + size.width * 0.07,
        hauteurCourbe,
        finCourbe,
        hauteurCourbe,
      )
      ..lineTo(size.width, hauteurCourbe)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawShadow(path, const Color(0x26000000), 8, true);
    canvas.drawPath(path, Paint()..color = couleurFond);
  }

  @override
  bool shouldRepaint(covariant _NavigationMobilePainter oldDelegate) =>
      couleurFond != oldDelegate.couleurFond;
}

class _OngletNavigationMobile extends StatelessWidget {
  const _OngletNavigationMobile({
    required this.icone,
    required this.libelle,
    required this.selectionne,
    required this.onTap,
    this.surEleve = false,
  });

  final IconData icone;
  final String libelle;
  final bool selectionne;
  final VoidCallback onTap;
  final bool surEleve;

  @override
  Widget build(BuildContext context) {
    final palette = FermePalette.of(context);
    final sombre = Theme.of(context).brightness == Brightness.dark;
    final couleur = selectionne
        ? (sombre ? palette.primary : const Color(0xFFD9F3EB))
        : (sombre ? palette.textSecondary : const Color(0xFFFFFFFF));
    return Tooltip(
      message: libelle,
      child: Semantics(
        button: true,
        selected: selectionne,
        label: libelle,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (surEleve)
                  SizedBox(
                    height: 52,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          top: -9,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: sombre
                                    ? palette.primary
                                    : const Color(0xFF29B98A),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.add_rounded,
                                color: sombre
                                    ? palette.background
                                    : const Color(0xFF145A3A),
                                size: 23,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  Icon(icone, color: couleur, size: 23),
                  const SizedBox(height: 2),
                  Text(
                    libelle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: couleur,
                      fontSize: 10,
                      fontWeight: selectionne
                          ? FontWeight.w800
                          : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: selectionne ? 20 : 0,
                    height: 2,
                    decoration: BoxDecoration(
                      color: couleur,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BoutonNavigation extends StatelessWidget {
  const _BoutonNavigation({
    required this.icone,
    required this.libelle,
    required this.onPressed,
    this.selectionne = false,
  });

  final IconData icone;
  final String libelle;
  final VoidCallback onPressed;
  final bool selectionne;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    return Tooltip(
      message: libelle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Material(
          color: selectionne ? couleurs.secondaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(
                icone,
                color: selectionne
                    ? couleurs.onSecondaryContainer
                    : couleurs.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Menu du compte ; la gestion des utilisateurs est une destination latérale.
class _BoutonCompte extends StatelessWidget {
  const _BoutonCompte();

  Future<void> _deconnecter(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AuthService.instance.deconnecter();
    } on ErreurApi catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return SizedBox(
      width: 36,
      height: 36,
      child: PopupMenuButton<String>(
        tooltip: loc.account,
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.account_circle_outlined),
        onSelected: (valeur) {
          if (valeur == 'deconnexion') {
            unawaited(_deconnecter(context));
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(
            value: 'deconnexion',
            child: Row(
              children: [
                const Icon(Icons.logout_rounded),
                const SizedBox(width: 12),
                Text(loc.disconnect),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HistoriqueSelectionPage extends StatefulWidget {
  const HistoriqueSelectionPage({
    super.key,
    required this.service,
    this.active = false,
  });

  final WsService service;
  final bool active;

  @override
  State<HistoriqueSelectionPage> createState() =>
      _HistoriqueSelectionPageState();
}

class _HistoriqueSelectionPageState extends State<HistoriqueSelectionPage> {
  static const _vertForet = Color(0xFF145A3A);
  static const _vert = Color(0xFF16845A);
  static const _menthe = Color(0xFFD9F3EB);
  static const _texte = Color(0xFF244536);
  static const _secondaire = Color(0xFF718096);
  static const _bordure = Color(0xFFE2ECE6);
  static const _surfaceCarte = Colors.white;

  /// Largeur maximale d'une carte (sur téléphone, la carte reste pleine largeur).
  static const double _largeurCarte = 480;

  final TextEditingController _rechercheController = TextEditingController();
  Map<String, InfoAnimal> _infosAnimaux = {};
  String _requete = '';
  bool _chargementInfosAnimaux = false;

  @override
  void initState() {
    super.initState();
    if (widget.active) unawaited(_chargerInfosAnimaux());
  }

  @override
  void didUpdateWidget(covariant HistoriqueSelectionPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      unawaited(_chargerInfosAnimaux());
    }
  }

  @override
  void dispose() {
    _rechercheController.dispose();
    super.dispose();
  }

  Future<void> _chargerInfosAnimaux() async {
    if (_chargementInfosAnimaux) return;
    _chargementInfosAnimaux = true;
    try {
      final infos = await AnimauxApi.lireTous();
      if (mounted) setState(() => _infosAnimaux = infos);
    } on ErreurApi catch (erreur) {
      if (mounted) _afficherErreurInfosAnimaux(erreur.message);
    } on FormatException catch (erreur) {
      if (mounted) _afficherErreurInfosAnimaux(erreur.message);
    } finally {
      _chargementInfosAnimaux = false;
    }
  }

  void _afficherErreurInfosAnimaux(String detail) {
    final loc = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${loc.animalInfoUnavailable} $detail')),
    );
  }

  void _onRechercheChanged(String valeur) {
    setState(() => _requete = valeur.trim().toLowerCase());
  }

  void _effacerRecherche() {
    _rechercheController.clear();
    setState(() => _requete = '');
  }

  /// Ouvre la page d'analyse LSTM (mouvements agités).
  void _ouvrirLstm(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const LstmPage()));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.service,
      builder: (context, _) {
        final loc = AppLocalizations.of(context)!;
        final ids = widget.service.positions.keys.toList()..sort();
        final animauxFiltres = ids
            .where(
              (id) => _requete.isEmpty || id.toLowerCase().contains(_requete),
            )
            .toList();

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _entete(loc, onAnalyse: () => _ouvrirLstm(context)),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _largeurCarte,
                      ),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                            child: _resumeAnimaux(ids.length, loc),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                            child: _barreRecherche(loc),
                          ),
                          Expanded(
                            child: ids.isEmpty
                                ? Center(
                                    child: _etatVide(
                                      icone: Icons.timeline_rounded,
                                      message: loc.noHistoryAnimals,
                                    ),
                                  )
                                : animauxFiltres.isEmpty
                                ? Center(
                                    child: _etatVide(
                                      icone: Icons.search_off_rounded,
                                      titre: loc.noAnimalFound,
                                      message: loc.noAnimalMatchesSearch(
                                        _rechercheController.text.trim(),
                                      ),
                                      onReset: _effacerRecherche,
                                    ),
                                  )
                                : ListView.separated(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    keyboardDismissBehavior:
                                        ScrollViewKeyboardDismissBehavior
                                            .onDrag,
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      4,
                                      16,
                                      24,
                                    ),
                                    itemCount: animauxFiltres.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 10),
                                    itemBuilder: (context, index) {
                                      final animalId = animauxFiltres[index];
                                      final info = _infosAnimaux[animalId];

                                      return HistoryAnimalCard(
                                        animalId: animalId,
                                        subtitle: loc.viewActivityForSevenDays,
                                        photoDisponible:
                                            info?.photoDisponible ?? false,
                                        photoVersion: info?.photoVersion,
                                        onTap: () {
                                          FocusScope.of(context).unfocus();
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  HistoriqueActivitePage(
                                                    animalId: animalId,
                                                  ),
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _barreRecherche(AppLocalizations loc) {
    return TextField(
      controller: _rechercheController,
      onChanged: _onRechercheChanged,
      textInputAction: TextInputAction.search,
      cursorColor: _vert,
      style: const TextStyle(
        color: _texte,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: loc.searchAnimalId,
        hintStyle: const TextStyle(
          color: _secondaire,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        filled: true,
        fillColor: _surfaceCarte,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        prefixIcon: const Icon(Icons.search_rounded, color: _vert),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _rechercheController,
          builder: (context, value, _) {
            if (value.text.isEmpty) return const SizedBox.shrink();
            return IconButton(
              tooltip: loc.clear,
              onPressed: _effacerRecherche,
              icon: const Icon(Icons.close_rounded, color: _secondaire),
            );
          },
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _bordure),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: _vert, width: 1.5),
        ),
      ),
    );
  }

  Widget _entete(AppLocalizations loc, {required VoidCallback onAnalyse}) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_vertForet, _vert],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -28,
            bottom: -64,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 22,
                ),
              ),
            ),
          ),
          Positioned(
            right: 12,
            bottom: 8,
            child: Icon(
              Icons.agriculture_rounded,
              size: 92,
              color: Colors.white.withValues(alpha: 0.10),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _largeurCarte),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loc.recentAnimalActivity.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _menthe,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.05,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            loc.historyTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              height: 1.12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _BoutonLstm(onTap: onAnalyse),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      loc.selectAnimalForActivity,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.82),
                        fontSize: 12,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resumeAnimaux(int nombre, AppLocalizations loc) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: _surfaceCarte,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _bordure),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C145A3A),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: _menthe,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.pets_rounded, color: _vert, size: 23),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              loc.yourAnimals,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _secondaire,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            '$nombre',
            style: const TextStyle(
              color: _texte,
              fontSize: 24,
              height: 1,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _etatVide({
    required IconData icone,
    required String message,
    String? titre,
    VoidCallback? onReset,
  }) {
    return Container(
      margin: const EdgeInsets.all(24),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: _surfaceCarte,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _bordure),
        boxShadow: const [
          BoxShadow(
            color: Color(0x09145A3A),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: const BoxDecoration(
              color: _menthe,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icone, color: _vert, size: 30),
          ),
          const SizedBox(height: 16),
          if (titre != null) ...[
            Text(
              titre,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _texte,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
          ],
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: titre == null ? _texte : _secondaire,
              fontSize: titre == null ? 14 : 13,
              height: 1.5,
              fontWeight: titre == null ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          if (onReset != null) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: Text(AppLocalizations.of(context)!.resetSearch),
              style: TextButton.styleFrom(foregroundColor: _vert),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// AJOUT LSTM : bouton d'accès (remplace l'icône de bonhomme qui court)
// ---------------------------------------------------------------------------
const Color _lstmMenthe = Color(0xFFD9F3EB);

class _BoutonLstm extends StatelessWidget {
  const _BoutonLstm({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Tooltip(
      message: loc.historyAnalysisTooltip,
      child: Material(
        color: _lstmMenthe.withValues(alpha: 0.16),
        shape: const StadiumBorder(side: BorderSide(color: Color(0xFF8DD9BB))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.insights_rounded,
                  color: _lstmMenthe,
                  size: 18,
                ),
                const SizedBox(width: 5),
                Text(
                  loc.aiAnalysis,
                  style: const TextStyle(
                    color: _lstmMenthe,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
