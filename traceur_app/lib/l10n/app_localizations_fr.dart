// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Traceur GPS';

  @override
  String get homeGreeting => 'Bonjour !';

  @override
  String get homeTab => 'Accueil';

  @override
  String get languageFrench => 'Français';

  @override
  String get languageArabic => 'العربية';

  @override
  String get settingsLanguage => 'Langue';

  @override
  String get languageSelection => 'Choisir la langue';

  @override
  String get identifyCollarTitle => 'Identifier un collier';

  @override
  String get identifyCollarSubtitle => 'Localisez votre collier facilement';

  @override
  String get identifyCollarBluetoothPending => 'Bluetooth en attente';

  @override
  String get identifyCollarIntroTitle => 'Identification Bluetooth';

  @override
  String get identifyCollarIntro =>
      'Saisissez le numéro inscrit sur votre collier pour lancer sa recherche à proximité.';

  @override
  String get identifyCollarNumber => 'Numéro du collier';

  @override
  String get identifyCollarExample => 'Exemple : 50';

  @override
  String get identifyCollarSearch => 'Rechercher le collier';

  @override
  String get identifyCollarSearchInProgress => 'Recherche du collier en cours…';

  @override
  String get identifyCollarInvalidNumber => 'Saisissez un numéro de 0 à 999.';

  @override
  String identifyCollarScanning(Object name) {
    return 'Recherche de $name…';
  }

  @override
  String get identifyCollarScanDuration =>
      'Le scan peut durer jusqu’à 5 minutes. Approchez-vous des animaux.';

  @override
  String identifyCollarDetected(Object name) {
    return '$name détecté';
  }

  @override
  String get identifyCollarVeryClose => 'Très proche';

  @override
  String get identifyCollarClose => 'Proche';

  @override
  String get identifyCollarFar => 'Loin';

  @override
  String get identifyCollarNotDetectedTitle => 'Aucun collier détecté';

  @override
  String get identifyCollarNotDetected =>
      'Vérifiez le numéro, rapprochez-vous du collier et secouez-le pour activer le Bluetooth, puis relancez la recherche.';

  @override
  String get identifyCollarRetry => 'Relancer le scan';

  @override
  String get identifyCollarConfirmAnimal => 'C’est l’animal correspondant';

  @override
  String get identifyCollarChooseAnimal => 'Choisissez l’animal à associer';

  @override
  String get identifyCollarNoAnimals =>
      'Aucun animal existant n’est disponible dans la liste.';

  @override
  String get identifyCollarAssociationFailed =>
      'Impossible d’associer le collier.';

  @override
  String get identifyCollarRetryAssociation => 'Réessayer l’association';

  @override
  String get identifyCollarPermissionDenied =>
      'L’autorisation Bluetooth est nécessaire pour rechercher le collier.';

  @override
  String get identifyCollarPermissionSettings =>
      'L’autorisation Bluetooth est refusée. Autorisez-la dans les réglages de l’application.';

  @override
  String get identifyCollarOpenSettings => 'Ouvrir les réglages';

  @override
  String get identifyCollarSettingsFailed =>
      'Impossible d’ouvrir les réglages de l’application.';

  @override
  String get identifyCollarBluetoothOff => 'Le Bluetooth est désactivé.';

  @override
  String get identifyCollarEnableBluetooth => 'Activer le Bluetooth';

  @override
  String get identifyCollarBluetoothEnableFailed =>
      'Impossible d’activer le Bluetooth. Activez-le dans les réglages du téléphone.';

  @override
  String get identifyCollarScanError => 'Le scan Bluetooth a échoué.';

  @override
  String get identifyCollarUnsupported =>
      'Ce téléphone ne prend pas en charge le scan Bluetooth requis.';

  @override
  String identifyCollarAssociated(Object animalId) {
    return 'La photo est enregistrée et le collier est associé à l’animal $animalId.';
  }

  @override
  String get manageUsers => 'Gestion des utilisateurs';

  @override
  String get usersSubtitle => 'Gérez les utilisateurs de votre application';

  @override
  String get usersTitle => 'Utilisateurs';

  @override
  String get usersSearch => 'Rechercher un utilisateur...';

  @override
  String get usersClientRole => 'Client';

  @override
  String get usersAccessiblePages => 'Pages accessibles';

  @override
  String get usersSelectPage => 'Sélectionnez au moins une page accessible.';

  @override
  String get usersNotificationsBackendUnsupported =>
      'Le serveur ne prend pas encore en charge la page Notifications. Décochez-la ou mettez le serveur à jour.';

  @override
  String get usersBackendRequiresAge =>
      'Le backend doit être mis à jour : il exige encore le champ « âge », supprimé du formulaire.';

  @override
  String get usersAdministrators => 'Administrateurs';

  @override
  String get usersAdministrator => 'Administrateur';

  @override
  String get usersAdminRole => 'Admin';

  @override
  String get usersAdd => 'Ajouter';

  @override
  String get usersDelete => 'Supprimer';

  @override
  String get usersDeleteTitle => 'Supprimer ce compte ?';

  @override
  String usersDeleteMessage(Object name) {
    return '$name ne pourra plus se connecter.';
  }

  @override
  String get usersEmpty =>
      'Aucun utilisateur pour le moment.\nAppuyez sur « Ajouter » pour créer le premier.';

  @override
  String get usersNoAdministrators => 'Aucun administrateur.';

  @override
  String get usersNoUsers => 'Aucun utilisateur.';

  @override
  String get usersActions => 'Actions';

  @override
  String get usersNewUser => 'Nouvel utilisateur';

  @override
  String get usersNewUserSubtitle =>
      'Créez un accès pour un membre de votre ferme';

  @override
  String get usersPagesDescription =>
      'Sélectionnez les fonctionnalités auxquelles cet utilisateur pourra accéder.';

  @override
  String get usersCreateUser => 'Créer l\'utilisateur';

  @override
  String get usersPermissionGroupTracking => 'Navigation et suivi';

  @override
  String get usersPermissionGroupHerd => 'Gestion du troupeau';

  @override
  String get usersPermissionGroupCommunication =>
      'Communication et notifications';

  @override
  String get usersPermissionGroupAssistant => 'Assistant IA';

  @override
  String get usersPermissionGroupOther => 'Autres fonctionnalités';

  @override
  String get usersRole => 'Rôle';

  @override
  String get usersFirstName => 'Prénom';

  @override
  String get usersLoginNameHint => 'Nom affiché aux autres utilisateurs';

  @override
  String get usersAgeLabel => 'Âge';

  @override
  String usersAge(int age) {
    return '$age ans';
  }

  @override
  String get usersResidence => 'Lieu de résidence';

  @override
  String get usersPhone => 'Numéro de téléphone';

  @override
  String get usersCinPassword => 'CIN (mot de passe)';

  @override
  String get usersCinHint => '8 chiffres : il servira de mot de passe';

  @override
  String get usersRequiredField => 'Champ obligatoire.';

  @override
  String get usersAgeRequired => 'Âge obligatoire.';

  @override
  String get usersAgeRange => 'Entre 0 et 120.';

  @override
  String get usersPhoneInvalid => 'Numéro invalide.';

  @override
  String get usersCinInvalid => 'Le CIN doit contenir 8 chiffres.';

  @override
  String usersFieldTooLong(Object field, int limit) {
    return '$field : maximum $limit caractères.';
  }

  @override
  String get usersSaving => 'Enregistrement…';

  @override
  String get profileTitle => 'Profil propriétaire';

  @override
  String get profileDescription =>
      'Gérez vos informations personnelles et votre sécurité';

  @override
  String get profileSaveChanges => 'Enregistrer les modifications';

  @override
  String profileAccountNumber(Object number) {
    return 'Numéro client : $number';
  }

  @override
  String get profilePersonalDetails => 'Informations personnelles';

  @override
  String get profileSecurity => 'Sécurité du compte';

  @override
  String get profilePasswordChangeHint =>
      'Laissez les champs vides pour conserver le mot de passe actuel.';

  @override
  String get profileCurrentPassword => 'Mot de passe actuel';

  @override
  String get profileNewPassword => 'Nouveau mot de passe';

  @override
  String get profileConfirmPassword => 'Confirmer le nouveau mot de passe';

  @override
  String get profileNameInvalid =>
      'Le nom doit contenir au moins 2 caractères.';

  @override
  String get profileCurrentPasswordRequired =>
      'Saisissez le mot de passe actuel.';

  @override
  String get profileNewPasswordInvalid =>
      'Le nouveau mot de passe doit contenir au moins 8 caractères.';

  @override
  String get profilePasswordMismatch =>
      'Les mots de passe ne correspondent pas.';

  @override
  String get profilePasswordIncorrect =>
      'Le mot de passe actuel est incorrect.';

  @override
  String get profilePasswordFieldsRequired =>
      'Saisissez le mot de passe actuel et le nouveau mot de passe.';

  @override
  String get profileDuplicateName =>
      'Un compte avec ce nom existe déjà pour ce client.';

  @override
  String get profileSaved => 'Profil enregistré.';

  @override
  String get profilePasswordSaved =>
      'Profil et mot de passe enregistrés. Les autres appareils devront se reconnecter.';

  @override
  String get profileSaveFailed =>
      'Impossible d’enregistrer le profil. Vérifiez votre connexion puis réessayez.';

  @override
  String get profileClientUnavailable =>
      'Le profil propriétaire est indisponible.';

  @override
  String get mapTab => 'Carte';

  @override
  String get weatherTitle => 'Météo aujourd’hui';

  @override
  String get weatherMenuDescription =>
      'Consultez la météo du jour près de vous.';

  @override
  String get weatherSubtitle =>
      'Conditions actuelles et prévisions du jour selon votre position.';

  @override
  String get weatherEnableDescription =>
      'Activez la localisation pour obtenir la météo près de vous.';

  @override
  String get weatherLocationDisclosure =>
      'Votre position est transmise à Open-Meteo pour récupérer les prévisions. Elle n’est pas enregistrée dans l’application.';

  @override
  String get weatherEnableGps => 'Activer la localisation';

  @override
  String get weatherLoading => 'Localisation et chargement de la météo…';

  @override
  String get weatherGpsDisabled =>
      'La localisation du téléphone est désactivée.';

  @override
  String get weatherPermissionDenied =>
      'L’autorisation de localisation a été refusée. Vous pouvez réessayer.';

  @override
  String get weatherPermissionBlocked =>
      'L’autorisation est bloquée. Autorisez la localisation dans les réglages de l’application.';

  @override
  String get weatherLocationUnavailable =>
      'La position actuelle est indisponible. Vérifiez le signal GPS puis réessayez.';

  @override
  String get weatherNetworkError =>
      'Connexion impossible. Vérifiez votre réseau puis réessayez.';

  @override
  String get weatherApiError =>
      'Le service météo est momentanément indisponible.';

  @override
  String get weatherDataError =>
      'Les données reçues du service météo sont invalides.';

  @override
  String get weatherSettingsError =>
      'Impossible d’ouvrir les réglages de localisation.';

  @override
  String get weatherOpenGpsSettings => 'Activer dans les réglages';

  @override
  String get weatherOpenAppSettings => 'Ouvrir les réglages de l’application';

  @override
  String get weatherTryAgain => 'Réessayer';

  @override
  String get weatherRefresh => 'Actualiser';

  @override
  String weatherUpdatedAt(Object time) {
    return 'Mis à jour à $time';
  }

  @override
  String weatherFeelsLike(Object temperature) {
    return 'Ressenti $temperature';
  }

  @override
  String get weatherHumidity => 'Humidité';

  @override
  String get weatherWind => 'Vent';

  @override
  String get weatherPrecipitation => 'Précipitations';

  @override
  String get weatherDailyRange => 'Max / min aujourd’hui';

  @override
  String get weatherClear => 'Ciel dégagé';

  @override
  String get weatherPartlyCloudy => 'Partiellement nuageux';

  @override
  String get weatherOvercast => 'Couvert';

  @override
  String get weatherFog => 'Brouillard';

  @override
  String get weatherDrizzle => 'Bruine';

  @override
  String get weatherRain => 'Pluie';

  @override
  String get weatherSnow => 'Neige';

  @override
  String get weatherShowers => 'Averses';

  @override
  String get weatherThunderstorm => 'Orage';

  @override
  String get weatherUnknown => 'Conditions variables';

  @override
  String get assistantTitle => 'Assistant de la ferme';

  @override
  String get assistantMenuDescription =>
      'Posez des questions sur les statistiques de votre ferme.';

  @override
  String get assistantWelcome =>
      'Je peux répondre à vos questions sur les statistiques de votre ferme, comme le nombre d’animaux par espèce, par type ou par âge.';

  @override
  String get assistantExamplesTitle => 'Essayez une question';

  @override
  String get assistantExampleAnimals => 'Combien d’animaux sont enregistrés ?';

  @override
  String get assistantExampleCattle => 'Combien de vaches ont moins de 2 ans ?';

  @override
  String get assistantExampleUsers => 'Combien d’employés sont enregistrés ?';

  @override
  String get assistantPrivacyTitle => 'Données et confidentialité';

  @override
  String get assistantPrivacyNotice =>
      'Vos derniers messages et les statistiques agrégées de la ferme (sans noms ni identifiants) sont envoyés à Google Gemini. Avec l’offre gratuite, Google peut utiliser ces contenus pour améliorer ses services et des examinateurs peuvent les consulter. N’envoyez aucune donnée personnelle, sensible ou confidentielle. L’application ne conserve pas la conversation.';

  @override
  String get assistantInputHint => 'Posez une question sur votre ferme…';

  @override
  String get assistantSend => 'Envoyer';

  @override
  String get assistantThinking => 'L’assistant prépare sa réponse…';

  @override
  String get assistantError =>
      'L’assistant est momentanément indisponible. Réessayez.';

  @override
  String get assistantNotConfigured =>
      'L’assistant IA n’est pas configuré. L’administrateur doit vérifier la configuration Gemini du serveur.';

  @override
  String get assistantInvalidKey =>
      'La clé ou la requête Gemini est invalide. L’administrateur doit vérifier la configuration du serveur.';

  @override
  String get assistantQuota =>
      'Le quota ou la limite de requêtes Gemini est atteint. Réessayez plus tard.';

  @override
  String get assistantModelMissing =>
      'Le modèle Gemini configuré est introuvable. L’administrateur doit vérifier son nom.';

  @override
  String get assistantBackendMissing =>
      'Le backend ne reconnaît pas encore l’assistant IA. Il doit être mis à jour.';

  @override
  String get assistantNetworkError =>
      'Connexion impossible. Vérifiez votre réseau puis réessayez.';

  @override
  String get assistantInvalidResponse =>
      'La réponse reçue est invalide. Réessayez.';

  @override
  String get assistantRetry => 'Réessayer';

  @override
  String get navigationShow => 'Afficher la navigation';

  @override
  String get navigationHide => 'Masquer la navigation';

  @override
  String get navigationMore => 'Plus';

  @override
  String get herdsTab => 'Troupeaux';

  @override
  String get alertsTab => 'Alertes';

  @override
  String get animalsTab => 'Animaux';

  @override
  String get historyTab => 'Historique';

  @override
  String get workTimeTab => 'Temps de travail';

  @override
  String get workTimeTitle => 'Mon temps de travail';

  @override
  String get workTimeSubtitle => 'Suivez votre activité quotidienne.';

  @override
  String get workDay => 'Journée';

  @override
  String get workDayNotStarted => 'Aucune journée de travail en cours.';

  @override
  String get workDayActiveSince => 'Journée commencée à';

  @override
  String get workStartDay => 'Débuter ma journée';

  @override
  String get workFinishDay => 'Terminer ma journée';

  @override
  String get workDayStarted => 'Journée démarrée.';

  @override
  String get workDayFinished => 'Journée terminée.';

  @override
  String get workTasks => 'Tâches';

  @override
  String get workTaskName => 'Nom de la tâche';

  @override
  String get workTaskHint => 'Ex. : soins aux animaux';

  @override
  String get workStartTask => 'Débuter une tâche';

  @override
  String get workFinishTask => 'Terminer la tâche';

  @override
  String get workTaskActiveSince => 'Tâche en cours depuis';

  @override
  String get workStartDayFirst =>
      'Débutez votre journée pour enregistrer une tâche.';

  @override
  String get workNoActiveTask => 'Aucune tâche en cours.';

  @override
  String get workTasksToday => 'Tâches enregistrées';

  @override
  String get workTaskStarted => 'Tâche démarrée.';

  @override
  String get workTaskFinished => 'Tâche terminée.';

  @override
  String get workHours => 'h';

  @override
  String get workMinutes => 'min';

  @override
  String get workOffline =>
      'Hors connexion : les actions seront synchronisées au retour du réseau.';

  @override
  String workPending(int count) {
    return '$count événement(s) en attente de synchronisation.';
  }

  @override
  String get workEventSavedOffline => 'Action enregistrée hors connexion.';

  @override
  String get workAdminTitle => 'Temps de travail des utilisateurs';

  @override
  String get salaryPageTitle => 'Salaires';

  @override
  String get salaryPageDescription =>
      'Définissez un tarif horaire et consultez les montants calculés selon les heures travaillées.';

  @override
  String get salarySelectUser => 'Choisir un utilisateur';

  @override
  String get salaryHourlyRate => 'Tarif horaire';

  @override
  String get salaryHourlyRateHint => 'Ex. 8,500';

  @override
  String get salarySaveRate => 'Enregistrer le tarif';

  @override
  String get salaryRateSaved => 'Tarif horaire enregistré.';

  @override
  String get salaryRateInvalid =>
      'Saisissez un montant valide supérieur à zéro.';

  @override
  String get salaryRateNotSet =>
      'Aucun tarif horaire n’est défini pour cet utilisateur.';

  @override
  String salaryPeriod(Object start, Object end) {
    return 'Période du $start au $end';
  }

  @override
  String get salaryTotal => 'Salaire total estimé';

  @override
  String get salaryDaily => 'Détail par jour';

  @override
  String salaryDailyAmount(Object amount) {
    return 'Salaire : $amount';
  }

  @override
  String get salaryNoUsers =>
      'Aucun utilisateur disponible pour calculer les salaires.';

  @override
  String get salaryLoadError => 'Impossible de charger les salaires.';

  @override
  String get workPresenceTitle => 'Présence des utilisateurs';

  @override
  String get workPresenceDescription =>
      'La présence GPS est vérifiée toutes les 10 minutes uniquement pendant une journée active. Le serveur conserve l’état de présence, pas les coordonnées précises.';

  @override
  String get workPresenceZoneMissing =>
      'Le propriétaire doit définir le centre de la ferme depuis son appareil, sur place.';

  @override
  String get workPresenceSetZone => 'Définir le centre depuis ma position';

  @override
  String get workPresenceRadius => 'Rayon de la zone de travail (m)';

  @override
  String get workPresenceRadiusInvalid =>
      'Le rayon doit être compris entre 30 et 5 000 mètres.';

  @override
  String get workPresenceZoneSaved => 'La zone de travail a été enregistrée.';

  @override
  String get workPresenceStatusInside => 'Dans la ferme';

  @override
  String get workPresenceStatusOutside => 'Hors de la ferme';

  @override
  String get workPresenceStatusUnverified => 'Présence non vérifiée';

  @override
  String get workPresenceStatusNotWorking => 'Pas de journée active';

  @override
  String get workPresenceStatusZoneMissing => 'Zone non configurée';

  @override
  String get workPresenceStatusLowAccuracy => 'Précision insuffisante';

  @override
  String get workPresenceLastCheck => 'Dernière vérification';

  @override
  String workPresenceTask(String task) {
    return 'Tâche déclarée : $task';
  }

  @override
  String get workPresenceNoEmployees => 'Aucun utilisateur à superviser.';

  @override
  String get workPresenceRequestAdminDescription =>
      'Touchez un utilisateur pour lui envoyer une demande. Sa position sera transmise uniquement après son accord.';

  @override
  String get workPresenceRequestTitle => 'Demande de partage de position';

  @override
  String get workPresenceRequestDescription =>
      'Votre administrateur vous demande de partager votre position actuelle. Si vous acceptez, une seule position sera envoyée et visible sur la carte pendant 15 minutes.';

  @override
  String get workPresenceRequestAccept => 'Partager ma position';

  @override
  String get workPresenceRequestDecline => 'Refuser la demande';

  @override
  String get workPresenceRequestSent =>
      'Votre position a été envoyée à l’administrateur.';

  @override
  String get workPresenceRequestDeclined =>
      'Vous avez refusé la demande de position.';

  @override
  String get workPresenceRequestSentAdmin =>
      'Demande envoyée. La position sera visible après l’accord de l’utilisateur.';

  @override
  String get workPresenceRequestPending =>
      'Demande envoyée : en attente de réponse';

  @override
  String get workPresenceRequestReceived => 'Position partagée après accord';

  @override
  String get workPresenceRequestRefused => 'Demande refusée';

  @override
  String get workPresenceViewMap => 'Afficher la position sur la carte';

  @override
  String get workPresenceTrackingActive =>
      'La vérification GPS est active pendant cette journée de travail.';

  @override
  String get workPresenceTrackingUnavailable =>
      'Présence non vérifiée : le suivi GPS n’est pas actif.';

  @override
  String get workPresenceResumeTracking => 'Reprendre le suivi GPS';

  @override
  String get workPresencePermission =>
      'Autorisez la localisation pendant l’utilisation de l’application.';

  @override
  String get workPresenceBackgroundPermission =>
      'Autorisez la localisation en arrière-plan pour vérifier la présence pendant que l’application est fermée.';

  @override
  String get workPresenceLocationUnavailable =>
      'Position indisponible. Activez le GPS et réessayez.';

  @override
  String get workPresenceOpenLocationSettings =>
      'Ouvrir les réglages de localisation';

  @override
  String get workPresenceLocationImprecise =>
      'La position GPS est trop imprécise. Activez la localisation précise et réessayez dans une zone dégagée.';

  @override
  String get workPresenceMockLocation =>
      'Une position simulée ne peut pas définir la zone de la ferme.';

  @override
  String get workPresenceZoneDescription =>
      'Cette zone est distincte de celle des animaux. Seul l’état « dans la ferme / hors de la ferme » est transmis à la supervision.';

  @override
  String get workPresenceServiceUnavailable =>
      'Le suivi de présence n’a pas pu démarrer.';

  @override
  String get workPresenceAndroidOnly =>
      'Le suivi de présence est actuellement disponible sur Android.';

  @override
  String get workStatsPeriod => 'Durées déclarées sur les 30 derniers jours';

  @override
  String get workStatsEmpty => 'Aucune activité enregistrée sur cette période.';

  @override
  String get workStatsError => 'Impossible de charger les statistiques.';

  @override
  String workDaysCount(int count) {
    return '$count jour(s)';
  }

  @override
  String get settingsTab => 'Réglages';

  @override
  String get account => 'Compte';

  @override
  String get toggleBackgroundImage => 'Atténuer l’image de fond';

  @override
  String get showBackgroundImage => 'Afficher l’image en couleurs';

  @override
  String get disconnect => 'Se déconnecter';

  @override
  String get login => 'Connexion';

  @override
  String get register => 'Inscription';

  @override
  String get start => 'Commencer';

  @override
  String get authorizedAccess => 'Accès réservé aux comptes autorisés';

  @override
  String get authConnecting => 'Connexion au serveur…';

  @override
  String get authWelcome => 'Bienvenue';

  @override
  String get authCreateMainAccount => 'Créer le compte principal';

  @override
  String get authFirstAccountDescription =>
      'Aucun compte n’existe encore. Ce compte sera le client propriétaire de cet espace : il pourra ajouter des utilisateurs et choisir leurs pages accessibles.';

  @override
  String get authLoginDescription =>
      'Connectez-vous pour accéder au suivi de votre troupeau.';

  @override
  String get loginFarmCode => 'Code de la ferme (8 chiffres)';

  @override
  String get loginLinkFarm => 'Associer une ferme';

  @override
  String get loginChangeFarm => 'Changer de ferme associée';

  @override
  String get loginLink => 'Associer';

  @override
  String get authName => 'Nom';

  @override
  String get authEnterName => 'Entrez votre nom';

  @override
  String get authNameRequired => 'Le nom est obligatoire.';

  @override
  String get authMinNameLength => 'Au moins 2 caractères.';

  @override
  String get authPassword => 'Mot de passe';

  @override
  String get authPasswordRequired => 'Le mot de passe est obligatoire.';

  @override
  String get authMinPasswordLength => 'Au moins 8 caractères.';

  @override
  String get authConfirmPassword => 'Confirmer le mot de passe';

  @override
  String get authPasswordsMismatch => 'Les mots de passe diffèrent.';

  @override
  String get authShowPassword => 'Afficher';

  @override
  String get authHidePassword => 'Masquer';

  @override
  String get authCreateAccount => 'Créer le compte';

  @override
  String get authNetworkError =>
      'Connexion impossible. Vérifiez votre réseau puis réessayez.';

  @override
  String get authInvalidInformation => 'Certaines informations sont invalides.';

  @override
  String authServerError(int statusCode) {
    return 'Erreur serveur ($statusCode).';
  }

  @override
  String get roleTitle => 'Le rôle de l\'application';

  @override
  String get appRoleDescription =>
      'Traceur vous permet de localiser vos animaux en temps réel, de surveiller leurs déplacements et d\'être alerté dès qu\'un animal quitte la zone autorisée.';

  @override
  String get trackingByGps => 'SUIVI DU TROUPEAU PAR GPS';

  @override
  String get configuration => 'CONFIGURATION';

  @override
  String get liveLocation => 'Localisation en direct';

  @override
  String get liveLocationDescription =>
      'Visualisez la position de chaque animal sur la carte, en temps réel.';

  @override
  String get securityZone => 'Zone de sécurité';

  @override
  String get securityZoneDescription =>
      'Définissez un périmètre autour du pâturage pour garder le troupeau sous contrôle.';

  @override
  String get instantAlerts => 'Alertes instantanées';

  @override
  String get instantAlertsDescription =>
      'Soyez prévenu immédiatement en cas de sortie de zone ou d\'anomalie.';

  @override
  String get routeHistory => 'Historique des trajets';

  @override
  String get routeHistoryDescription =>
      'Consultez les déplacements passés pour mieux comprendre le comportement du troupeau.';

  @override
  String get herdMonitoring => 'Surveillance du troupeau';

  @override
  String get herdMonitoringDescription =>
      'Personnalisez les seuils et les alertes selon vos besoins.';

  @override
  String availableParameters(Object count) {
    return '$count paramètres disponibles';
  }

  @override
  String get loadingParameters => 'Chargement des paramètres…';

  @override
  String get loadingImpossible => 'Chargement impossible';

  @override
  String get retry => 'Réessayer';

  @override
  String get saveParameters => 'Enregistrer les paramètres';

  @override
  String get settingsLanguageSection => 'Langue';

  @override
  String get languageToggleHint => 'Choisissez votre langue préférée';

  @override
  String get settingsSubtitle =>
      'Personnalisez votre expérience et le suivi de votre troupeau';

  @override
  String get settingsAppearanceTitle => 'Apparence';

  @override
  String get settingsAppearanceDescription =>
      'Choisissez le mode d’affichage de l’application.';

  @override
  String get settingsThemeLight => 'Clair';

  @override
  String get settingsThemeDark => 'Sombre';

  @override
  String get settingsThresholdsTitle => 'SURVEILLANCE ET SEUILS D’ALERTE';

  @override
  String get distanceAlertSection => 'Alertes de distance';

  @override
  String get distanceAlertSectionDescription =>
      'Détectez les animaux qui s’éloignent au-delà de la distance définie.';

  @override
  String get parameterGroupingDistance => 'Distance de regroupement';

  @override
  String get parameterGroupingDistanceDescription =>
      'Deux animaux plus proches que cette distance sont dans le même groupe.';

  @override
  String get parameterMaximumDistance => 'Éloignement maximal';

  @override
  String get parameterMaximumDistanceDescription =>
      'Au-delà de cette distance du troupeau, l’animal est considéré comme isolé.';

  @override
  String get parameterMinimumHerdSize => 'Taille minimale du troupeau';

  @override
  String get parameterMinimumHerdSizeDescription =>
      'Nombre minimum d’animaux pour former un troupeau.';

  @override
  String get parameterMaximumSpeed => 'Vitesse maximale';

  @override
  String get parameterMaximumSpeedDescription =>
      'Au-dessus de cette vitesse, un dépassement est détecté.';

  @override
  String get parameterImmobilityDuration => 'Durée d’immobilité';

  @override
  String get parameterImmobilityDurationDescription =>
      'Temps sans déplacement avant de déclencher une alerte.';

  @override
  String get parameterCollarSignalDelay => 'Délai sans signal du collier';

  @override
  String get parameterCollarSignalDelayDescription =>
      'Temps sans nouvelle donnée avant de déclencher une alerte.';

  @override
  String get herdGroupingSection => 'Regroupement du troupeau';

  @override
  String get herdGroupingSectionDescription =>
      'Comment les animaux sont regroupés et suivis.';

  @override
  String get speedAndImmobilitySection => 'Vitesse et immobilité';

  @override
  String get speedAndImmobilitySectionDescription =>
      'Seuils de vitesse et de repos des animaux.';

  @override
  String get collarSignalSection => 'Signal du collier';

  @override
  String get collarSignalSectionDescription =>
      'Surveillance du signal envoyé par le collier.';

  @override
  String get settingsLoadError =>
      'Impossible de charger les paramètres. Vérifiez votre connexion, puis réessayez.';

  @override
  String get settingsSaveSuccess => 'Les paramètres ont bien été enregistrés.';

  @override
  String get settingsSaveError =>
      'Enregistrement impossible. Vérifiez votre connexion puis réessayez.';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsControlCenter => 'CENTRE DE CONTRÔLE';

  @override
  String get notificationsSubtitle => 'Restez informé de votre troupeau';

  @override
  String get notificationsDescription =>
      'Surveillez les alertes de votre troupeau pendant la durée choisie.';

  @override
  String get monitoringDurationLabel => 'Durée de surveillance';

  @override
  String get monitoringStart => 'Activer la surveillance';

  @override
  String get monitoringStop => 'Arrêter la surveillance';

  @override
  String get monitoringActive => 'Surveillance active';

  @override
  String get monitoringInactive => 'Surveillance inactive';

  @override
  String get monitoringStatusLoading => 'Chargement';

  @override
  String get monitoringStatusActive => 'Active';

  @override
  String get monitoringStatusInactive => 'Inactive';

  @override
  String get monitoringStatusError => 'Erreur';

  @override
  String get monitoringRunningDescription =>
      'Les alertes sont vérifiées toutes les 30 secondes, pendant la durée choisie. Une connexion Internet est nécessaire.';

  @override
  String get monitoringPermissionDenied =>
      'Autorisez les notifications dans Android pour recevoir les alertes.';

  @override
  String get monitoringOperationError =>
      'Impossible de modifier la surveillance des alertes.';

  @override
  String get messagesNotifications => 'Notifications de messages';

  @override
  String get messagesNotificationsDescription =>
      'Recevez une notification à l’arrivée d’un nouveau message, même si l’application est fermée.';

  @override
  String get messagesNotificationsEnabled =>
      'Notifications de messages activées.';

  @override
  String get messagesNotificationsDisabled =>
      'Notifications de messages désactivées.';

  @override
  String get notificationsPermissionRequired =>
      'Autorisez les notifications dans les réglages Android pour continuer.';

  @override
  String notificationDurationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String notificationDurationHours(int hours) {
    return '$hours h';
  }

  @override
  String get settingsUnexpectedError => 'Une erreur est survenue.';

  @override
  String settingsServerError(int statusCode) {
    return 'Le serveur a répondu avec le code $statusCode.';
  }

  @override
  String settingsInvalidValue(Object label) {
    return '$label : saisissez une valeur valide.';
  }

  @override
  String get requiredField => 'Obligatoire.';

  @override
  String get integerRequired => 'Nombre entier requis.';

  @override
  String get numberRequired => 'Nombre requis.';

  @override
  String get settingsSaving => 'Enregistrement…';

  @override
  String get settingsChangesApplied =>
      'Les changements sont appliqués après leur enregistrement.';

  @override
  String get languageFrenchOption => 'Français';

  @override
  String get languageArabicOption => 'العربية';

  @override
  String get close => 'Fermer';

  @override
  String countAlerts(Object count) {
    return '$count en alerte';
  }

  @override
  String get searchAnimalsAndCoordinates =>
      'Rechercher un animal ou des coordonnées';

  @override
  String zoneLabel(Object name) {
    return 'Zone : $name';
  }

  @override
  String get unknownZone => 'pâturage';

  @override
  String get positionLive => 'Position en direct';

  @override
  String get collarNoSignal => 'Collier sans signal';

  @override
  String get alertActive => 'Alerte active';

  @override
  String get largestGroupTitle => 'Le plus grand groupe';

  @override
  String get herdGroupLabel => 'Grand troupeau';

  @override
  String smallHerdLabel(Object number) {
    return 'Petit troupeau $number';
  }

  @override
  String isolatedCow(Object id) {
    return 'Vache isolée · $id';
  }

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get languageSection => 'Langue';

  @override
  String get save => 'Enregistrer';

  @override
  String get cancel => 'Annuler';

  @override
  String countAnimals(Object count) {
    return '$count animaux';
  }

  @override
  String get onlineStatus => 'En ligne';

  @override
  String get offlineStatus => 'Hors ligne';

  @override
  String get alertsTitle => 'Alertes';

  @override
  String get alertsMonitoring => 'Surveillance du troupeau';

  @override
  String get alertsToHandle => 'Alertes à traiter';

  @override
  String get alertsToHandleMessage =>
      'Les alertes se mettent à jour en direct.';

  @override
  String get active => 'Actif';

  @override
  String get information => 'Information';

  @override
  String get alertSection => 'Alertes';

  @override
  String get infoSection => 'Information';

  @override
  String get noAlertsActive => 'Aucune alerte active';

  @override
  String get noAlertsMessage =>
      'Votre troupeau est sous surveillance. Les nouvelles alertes apparaîtront ici.';

  @override
  String get connectionInterrupted => 'Connexion interrompue';

  @override
  String get connectionInterruptedMessage =>
      'La connexion est interrompue. Les alertes apparaîtront lorsque la connexion sera rétablie.';

  @override
  String get animalLeftHerd => 'Cet animal s\'est éloigné du reste du troupeau';

  @override
  String get animalOutsidePasture => 'Cet animal est sorti du pâturage';

  @override
  String animalAtDistanceFromLimit(Object distance) {
    return 'Il se trouve à $distance m de la limite.';
  }

  @override
  String get animalInactive =>
      'Cet animal n\'a presque pas bougé depuis longtemps. Vérifiez qu\'il n\'est pas blessé ou malade.';

  @override
  String get abnormalMovement =>
      'Cet animal se déplace plus vite ou plus loin que d\'habitude.';

  @override
  String get collarSilent =>
      'Le collier n\'envoie plus de signal. Vérifiez la batterie ou la couverture réseau.';

  @override
  String get abnormalBehavior =>
      'Le comportement de cet animal a changé par rapport à ses habitudes.';

  @override
  String get noDetailProvided => 'Aucun détail fourni.';

  @override
  String get dateUnavailable => 'Date non disponible';

  @override
  String get lstmPageTitle => 'Mouvements inhabituels du troupeau';

  @override
  String get lstmPageSubtitle => 'Surveillance automatique du troupeau';

  @override
  String get lstmEventTitle => 'Mouvement inhabituel du troupeau';

  @override
  String get lstmExpectedPosition => 'Position attendue';

  @override
  String get lstmActualPosition => 'Position réelle';

  @override
  String lstmDistanceLabel(Object distance) {
    return 'Écart : $distance';
  }

  @override
  String lstmMeters(int distance) {
    return '$distance m';
  }

  @override
  String lstmKilometers(Object distance) {
    return '$distance km';
  }

  @override
  String lstmMovementDescription(Object distance) {
    return 'D’après les déplacements habituels du troupeau, son centre devait se trouver au point bleu. Il est détecté au point rouge, à environ $distance.';
  }

  @override
  String get lstmAdviceStrong =>
      'Ce déplacement du troupeau est très inhabituel : nous vous conseillons de vérifier sa situation.';

  @override
  String get lstmAdviceMarked =>
      'Ce déplacement du troupeau est inhabituel : une vérification est conseillée.';

  @override
  String get lstmAdviceModerate =>
      'Ce déplacement du troupeau est un peu inhabituel : à surveiller.';

  @override
  String get lstmLegacyPositionUnavailable =>
      'Les positions de cette ancienne alerte ne sont pas disponibles. Les prochaines alertes afficheront la carte.';

  @override
  String lstmTodayAt(Object time) {
    return 'Aujourd’hui à $time';
  }

  @override
  String lstmYesterdayAt(Object time) {
    return 'Hier à $time';
  }

  @override
  String lstmDateAt(Object day, Object month, int year, Object time) {
    return '$day/$month/$year à $time';
  }

  @override
  String get lstmLoadError =>
      'Impossible de charger les données. Vérifiez la connexion puis réessayez.';

  @override
  String get lstmNoEvents => 'Aucun mouvement inhabituel du troupeau';

  @override
  String get lstmNoEventsMessage =>
      'Le troupeau semble se déplacer normalement. Les nouvelles alertes apparaîtront ici.';

  @override
  String get startedAt => 'Début ·';

  @override
  String get viewActivityHistory => 'Voir l\'historique d\'activité';

  @override
  String get animalNotIdentified => 'Animal non identifié';

  @override
  String get unknownAlert => 'Alerte';

  @override
  String get animalSeparatedFromGroup =>
      'animal est actuellement séparé du groupe';

  @override
  String get animalsSeparatedFromGroup =>
      'animaux sont actuellement séparés du groupe';

  @override
  String get alertTypeOutOfZone => 'Animal éloigné du troupeau';

  @override
  String get alertTypeOutsidePasture => 'Animal sorti du pâturage';

  @override
  String get alertTypeInactive => 'Animal immobile depuis longtemps';

  @override
  String get alertTypeUnusualMovement => 'Déplacement anormal';

  @override
  String get alertTypeCollarSilent => 'Collier sans signal';

  @override
  String get alertTypeUnusualBehavior => 'Comportement inhabituel';

  @override
  String get herdOverviewTitle => 'Vue d’ensemble des groupes';

  @override
  String get herdManagementSubtitle => 'Gestion intelligente de vos animaux';

  @override
  String get herdConnectionActive => 'Suivi connecté';

  @override
  String get herdConnectionOffline => 'Hors connexion';

  @override
  String get herdActiveAnimals => 'Animaux actifs';

  @override
  String get herdGroupsToWatch => 'Groupes à surveiller';

  @override
  String get herdAtRisk => 'À risque';

  @override
  String get herdNoGroupsToWatch =>
      'Aucun groupe n’a dépassé le seuil de distance.';

  @override
  String get herdViewAnimals => 'Voir les animaux';

  @override
  String get waitingForData => 'En attente des données';

  @override
  String get groupsWillAppearHere =>
      'Les groupes apparaîtront ici dès réception des premières données.';

  @override
  String get herdDataIncomplete => 'Données de troupeau incomplètes';

  @override
  String get grandHerdNotYetDisplayed =>
      'Le grand troupeau ne peut pas encore être affiché. Vérifiez les données reçues.';

  @override
  String get noHerdDetected => 'Pas encore de troupeau détecté';

  @override
  String get groupAppearsWhenEnoughAnimals =>
      'Un groupe apparaîtra lorsqu’il y aura suffisamment d’animaux actifs.';

  @override
  String get zoomIn => 'Zoom avant';

  @override
  String get zoomOut => 'Zoom arrière';

  @override
  String get centerPasture => 'Centrer sur la zone de pâturage';

  @override
  String get centerAnimals => 'Centrer sur les animaux';

  @override
  String get waitingForFirstPositions => 'En attente des premières positions…';

  @override
  String get trackingConnectionInterrupted => 'Connexion au suivi interrompue';

  @override
  String get noPositionsAvailable =>
      'Aucune position disponible pour le moment';

  @override
  String get noPastureRecorded => 'Aucune zone de pâturage enregistrée';

  @override
  String noAnimalMatches(Object query) {
    return 'Aucun animal ne correspond à « $query »';
  }

  @override
  String get enterCoordinatesFormat =>
      'Saisissez les coordonnées sous la forme 36.80, 10.18';

  @override
  String get invalidCoordinatesExample =>
      'Coordonnées invalides. Exemple : 36.80, 10.18';

  @override
  String get pastureName => 'Pâturage';

  @override
  String get mainPastureName => 'Pâturage principal';

  @override
  String get automaticModeLabel => 'auto';

  @override
  String get noGroupsDetected => 'aucun groupe détecté';

  @override
  String groupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count groupes',
      one: '$count groupe',
      zero: 'aucun groupe',
    );
    return '$_temp0';
  }

  @override
  String get detectedGroups => 'GROUPES DÉTECTÉS';

  @override
  String get liveTrackedAnimals => 'Animaux suivis en direct';

  @override
  String get animalInAlert => 'Animal en alerte';

  @override
  String get alertSuffix => 'alerte';

  @override
  String get pastureZone => 'Zone de pâturage';

  @override
  String get distanceToMainHerd => 'Trait : distance au grand troupeau';

  @override
  String animalsInGroup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count animaux',
      one: '1 animal',
      zero: '0 animal',
    );
    return '$_temp0';
  }

  @override
  String animalsOutsideZone(int count, Object ids) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# animaux hors de la zone : $ids',
      one: '# animal hors de la zone : $ids',
    );
    return '$_temp0';
  }

  @override
  String get openStreetMapAttribution => '© les contributeurs d’OpenStreetMap';

  @override
  String get herdTracking => 'SUIVI DU TROUPEAU';

  @override
  String get currentComposition => 'Composition actuelle';

  @override
  String get herdCompositionDescription =>
      'Retrouvez les groupes et les animaux isolés.';

  @override
  String get isolatedGroups => 'Groupes isolés';

  @override
  String get animalsAlone => 'Animaux seuls';

  @override
  String get animalsInGroupLabel => 'Animaux dans le groupe';

  @override
  String get otherGroups => 'Autres groupes';

  @override
  String get noOtherGroups => 'Aucun autre groupe détecté pour le moment.';

  @override
  String get isolatedAnimal => 'Animal isolé';

  @override
  String get smallHerd => 'Petit troupeau';

  @override
  String get distanceUnavailable => 'Distance indisponible';

  @override
  String distanceFromMainHerd(Object distance) {
    return 'À $distance m du grand troupeau';
  }

  @override
  String get thresholdExceeded => 'Seuil dépassé';

  @override
  String get belowThreshold => 'Sous le seuil';

  @override
  String get animalIdsUnavailable => 'Identifiants des animaux indisponibles.';

  @override
  String get myHerd => 'Mon troupeau';

  @override
  String get animalTrackingPageTitle => 'Suivi des animaux';

  @override
  String get animalTrackingPageSubtitle => 'Consultez et gérez vos animaux';

  @override
  String get animalListTitle => 'Liste des animaux';

  @override
  String get filterAnimals => 'Filtrer les animaux';

  @override
  String get allAnimals => 'Tous';

  @override
  String get animalTrackingLive => 'Suivi des animaux en direct';

  @override
  String get trackedAnimals => 'Animaux suivis';

  @override
  String get searchAnimalsGroupsTypes =>
      'Rechercher un animal, un groupe ou un type';

  @override
  String get clearSearch => 'Effacer la recherche';

  @override
  String get cardsView => 'Cartes';

  @override
  String get tableView => 'Tableau';

  @override
  String get animalsHeading => 'ANIMAUX';

  @override
  String resultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count résultats',
      one: '$count résultat',
    );
    return '$_temp0';
  }

  @override
  String get identifier => 'Identifiant';

  @override
  String get group => 'Groupe';

  @override
  String get type => 'Type';

  @override
  String get sex => 'Sexe';

  @override
  String get age => 'Âge';

  @override
  String get weight => 'Poids';

  @override
  String get gps => 'GPS';

  @override
  String get lastMeasurement => 'Dernière mesure';

  @override
  String get action => 'Action';

  @override
  String get edit => 'Modifier';

  @override
  String get editInformation => 'Modifier les informations';

  @override
  String get unknownGroup => 'Groupe inconnu';

  @override
  String get addAnimalDetails => 'Compléter les informations';

  @override
  String animalInfoSaved(Object id) {
    return 'Informations de $id enregistrées';
  }

  @override
  String get animalInfoUnavailable => 'Informations des animaux indisponibles.';

  @override
  String get now => 'À l’instant';

  @override
  String timeAgo(Object count, Object unit) {
    return 'Il y a $count $unit';
  }

  @override
  String get secondsShort => 's';

  @override
  String get minutesShort => 'min';

  @override
  String get hoursShort => 'h';

  @override
  String get daysShort => 'j';

  @override
  String get gpsUnavailable => 'GPS indisponible';

  @override
  String get animalFeatures => 'Caractéristiques de l’animal';

  @override
  String get typeAndBreed => 'Type / race';

  @override
  String get currentValue => 'Valeur actuelle';

  @override
  String get female => 'Femelle';

  @override
  String get male => 'Mâle';

  @override
  String get yearsUnit => 'ans';

  @override
  String get monthsUnit => 'mois';

  @override
  String ageYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ans',
      one: '$count an',
    );
    return '$_temp0';
  }

  @override
  String ageMonths(Object count) {
    return '$count mois';
  }

  @override
  String get invalidNumber => 'Nombre invalide';

  @override
  String get ageRangeError => 'Entre 0 et 480 mois';

  @override
  String get weightRangeError => 'Entre 1 et 1500 kg';

  @override
  String get saveFailed => 'Enregistrement impossible.';

  @override
  String get waitingPositions => 'En attente des positions…';

  @override
  String get trackingOffline => 'Suivi hors ligne';

  @override
  String get noAnimalFound => 'Aucun animal trouvé';

  @override
  String get animalsAppearOnGps =>
      'Les animaux apparaîtront ici dès la prochaine mise à jour GPS.';

  @override
  String get connectionInterruptedAnimals =>
      'La connexion est interrompue. Les positions réapparaîtront à la reconnexion.';

  @override
  String get tryDifferentSearch =>
      'Essayez un autre identifiant, groupe ou type.';

  @override
  String get resetSearch => 'Réinitialiser la recherche';

  @override
  String get speciesCattle => 'Vaches';

  @override
  String get speciesSheep => 'Moutons';

  @override
  String get speciesHorses => 'Chevaux';

  @override
  String get breedHolstein => 'Prim’Holstein (Pie-noire)';

  @override
  String get breedBrownSwiss => 'Brune des Alpes (Brune)';

  @override
  String get breedTarentaise => 'Tarentaise (Tarasconnaise)';

  @override
  String get breedMontbeliarde => 'Montbéliarde';

  @override
  String get breedNormande => 'Normande';

  @override
  String get breedRedPied => 'Pie Rouge';

  @override
  String get breedJersey => 'Jersiaise';

  @override
  String get breedAtlasBrown => 'Brune de l’Atlas (vache locale / « Arbi »)';

  @override
  String get breedCapBonBlonde => 'Blonde du Cap-Bon';

  @override
  String get breedCrossbred => 'Races croisées';

  @override
  String get breedBarbarine => 'Barbarine (« Arbi »)';

  @override
  String get breedFineTail => 'Queue Fine de l’Ouest (« Gharbi »)';

  @override
  String get breedThibar => 'Noire de Thibar';

  @override
  String get breedSiciloSarde => 'Sicilo-Sarde';

  @override
  String get breedCherki => 'Cherki (hybride)';

  @override
  String get breedBarb => 'Barbe (Barbe tunisien)';

  @override
  String get breedArabian => 'Pur-Sang Arabe';

  @override
  String get breedArabBarb => 'Arabe-Barbe';

  @override
  String get breedMogodsPony => 'Poney des Mogods';

  @override
  String get breedThoroughbred => 'Pur-Sang (Anglais)';

  @override
  String get historyTitle => 'Historique d’activité';

  @override
  String get recentAnimalActivity => 'Suivi récent de vos animaux';

  @override
  String get searchAnimalId => 'Rechercher par ID (ex : cow01)';

  @override
  String get clear => 'Effacer';

  @override
  String get yourAnimals => 'Vos animaux';

  @override
  String get selectAnimalForActivity =>
      'Sélectionnez un animal pour consulter son activité.';

  @override
  String get viewActivityForSevenDays => 'Voir l’activité sur 7 jours';

  @override
  String get noHistoryAnimals => 'Aucun animal disponible pour l’historique.';

  @override
  String get noSearchResults => 'Aucun résultat';

  @override
  String get noAnimalToDisplay => 'Aucun animal à afficher';

  @override
  String noAnimalMatchesSearch(Object query) {
    return 'Aucun animal ne correspond à « $query ».';
  }

  @override
  String get lstmAnalysisTitle => 'Analyse d’activité par LSTM';

  @override
  String get purposeOfPage => 'À quoi sert cette page ?';

  @override
  String get lstmExplanation =>
      'Cette page rassemble l’historique d’activité de chaque animal. Les données du collier (position GPS et mouvements) sont analysées par un modèle LSTM, un réseau de neurones conçu pour comprendre des séquences dans le temps : il ne regarde pas une mesure isolée, mais la façon dont le comportement évolue d’heure en heure.';

  @override
  String get collection => 'Collecte';

  @override
  String get collarSendsMovement =>
      'Le collier envoie régulièrement la position et les mouvements de l’animal.';

  @override
  String get lstmAnalysis => 'Analyse LSTM';

  @override
  String get modelStudiesData =>
      'Le modèle étudie l’enchaînement des données pour reconnaître l’activité : repos, marche, course…';

  @override
  String get result => 'Résultat';

  @override
  String get historyHighlightsBehavior =>
      'L’historique met en évidence les comportements inhabituels pour vous permettre de réagir plus tôt.';

  @override
  String get historyAnalysisTooltip => 'Analyse LSTM : mouvements agités';

  @override
  String get aiAnalysis => 'Analyse IA';

  @override
  String get historyPeriod => 'Période à consulter';

  @override
  String get historyPeriodHint =>
      'Choisissez le nombre de derniers jours à afficher';

  @override
  String get dayShort => 'j';

  @override
  String dayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '$count jour',
    );
    return '$_temp0';
  }

  @override
  String get loadingHistory => 'Chargement de l’historique…';

  @override
  String get errorOccurred => 'Une erreur est survenue.';

  @override
  String get noMeasurementForAnimal =>
      'Aucune mesure disponible pour cet animal.';

  @override
  String get analysisServiceUnavailable =>
      'Le service d’analyse est momentanément indisponible.';

  @override
  String get historyNetworkError =>
      'Impossible de joindre le serveur. Vérifiez votre connexion, ou réessayez plus tard : le service d’analyse peut être en erreur pour cet animal.';

  @override
  String get invalidHistoryPeriod => 'La période demandée est invalide.';

  @override
  String get historyLoadError => 'Une erreur est survenue lors du chargement.';

  @override
  String get historyUnavailable => 'Historique indisponible';

  @override
  String get insufficientAiReference => 'Référence IA insuffisante';

  @override
  String get insufficientHistoryExplanation =>
      'Le modèle n’a pas assez de points de référence pour calculer un rythme habituel.';

  @override
  String get activityChartTitle => 'Activité de l’animal';

  @override
  String get noDataYet => 'Pas encore de données';

  @override
  String get noActivityForAnimal =>
      'Aucune activité à afficher pour cet animal.';

  @override
  String get noActivityData => 'Aucune donnée d’activité à afficher.';

  @override
  String get normalActivity => 'Normal';

  @override
  String get calmerThanUsual => 'Plus calme que d’habitude';

  @override
  String get moreActiveThanUsual => 'Plus actif que d’habitude';

  @override
  String get usualRhythmAi => 'Rythme habituel (IA)';

  @override
  String get noMeasurement => 'Aucune';

  @override
  String get calm => 'Calme';

  @override
  String get measured => 'Mesuré';

  @override
  String get partial => 'Partiel';

  @override
  String get noMeasurementThisDay => 'aucune mesure ce jour-là';

  @override
  String get usualActivity => 'activité normale';

  @override
  String get noReferenceForComparison =>
      'pas encore de référence pour comparer';

  @override
  String incompleteDayNoEvaluation(Object hours) {
    return 'journée incomplète ($hours h de mesures) : pas d’évaluation';
  }

  @override
  String get calmerThanUsualLong => 'plus calme que d’habitude';

  @override
  String get moreActiveThanUsualLong => 'plus actif que d’habitude';

  @override
  String get daysMondayShort => 'lun.';

  @override
  String get daysTuesdayShort => 'mar.';

  @override
  String get daysWednesdayShort => 'mer.';

  @override
  String get daysThursdayShort => 'jeu.';

  @override
  String get daysFridayShort => 'ven.';

  @override
  String get daysSaturdayShort => 'sam.';

  @override
  String get daysSundayShort => 'dim.';

  @override
  String usualStepsTooltip(Object steps) {
    return 'Habituel : $steps pas';
  }

  @override
  String stepCount(Object steps) {
    return '$steps pas';
  }

  @override
  String get historyIncompleteDay => 'Données manquantes';

  @override
  String get messengerTab => 'Messages';

  @override
  String get messengerTitle => 'Messagerie';

  @override
  String get messengerSearch => 'Rechercher une conversation';

  @override
  String get messengerAll => 'Tout';

  @override
  String get messengerPrivate => 'Privés';

  @override
  String get messengerGroups => 'Groupes';

  @override
  String get messengerNewConversation => 'Nouvelle conversation';

  @override
  String get messengerNewDiscussion => 'Nouvelle discussion';

  @override
  String get messengerCreateGroup => 'Créer un groupe';

  @override
  String get messengerChoosePeople => 'Choisir les participants';

  @override
  String get messengerGroupName => 'Nom du groupe';

  @override
  String get messengerMembers => 'participants';

  @override
  String get messengerNoConversations => 'Aucune conversation pour le moment.';

  @override
  String get messengerNoConversationsDescription =>
      'Vos conversations apparaîtront ici.';

  @override
  String get messengerNoSearchResults => 'Aucun résultat trouvé';

  @override
  String get messengerRecentContacts => 'Contacts récents';

  @override
  String get messengerNoUsers => 'Aucun autre utilisateur n’est disponible.';

  @override
  String get messengerLoadingError =>
      'Impossible de charger les conversations.';

  @override
  String get messengerRetry => 'Réessayer';

  @override
  String get messengerMessageHint => 'Écrire un message…';

  @override
  String get messengerSend => 'Envoyer';

  @override
  String get messengerNoMessages => 'Envoyez le premier message.';

  @override
  String get messengerYou => 'Vous';

  @override
  String get messengerCancel => 'Annuler';

  @override
  String get messengerCreate => 'Créer';

  @override
  String get messengerContinue => 'Continuer';

  @override
  String get messengerSelectOne => 'Sélectionnez au moins un utilisateur.';

  @override
  String get messengerGroupNameRequired => 'Saisissez le nom du groupe.';

  @override
  String get messengerAddMembers => 'Ajouter des participants';

  @override
  String get messengerGroupCreated => 'Groupe créé';

  @override
  String get messengerConnectionError =>
      'La messagerie est momentanément indisponible.';

  @override
  String get messengerMessageError => 'Le message n’a pas pu être envoyé.';

  @override
  String get messengerDeleteMessage => 'Supprimer le message';

  @override
  String get messengerDeleteForMe => 'Supprimer pour moi';

  @override
  String get messengerDeleteForEveryone => 'Supprimer pour tout le monde';

  @override
  String get messengerMessageDeleted => 'Ce message a été supprimé.';

  @override
  String get messengerToday => 'Aujourd’hui';

  @override
  String get editAnimalPhoto => 'Modifier la photo';

  @override
  String animalPhotoUpdated(Object id) {
    return 'Photo de $id mise à jour';
  }

  @override
  String get animalPhotoUpdateFailed => 'Impossible d’enregistrer la photo.';

  @override
  String get animalPhotoBackendNeedsUpdate =>
      'Le backend doit être mis à jour pour accepter les photos. Réessayez après son déploiement.';

  @override
  String get animalPhotoSavedOffline =>
      'Photo enregistrée sur cet appareil ; elle sera synchronisée au retour du réseau.';

  @override
  String get healthTab => 'Santé';

  @override
  String get healthTitle => 'Santé des animaux';

  @override
  String get healthSync => 'Synchroniser';

  @override
  String get healthSavedOffline =>
      'Soin enregistré sur cet appareil ; il sera synchronisé au retour du réseau.';

  @override
  String get healthSaved => 'Événement de santé enregistré.';

  @override
  String healthSyncComplete(int count) {
    return '$count élément(s) synchronisé(s).';
  }

  @override
  String get healthSaveError =>
      'Impossible de confirmer l’enregistrement du soin.';

  @override
  String get healthSyncError => 'Échec de la synchronisation.';

  @override
  String get healthNoAnimals => 'Aucun animal suivi.';

  @override
  String get healthOfflineNoAnimals =>
      'Aucun animal n’a encore été téléchargé sur cet appareil. Connectez-vous une première fois pour les consulter hors connexion.';

  @override
  String get healthChooseAnimal => 'Choisir un animal';

  @override
  String get healthOfflineBanner =>
      'Hors connexion : les données en cache sont affichées. Les soins saisis seront synchronisés au retour du réseau.';

  @override
  String healthPendingCount(int count) {
    return '$count élément(s) en attente de synchronisation.';
  }

  @override
  String get healthHistory => 'Historique des soins';

  @override
  String get healthAdd => 'Ajouter';

  @override
  String get healthAddTitle => 'Ajouter un événement de santé';

  @override
  String get healthType => 'Type de soin';

  @override
  String get healthTypeVaccination => 'Vaccination';

  @override
  String get healthTypeTreatment => 'Traitement';

  @override
  String get healthTypeConsultation => 'Consultation vétérinaire';

  @override
  String get healthTypeWeight => 'Pesée';

  @override
  String get healthTypeNote => 'Note';

  @override
  String get healthTitleField => 'Titre';

  @override
  String get healthRequired => 'Ce champ est obligatoire.';

  @override
  String get healthWeightKg => 'Poids (kg)';

  @override
  String get healthWeightInvalid =>
      'Saisissez un poids supérieur à 0 et inférieur ou égal à 1 500 kg.';

  @override
  String get healthDate => 'Date';

  @override
  String get healthAddDueDate => 'Ajouter une échéance (facultatif)';

  @override
  String get healthDueDate => 'Prochaine échéance';

  @override
  String get healthNote => 'Notes (facultatif)';

  @override
  String get healthPendingSync => 'En attente de synchronisation';

  @override
  String get healthEmpty => 'Aucun événement de santé pour cet animal.';

  @override
  String get offlineCacheBanner => 'Données enregistrées sur l’appareil';

  @override
  String get offlineSaveQueued =>
      'Modification enregistrée localement, en attente de synchronisation.';

  @override
  String get animalSaleTab => 'Fiches de vente';

  @override
  String get animalSaleTitle => 'Vente privée d’animaux';

  @override
  String get animalSaleAdd => 'Nouvelle fiche';

  @override
  String get animalSaleFormTitle => 'Fiche confidentielle';

  @override
  String get animalSalePrivacyHint =>
      'Cette fiche reste privée. Seuls les destinataires choisis pourront la consulter.';

  @override
  String get animalSaleEmpty => 'Aucune fiche de vente à afficher.';

  @override
  String get animalSaleError =>
      'Impossible de charger ou d’enregistrer la fiche.';

  @override
  String get animalSaleSaved => 'La fiche privée a été enregistrée.';

  @override
  String get animalSaleId => 'Identifiant de l’animal';

  @override
  String get animalSaleBreed => 'Espèce / race';

  @override
  String get animalSaleAgeSex => 'Âge / sexe';

  @override
  String get animalSalePrice => 'Prix demandé';

  @override
  String get animalSalePriceInvalid => 'Saisissez un prix supérieur à zéro.';

  @override
  String get animalSaleHealth => 'État sanitaire';

  @override
  String get animalSaleNotes => 'Observations';

  @override
  String get animalSaleSavePrivate => 'Enregistrer en privé';

  @override
  String get animalSaleShare => 'Partager avec un utilisateur';

  @override
  String get animalSaleShareTitle => 'Choisir un destinataire';

  @override
  String get animalSaleNoRecipients =>
      'Aucun autre utilisateur disponible dans cette ferme.';

  @override
  String get animalSaleShared =>
      'La fiche a été partagée avec le destinataire choisi.';

  @override
  String get animalSaleSharedWith => 'Destinataires autorisés';

  @override
  String get animalSaleRevokeTitle => 'Retirer l’accès à la fiche ?';

  @override
  String animalSaleRevokeConfirmation(Object name) {
    return 'Retirer l’accès de $name à cette fiche ?';
  }

  @override
  String get animalSaleRevoke => 'Retirer l’accès';

  @override
  String animalSaleSharedBy(Object name) {
    return 'Partagée par $name';
  }

  @override
  String get animalContractCreate => 'Créer un contrat PDF';

  @override
  String get animalContractTitle => 'Contrat de vente d’animaux';

  @override
  String get animalContractSeller => 'Nom du vendeur';

  @override
  String get animalContractBuyer => 'Nom de l’acheteur';

  @override
  String get animalContractAnimals => 'Animal(s) vendu(s)';

  @override
  String get animalContractAnimalsHint =>
      'Saisissez un identifiant par ligne ou séparez-les par des virgules.';

  @override
  String get animalContractDate => 'Date de vente';

  @override
  String get animalContractTime => 'Heure de vente';

  @override
  String get animalContractPlace => 'Lieu de vente';

  @override
  String get animalContractPrice => 'Prix total de la vente';

  @override
  String get animalContractPriceInvalid =>
      'Saisissez un montant supérieur à zéro.';

  @override
  String get animalContractStatement =>
      'Les parties déclarent avoir convenu de la vente des animaux indiqués ci-dessus.';

  @override
  String get animalContractSellerSignature => 'Signature du vendeur';

  @override
  String get animalContractBuyerSignature => 'Signature de l’acheteur';

  @override
  String get animalContractGeneratePdf => 'Générer le PDF';

  @override
  String get animalContractPrintDialogOpened =>
      'Le dialogue d’impression est ouvert. Choisissez « Enregistrer au format PDF » pour enregistrer le contrat.';

  @override
  String get animalContractPdfError =>
      'Impossible d’ouvrir l’enregistrement du PDF.';

  @override
  String get animalContractFormIntro =>
      'Renseignez clairement les parties et les détails de la vente.';

  @override
  String get animalContractPartiesSection => 'Informations des parties';

  @override
  String get animalContractAnimalsSection => 'Animaux vendus';

  @override
  String get animalContractMeetingSection => 'Date, heure et lieu';

  @override
  String get animalContractPdfSubtitle =>
      'Document constatant l’accord entre le vendeur et l’acheteur.';

  @override
  String get animalContractSellerData => 'Données du vendeur';

  @override
  String get animalContractBuyerData => 'Données de l’acheteur';

  @override
  String get animalContractSaleDetails => 'Détails de la vente';

  @override
  String get phoneDirectoryTitle => 'Annuaire téléphonique';

  @override
  String get phoneDirectoryMyNumber => 'Mon numéro';

  @override
  String get phoneDirectoryPrivacyHint =>
      'Les numéros enregistrés sont visibles par les utilisateurs de cette ferme. Vous pouvez modifier ou supprimer le vôtre.';

  @override
  String get phoneDirectoryNumberEdit => 'Modifier mon numéro';

  @override
  String get phoneDirectoryNumberDelete => 'Supprimer mon numéro';

  @override
  String get phoneDirectoryDeleteConfirmation =>
      'Votre numéro sera retiré de l’annuaire de la ferme. Confirmez-vous sa suppression ?';

  @override
  String get phoneDirectoryNoPhone => 'Aucun numéro enregistré pour l’instant.';

  @override
  String get phoneDirectoryNumberSaved => 'Numéro enregistré.';

  @override
  String get phoneDirectoryNumberRemoved => 'Numéro supprimé de l’annuaire.';

  @override
  String get phoneDirectoryUpdateError =>
      'Impossible de mettre à jour le numéro.';

  @override
  String get phoneDirectoryLoadError => 'Impossible de charger l’annuaire.';

  @override
  String get phoneDirectoryContacts => 'Contacts de la ferme';

  @override
  String get phoneDirectorySearch => 'Rechercher un contact...';

  @override
  String get phoneDirectoryEmpty =>
      'Aucun autre utilisateur n’a encore enregistré son numéro.';

  @override
  String get phoneDirectoryCopied => 'Numéro copié.';

  @override
  String get phoneDirectoryCopy => 'Copier le numéro';

  @override
  String get toWatch => 'À surveiller';

  @override
  String get statusAllGrouped => 'Tous les animaux sont regroupés';

  @override
  String get statusAllGroupedDesc =>
      'Aucun animal n’est éloigné du troupeau principal.';

  @override
  String get statusWatch => 'Des animaux sont à surveiller';

  @override
  String statusAwayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# animaux éloignés',
      one: '# animal éloigné',
      zero: 'Aucun animal éloigné',
    );
    return '$_temp0';
  }

  @override
  String get statusAlert => 'Alerte : animaux éloignés';

  @override
  String get totalAnimals => 'Total';

  @override
  String get inHerd => 'Dans le troupeau';

  @override
  String get awayLabel => 'À l’écart';

  @override
  String get fromMainHerd => 'du grand troupeau';

  @override
  String get seeOnMap => 'Voir sur la carte';

  @override
  String get showLess => 'Afficher moins';

  @override
  String showAll(int count) {
    return 'Afficher les $count animaux';
  }

  @override
  String get plusMenuSubtitle => 'Tous vos outils au même endroit';

  @override
  String get plusMenuClose => 'Fermer le menu';

  @override
  String get plusMenuLivestockSection => 'GESTION DE L’ÉLEVAGE';

  @override
  String get plusMenuActivitySection => 'GESTION DE L’ACTIVITÉ';

  @override
  String get plusMenuAccountSection => 'COMPTE';

  @override
  String get plusMenuAdministrationSection => 'ADMINISTRATION';

  @override
  String get plusMenuOtherSection => 'AUTRES OUTILS';

  @override
  String get plusMenuNotificationsDescription => 'Consulter vos alertes';

  @override
  String get plusMenuAnimalsDescription => 'Gérer vos animaux';

  @override
  String get plusMenuHealthDescription => 'Suivi sanitaire';

  @override
  String get plusMenuHistoryDescription => 'Consulter l’activité des animaux';

  @override
  String get plusMenuMessagesDescription => 'Vos conversations';

  @override
  String get plusMenuSettingsDescription => 'Personnaliser l’application';

  @override
  String get plusMenuWorkTimeDescription => 'Suivre les heures travaillées';

  @override
  String get plusMenuSalesDescription => 'Gérer vos ventes';

  @override
  String get plusMenuWorkAdminDescription =>
      'Suivre l’activité des utilisateurs';

  @override
  String get plusMenuProfileDescription => 'Informations du compte';

  @override
  String get plusMenuUsersDescription => 'Gérer les utilisateurs';

  @override
  String get plusMenuFallbackDescription => 'Ouvrir cette fonctionnalité';
}
