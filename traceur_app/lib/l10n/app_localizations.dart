import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('fr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In fr, this message translates to:
  /// **'Traceur GPS'**
  String get appTitle;

  /// No description provided for @homeGreeting.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour !'**
  String get homeGreeting;

  /// No description provided for @homeTab.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get homeTab;

  /// No description provided for @languageFrench.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get languageFrench;

  /// No description provided for @languageArabic.
  ///
  /// In fr, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @settingsLanguage.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get settingsLanguage;

  /// No description provided for @languageSelection.
  ///
  /// In fr, this message translates to:
  /// **'Choisir la langue'**
  String get languageSelection;

  /// No description provided for @identifyCollarTitle.
  ///
  /// In fr, this message translates to:
  /// **'Identifier un collier'**
  String get identifyCollarTitle;

  /// No description provided for @identifyCollarSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Localisez votre collier facilement'**
  String get identifyCollarSubtitle;

  /// No description provided for @identifyCollarBluetoothPending.
  ///
  /// In fr, this message translates to:
  /// **'Bluetooth en attente'**
  String get identifyCollarBluetoothPending;

  /// No description provided for @identifyCollarIntroTitle.
  ///
  /// In fr, this message translates to:
  /// **'Identification Bluetooth'**
  String get identifyCollarIntroTitle;

  /// No description provided for @identifyCollarIntro.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le numéro inscrit sur votre collier pour lancer sa recherche à proximité.'**
  String get identifyCollarIntro;

  /// No description provided for @identifyCollarNumber.
  ///
  /// In fr, this message translates to:
  /// **'Numéro du collier'**
  String get identifyCollarNumber;

  /// No description provided for @identifyCollarExample.
  ///
  /// In fr, this message translates to:
  /// **'Exemple : 50'**
  String get identifyCollarExample;

  /// No description provided for @identifyCollarSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher le collier'**
  String get identifyCollarSearch;

  /// No description provided for @identifyCollarSearchInProgress.
  ///
  /// In fr, this message translates to:
  /// **'Recherche du collier en cours…'**
  String get identifyCollarSearchInProgress;

  /// No description provided for @identifyCollarInvalidNumber.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un numéro de 0 à 999.'**
  String get identifyCollarInvalidNumber;

  /// No description provided for @identifyCollarScanning.
  ///
  /// In fr, this message translates to:
  /// **'Recherche de {name}…'**
  String identifyCollarScanning(Object name);

  /// No description provided for @identifyCollarScanDuration.
  ///
  /// In fr, this message translates to:
  /// **'Le scan peut durer jusqu’à 5 minutes. Approchez-vous des animaux.'**
  String get identifyCollarScanDuration;

  /// No description provided for @identifyCollarDetected.
  ///
  /// In fr, this message translates to:
  /// **'{name} détecté'**
  String identifyCollarDetected(Object name);

  /// No description provided for @identifyCollarVeryClose.
  ///
  /// In fr, this message translates to:
  /// **'Très proche'**
  String get identifyCollarVeryClose;

  /// No description provided for @identifyCollarClose.
  ///
  /// In fr, this message translates to:
  /// **'Proche'**
  String get identifyCollarClose;

  /// No description provided for @identifyCollarFar.
  ///
  /// In fr, this message translates to:
  /// **'Loin'**
  String get identifyCollarFar;

  /// No description provided for @identifyCollarNotDetectedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun collier détecté'**
  String get identifyCollarNotDetectedTitle;

  /// No description provided for @identifyCollarNotDetected.
  ///
  /// In fr, this message translates to:
  /// **'Vérifiez le numéro, rapprochez-vous du collier et secouez-le pour activer le Bluetooth, puis relancez la recherche.'**
  String get identifyCollarNotDetected;

  /// No description provided for @identifyCollarRetry.
  ///
  /// In fr, this message translates to:
  /// **'Relancer le scan'**
  String get identifyCollarRetry;

  /// No description provided for @identifyCollarConfirmAnimal.
  ///
  /// In fr, this message translates to:
  /// **'C’est l’animal correspondant'**
  String get identifyCollarConfirmAnimal;

  /// No description provided for @identifyCollarChooseAnimal.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez l’animal à associer'**
  String get identifyCollarChooseAnimal;

  /// No description provided for @identifyCollarNoAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Aucun animal existant n’est disponible dans la liste.'**
  String get identifyCollarNoAnimals;

  /// No description provided for @identifyCollarAssociationFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’associer le collier.'**
  String get identifyCollarAssociationFailed;

  /// No description provided for @identifyCollarRetryAssociation.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer l’association'**
  String get identifyCollarRetryAssociation;

  /// No description provided for @identifyCollarPermissionDenied.
  ///
  /// In fr, this message translates to:
  /// **'L’autorisation Bluetooth est nécessaire pour rechercher le collier.'**
  String get identifyCollarPermissionDenied;

  /// No description provided for @identifyCollarPermissionSettings.
  ///
  /// In fr, this message translates to:
  /// **'L’autorisation Bluetooth est refusée. Autorisez-la dans les réglages de l’application.'**
  String get identifyCollarPermissionSettings;

  /// No description provided for @identifyCollarOpenSettings.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir les réglages'**
  String get identifyCollarOpenSettings;

  /// No description provided for @identifyCollarSettingsFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’ouvrir les réglages de l’application.'**
  String get identifyCollarSettingsFailed;

  /// No description provided for @identifyCollarBluetoothOff.
  ///
  /// In fr, this message translates to:
  /// **'Le Bluetooth est désactivé.'**
  String get identifyCollarBluetoothOff;

  /// No description provided for @identifyCollarEnableBluetooth.
  ///
  /// In fr, this message translates to:
  /// **'Activer le Bluetooth'**
  String get identifyCollarEnableBluetooth;

  /// No description provided for @identifyCollarBluetoothEnableFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’activer le Bluetooth. Activez-le dans les réglages du téléphone.'**
  String get identifyCollarBluetoothEnableFailed;

  /// No description provided for @identifyCollarScanError.
  ///
  /// In fr, this message translates to:
  /// **'Le scan Bluetooth a échoué.'**
  String get identifyCollarScanError;

  /// No description provided for @identifyCollarUnsupported.
  ///
  /// In fr, this message translates to:
  /// **'Ce téléphone ne prend pas en charge le scan Bluetooth requis.'**
  String get identifyCollarUnsupported;

  /// No description provided for @identifyCollarAssociated.
  ///
  /// In fr, this message translates to:
  /// **'La photo est enregistrée et le collier est associé à l’animal {animalId}.'**
  String identifyCollarAssociated(Object animalId);

  /// No description provided for @manageUsers.
  ///
  /// In fr, this message translates to:
  /// **'Gestion des utilisateurs'**
  String get manageUsers;

  /// No description provided for @usersSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Gérez les utilisateurs de votre application'**
  String get usersSubtitle;

  /// No description provided for @usersTitle.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateurs'**
  String get usersTitle;

  /// No description provided for @usersSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un utilisateur...'**
  String get usersSearch;

  /// No description provided for @usersClientRole.
  ///
  /// In fr, this message translates to:
  /// **'Client'**
  String get usersClientRole;

  /// No description provided for @usersAccessiblePages.
  ///
  /// In fr, this message translates to:
  /// **'Pages accessibles'**
  String get usersAccessiblePages;

  /// No description provided for @usersSelectPage.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez au moins une page accessible.'**
  String get usersSelectPage;

  /// No description provided for @usersNotificationsBackendUnsupported.
  ///
  /// In fr, this message translates to:
  /// **'Le serveur ne prend pas encore en charge la page Notifications. Décochez-la ou mettez le serveur à jour.'**
  String get usersNotificationsBackendUnsupported;

  /// No description provided for @usersBackendRequiresAge.
  ///
  /// In fr, this message translates to:
  /// **'Le backend doit être mis à jour : il exige encore le champ « âge », supprimé du formulaire.'**
  String get usersBackendRequiresAge;

  /// No description provided for @usersAdministrators.
  ///
  /// In fr, this message translates to:
  /// **'Administrateurs'**
  String get usersAdministrators;

  /// No description provided for @usersAdministrator.
  ///
  /// In fr, this message translates to:
  /// **'Administrateur'**
  String get usersAdministrator;

  /// No description provided for @usersAdminRole.
  ///
  /// In fr, this message translates to:
  /// **'Admin'**
  String get usersAdminRole;

  /// No description provided for @usersAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get usersAdd;

  /// No description provided for @usersDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get usersDelete;

  /// No description provided for @usersDeleteTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce compte ?'**
  String get usersDeleteTitle;

  /// No description provided for @usersDeleteMessage.
  ///
  /// In fr, this message translates to:
  /// **'{name} ne pourra plus se connecter.'**
  String usersDeleteMessage(Object name);

  /// No description provided for @usersEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun utilisateur pour le moment.\nAppuyez sur « Ajouter » pour créer le premier.'**
  String get usersEmpty;

  /// No description provided for @usersNoAdministrators.
  ///
  /// In fr, this message translates to:
  /// **'Aucun administrateur.'**
  String get usersNoAdministrators;

  /// No description provided for @usersNoUsers.
  ///
  /// In fr, this message translates to:
  /// **'Aucun utilisateur.'**
  String get usersNoUsers;

  /// No description provided for @usersActions.
  ///
  /// In fr, this message translates to:
  /// **'Actions'**
  String get usersActions;

  /// No description provided for @usersNewUser.
  ///
  /// In fr, this message translates to:
  /// **'Nouvel utilisateur'**
  String get usersNewUser;

  /// No description provided for @usersNewUserSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Créez un accès pour un membre de votre ferme'**
  String get usersNewUserSubtitle;

  /// No description provided for @usersPagesDescription.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez les fonctionnalités auxquelles cet utilisateur pourra accéder.'**
  String get usersPagesDescription;

  /// No description provided for @usersCreateUser.
  ///
  /// In fr, this message translates to:
  /// **'Créer l\'utilisateur'**
  String get usersCreateUser;

  /// No description provided for @usersPermissionGroupTracking.
  ///
  /// In fr, this message translates to:
  /// **'Navigation et suivi'**
  String get usersPermissionGroupTracking;

  /// No description provided for @usersPermissionGroupHerd.
  ///
  /// In fr, this message translates to:
  /// **'Gestion du troupeau'**
  String get usersPermissionGroupHerd;

  /// No description provided for @usersPermissionGroupCommunication.
  ///
  /// In fr, this message translates to:
  /// **'Communication et notifications'**
  String get usersPermissionGroupCommunication;

  /// No description provided for @usersPermissionGroupAssistant.
  ///
  /// In fr, this message translates to:
  /// **'Assistant IA'**
  String get usersPermissionGroupAssistant;

  /// No description provided for @usersPermissionGroupOther.
  ///
  /// In fr, this message translates to:
  /// **'Autres fonctionnalités'**
  String get usersPermissionGroupOther;

  /// No description provided for @usersRole.
  ///
  /// In fr, this message translates to:
  /// **'Rôle'**
  String get usersRole;

  /// No description provided for @usersFirstName.
  ///
  /// In fr, this message translates to:
  /// **'Prénom'**
  String get usersFirstName;

  /// No description provided for @usersLoginNameHint.
  ///
  /// In fr, this message translates to:
  /// **'Nom affiché aux autres utilisateurs'**
  String get usersLoginNameHint;

  /// No description provided for @usersAgeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Âge'**
  String get usersAgeLabel;

  /// No description provided for @usersAge.
  ///
  /// In fr, this message translates to:
  /// **'{age} ans'**
  String usersAge(int age);

  /// No description provided for @usersResidence.
  ///
  /// In fr, this message translates to:
  /// **'Lieu de résidence'**
  String get usersResidence;

  /// No description provided for @usersPhone.
  ///
  /// In fr, this message translates to:
  /// **'Numéro de téléphone'**
  String get usersPhone;

  /// No description provided for @usersCinPassword.
  ///
  /// In fr, this message translates to:
  /// **'CIN (mot de passe)'**
  String get usersCinPassword;

  /// No description provided for @usersCinHint.
  ///
  /// In fr, this message translates to:
  /// **'8 chiffres : il servira de mot de passe'**
  String get usersCinHint;

  /// No description provided for @usersRequiredField.
  ///
  /// In fr, this message translates to:
  /// **'Champ obligatoire.'**
  String get usersRequiredField;

  /// No description provided for @usersAgeRequired.
  ///
  /// In fr, this message translates to:
  /// **'Âge obligatoire.'**
  String get usersAgeRequired;

  /// No description provided for @usersAgeRange.
  ///
  /// In fr, this message translates to:
  /// **'Entre 0 et 120.'**
  String get usersAgeRange;

  /// No description provided for @usersPhoneInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Numéro invalide.'**
  String get usersPhoneInvalid;

  /// No description provided for @usersCinInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Le CIN doit contenir 8 chiffres.'**
  String get usersCinInvalid;

  /// No description provided for @usersFieldTooLong.
  ///
  /// In fr, this message translates to:
  /// **'{field} : maximum {limit} caractères.'**
  String usersFieldTooLong(Object field, int limit);

  /// No description provided for @usersSaving.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement…'**
  String get usersSaving;

  /// No description provided for @profileTitle.
  ///
  /// In fr, this message translates to:
  /// **'Profil propriétaire'**
  String get profileTitle;

  /// No description provided for @profileDescription.
  ///
  /// In fr, this message translates to:
  /// **'Gérez vos informations personnelles et votre sécurité'**
  String get profileDescription;

  /// No description provided for @profileSaveChanges.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer les modifications'**
  String get profileSaveChanges;

  /// No description provided for @profileAccountNumber.
  ///
  /// In fr, this message translates to:
  /// **'Numéro client : {number}'**
  String profileAccountNumber(Object number);

  /// No description provided for @profilePersonalDetails.
  ///
  /// In fr, this message translates to:
  /// **'Informations personnelles'**
  String get profilePersonalDetails;

  /// No description provided for @profileSecurity.
  ///
  /// In fr, this message translates to:
  /// **'Sécurité du compte'**
  String get profileSecurity;

  /// No description provided for @profilePasswordChangeHint.
  ///
  /// In fr, this message translates to:
  /// **'Laissez les champs vides pour conserver le mot de passe actuel.'**
  String get profilePasswordChangeHint;

  /// No description provided for @profileCurrentPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe actuel'**
  String get profileCurrentPassword;

  /// No description provided for @profileNewPassword.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get profileNewPassword;

  /// No description provided for @profileConfirmPassword.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer le nouveau mot de passe'**
  String get profileConfirmPassword;

  /// No description provided for @profileNameInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Le nom doit contenir au moins 2 caractères.'**
  String get profileNameInvalid;

  /// No description provided for @profileCurrentPasswordRequired.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le mot de passe actuel.'**
  String get profileCurrentPasswordRequired;

  /// No description provided for @profileNewPasswordInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Le nouveau mot de passe doit contenir au moins 8 caractères.'**
  String get profileNewPasswordInvalid;

  /// No description provided for @profilePasswordMismatch.
  ///
  /// In fr, this message translates to:
  /// **'Les mots de passe ne correspondent pas.'**
  String get profilePasswordMismatch;

  /// No description provided for @profilePasswordIncorrect.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe actuel est incorrect.'**
  String get profilePasswordIncorrect;

  /// No description provided for @profilePasswordFieldsRequired.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le mot de passe actuel et le nouveau mot de passe.'**
  String get profilePasswordFieldsRequired;

  /// No description provided for @profileDuplicateName.
  ///
  /// In fr, this message translates to:
  /// **'Un compte avec ce nom existe déjà pour ce client.'**
  String get profileDuplicateName;

  /// No description provided for @profileSaved.
  ///
  /// In fr, this message translates to:
  /// **'Profil enregistré.'**
  String get profileSaved;

  /// No description provided for @profilePasswordSaved.
  ///
  /// In fr, this message translates to:
  /// **'Profil et mot de passe enregistrés. Les autres appareils devront se reconnecter.'**
  String get profilePasswordSaved;

  /// No description provided for @profileSaveFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’enregistrer le profil. Vérifiez votre connexion puis réessayez.'**
  String get profileSaveFailed;

  /// No description provided for @profileClientUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Le profil propriétaire est indisponible.'**
  String get profileClientUnavailable;

  /// No description provided for @mapTab.
  ///
  /// In fr, this message translates to:
  /// **'Carte'**
  String get mapTab;

  /// No description provided for @weatherTitle.
  ///
  /// In fr, this message translates to:
  /// **'Météo aujourd’hui'**
  String get weatherTitle;

  /// No description provided for @weatherMenuDescription.
  ///
  /// In fr, this message translates to:
  /// **'Consultez la météo du jour près de vous.'**
  String get weatherMenuDescription;

  /// No description provided for @weatherSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Conditions actuelles et prévisions du jour selon votre position.'**
  String get weatherSubtitle;

  /// No description provided for @weatherEnableDescription.
  ///
  /// In fr, this message translates to:
  /// **'Activez la localisation pour obtenir la météo près de vous.'**
  String get weatherEnableDescription;

  /// No description provided for @weatherLocationDisclosure.
  ///
  /// In fr, this message translates to:
  /// **'Votre position est transmise à Open-Meteo pour récupérer les prévisions. Elle n’est pas enregistrée dans l’application.'**
  String get weatherLocationDisclosure;

  /// No description provided for @weatherEnableGps.
  ///
  /// In fr, this message translates to:
  /// **'Activer la localisation'**
  String get weatherEnableGps;

  /// No description provided for @weatherLoading.
  ///
  /// In fr, this message translates to:
  /// **'Localisation et chargement de la météo…'**
  String get weatherLoading;

  /// No description provided for @weatherGpsDisabled.
  ///
  /// In fr, this message translates to:
  /// **'La localisation du téléphone est désactivée.'**
  String get weatherGpsDisabled;

  /// No description provided for @weatherPermissionDenied.
  ///
  /// In fr, this message translates to:
  /// **'L’autorisation de localisation a été refusée. Vous pouvez réessayer.'**
  String get weatherPermissionDenied;

  /// No description provided for @weatherPermissionBlocked.
  ///
  /// In fr, this message translates to:
  /// **'L’autorisation est bloquée. Autorisez la localisation dans les réglages de l’application.'**
  String get weatherPermissionBlocked;

  /// No description provided for @weatherLocationUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'La position actuelle est indisponible. Vérifiez le signal GPS puis réessayez.'**
  String get weatherLocationUnavailable;

  /// No description provided for @weatherNetworkError.
  ///
  /// In fr, this message translates to:
  /// **'Connexion impossible. Vérifiez votre réseau puis réessayez.'**
  String get weatherNetworkError;

  /// No description provided for @weatherApiError.
  ///
  /// In fr, this message translates to:
  /// **'Le service météo est momentanément indisponible.'**
  String get weatherApiError;

  /// No description provided for @weatherDataError.
  ///
  /// In fr, this message translates to:
  /// **'Les données reçues du service météo sont invalides.'**
  String get weatherDataError;

  /// No description provided for @weatherSettingsError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’ouvrir les réglages de localisation.'**
  String get weatherSettingsError;

  /// No description provided for @weatherOpenGpsSettings.
  ///
  /// In fr, this message translates to:
  /// **'Activer dans les réglages'**
  String get weatherOpenGpsSettings;

  /// No description provided for @weatherOpenAppSettings.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir les réglages de l’application'**
  String get weatherOpenAppSettings;

  /// No description provided for @weatherTryAgain.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get weatherTryAgain;

  /// No description provided for @weatherRefresh.
  ///
  /// In fr, this message translates to:
  /// **'Actualiser'**
  String get weatherRefresh;

  /// No description provided for @weatherUpdatedAt.
  ///
  /// In fr, this message translates to:
  /// **'Mis à jour à {time}'**
  String weatherUpdatedAt(Object time);

  /// No description provided for @weatherFeelsLike.
  ///
  /// In fr, this message translates to:
  /// **'Ressenti {temperature}'**
  String weatherFeelsLike(Object temperature);

  /// No description provided for @weatherHumidity.
  ///
  /// In fr, this message translates to:
  /// **'Humidité'**
  String get weatherHumidity;

  /// No description provided for @weatherWind.
  ///
  /// In fr, this message translates to:
  /// **'Vent'**
  String get weatherWind;

  /// No description provided for @weatherPrecipitation.
  ///
  /// In fr, this message translates to:
  /// **'Précipitations'**
  String get weatherPrecipitation;

  /// No description provided for @weatherDailyRange.
  ///
  /// In fr, this message translates to:
  /// **'Max / min aujourd’hui'**
  String get weatherDailyRange;

  /// No description provided for @weatherClear.
  ///
  /// In fr, this message translates to:
  /// **'Ciel dégagé'**
  String get weatherClear;

  /// No description provided for @weatherPartlyCloudy.
  ///
  /// In fr, this message translates to:
  /// **'Partiellement nuageux'**
  String get weatherPartlyCloudy;

  /// No description provided for @weatherOvercast.
  ///
  /// In fr, this message translates to:
  /// **'Couvert'**
  String get weatherOvercast;

  /// No description provided for @weatherFog.
  ///
  /// In fr, this message translates to:
  /// **'Brouillard'**
  String get weatherFog;

  /// No description provided for @weatherDrizzle.
  ///
  /// In fr, this message translates to:
  /// **'Bruine'**
  String get weatherDrizzle;

  /// No description provided for @weatherRain.
  ///
  /// In fr, this message translates to:
  /// **'Pluie'**
  String get weatherRain;

  /// No description provided for @weatherSnow.
  ///
  /// In fr, this message translates to:
  /// **'Neige'**
  String get weatherSnow;

  /// No description provided for @weatherShowers.
  ///
  /// In fr, this message translates to:
  /// **'Averses'**
  String get weatherShowers;

  /// No description provided for @weatherThunderstorm.
  ///
  /// In fr, this message translates to:
  /// **'Orage'**
  String get weatherThunderstorm;

  /// No description provided for @weatherUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Conditions variables'**
  String get weatherUnknown;

  /// No description provided for @assistantTitle.
  ///
  /// In fr, this message translates to:
  /// **'Assistant de la ferme'**
  String get assistantTitle;

  /// No description provided for @assistantMenuDescription.
  ///
  /// In fr, this message translates to:
  /// **'Posez des questions sur les statistiques de votre ferme.'**
  String get assistantMenuDescription;

  /// No description provided for @assistantWelcome.
  ///
  /// In fr, this message translates to:
  /// **'Je peux répondre à vos questions sur les statistiques de votre ferme, comme le nombre d’animaux par espèce, par type ou par âge.'**
  String get assistantWelcome;

  /// No description provided for @assistantExamplesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Essayez une question'**
  String get assistantExamplesTitle;

  /// No description provided for @assistantExampleAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Combien d’animaux sont enregistrés ?'**
  String get assistantExampleAnimals;

  /// No description provided for @assistantExampleCattle.
  ///
  /// In fr, this message translates to:
  /// **'Combien de vaches ont moins de 2 ans ?'**
  String get assistantExampleCattle;

  /// No description provided for @assistantExampleUsers.
  ///
  /// In fr, this message translates to:
  /// **'Combien d’employés sont enregistrés ?'**
  String get assistantExampleUsers;

  /// No description provided for @assistantPrivacyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Données et confidentialité'**
  String get assistantPrivacyTitle;

  /// No description provided for @assistantPrivacyNotice.
  ///
  /// In fr, this message translates to:
  /// **'Vos derniers messages et les statistiques agrégées de la ferme (sans noms ni identifiants) sont envoyés à Google Gemini. Avec l’offre gratuite, Google peut utiliser ces contenus pour améliorer ses services et des examinateurs peuvent les consulter. N’envoyez aucune donnée personnelle, sensible ou confidentielle. L’application ne conserve pas la conversation.'**
  String get assistantPrivacyNotice;

  /// No description provided for @assistantInputHint.
  ///
  /// In fr, this message translates to:
  /// **'Posez une question sur votre ferme…'**
  String get assistantInputHint;

  /// No description provided for @assistantSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get assistantSend;

  /// No description provided for @assistantThinking.
  ///
  /// In fr, this message translates to:
  /// **'L’assistant prépare sa réponse…'**
  String get assistantThinking;

  /// No description provided for @assistantError.
  ///
  /// In fr, this message translates to:
  /// **'L’assistant est momentanément indisponible. Réessayez.'**
  String get assistantError;

  /// No description provided for @assistantNotConfigured.
  ///
  /// In fr, this message translates to:
  /// **'L’assistant IA n’est pas configuré. L’administrateur doit vérifier la configuration Gemini du serveur.'**
  String get assistantNotConfigured;

  /// No description provided for @assistantInvalidKey.
  ///
  /// In fr, this message translates to:
  /// **'La clé ou la requête Gemini est invalide. L’administrateur doit vérifier la configuration du serveur.'**
  String get assistantInvalidKey;

  /// No description provided for @assistantQuota.
  ///
  /// In fr, this message translates to:
  /// **'Le quota ou la limite de requêtes Gemini est atteint. Réessayez plus tard.'**
  String get assistantQuota;

  /// No description provided for @assistantModelMissing.
  ///
  /// In fr, this message translates to:
  /// **'Le modèle Gemini configuré est introuvable. L’administrateur doit vérifier son nom.'**
  String get assistantModelMissing;

  /// No description provided for @assistantBackendMissing.
  ///
  /// In fr, this message translates to:
  /// **'Le backend ne reconnaît pas encore l’assistant IA. Il doit être mis à jour.'**
  String get assistantBackendMissing;

  /// No description provided for @assistantNetworkError.
  ///
  /// In fr, this message translates to:
  /// **'Connexion impossible. Vérifiez votre réseau puis réessayez.'**
  String get assistantNetworkError;

  /// No description provided for @assistantInvalidResponse.
  ///
  /// In fr, this message translates to:
  /// **'La réponse reçue est invalide. Réessayez.'**
  String get assistantInvalidResponse;

  /// No description provided for @assistantRetry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get assistantRetry;

  /// No description provided for @navigationShow.
  ///
  /// In fr, this message translates to:
  /// **'Afficher la navigation'**
  String get navigationShow;

  /// No description provided for @navigationHide.
  ///
  /// In fr, this message translates to:
  /// **'Masquer la navigation'**
  String get navigationHide;

  /// No description provided for @navigationMore.
  ///
  /// In fr, this message translates to:
  /// **'Plus'**
  String get navigationMore;

  /// No description provided for @herdsTab.
  ///
  /// In fr, this message translates to:
  /// **'Troupeaux'**
  String get herdsTab;

  /// No description provided for @alertsTab.
  ///
  /// In fr, this message translates to:
  /// **'Alertes'**
  String get alertsTab;

  /// No description provided for @animalsTab.
  ///
  /// In fr, this message translates to:
  /// **'Animaux'**
  String get animalsTab;

  /// No description provided for @historyTab.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get historyTab;

  /// No description provided for @workTimeTab.
  ///
  /// In fr, this message translates to:
  /// **'Temps de travail'**
  String get workTimeTab;

  /// No description provided for @workTimeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mon temps de travail'**
  String get workTimeTitle;

  /// No description provided for @workTimeSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Suivez votre activité quotidienne.'**
  String get workTimeSubtitle;

  /// No description provided for @workDay.
  ///
  /// In fr, this message translates to:
  /// **'Journée'**
  String get workDay;

  /// No description provided for @workDayNotStarted.
  ///
  /// In fr, this message translates to:
  /// **'Aucune journée de travail en cours.'**
  String get workDayNotStarted;

  /// No description provided for @workDayActiveSince.
  ///
  /// In fr, this message translates to:
  /// **'Journée commencée à'**
  String get workDayActiveSince;

  /// No description provided for @workStartDay.
  ///
  /// In fr, this message translates to:
  /// **'Débuter ma journée'**
  String get workStartDay;

  /// No description provided for @workFinishDay.
  ///
  /// In fr, this message translates to:
  /// **'Terminer ma journée'**
  String get workFinishDay;

  /// No description provided for @workDayStarted.
  ///
  /// In fr, this message translates to:
  /// **'Journée démarrée.'**
  String get workDayStarted;

  /// No description provided for @workDayFinished.
  ///
  /// In fr, this message translates to:
  /// **'Journée terminée.'**
  String get workDayFinished;

  /// No description provided for @workTasks.
  ///
  /// In fr, this message translates to:
  /// **'Tâches'**
  String get workTasks;

  /// No description provided for @workTaskName.
  ///
  /// In fr, this message translates to:
  /// **'Nom de la tâche'**
  String get workTaskName;

  /// No description provided for @workTaskHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex. : soins aux animaux'**
  String get workTaskHint;

  /// No description provided for @workStartTask.
  ///
  /// In fr, this message translates to:
  /// **'Débuter une tâche'**
  String get workStartTask;

  /// No description provided for @workFinishTask.
  ///
  /// In fr, this message translates to:
  /// **'Terminer la tâche'**
  String get workFinishTask;

  /// No description provided for @workTaskActiveSince.
  ///
  /// In fr, this message translates to:
  /// **'Tâche en cours depuis'**
  String get workTaskActiveSince;

  /// No description provided for @workStartDayFirst.
  ///
  /// In fr, this message translates to:
  /// **'Débutez votre journée pour enregistrer une tâche.'**
  String get workStartDayFirst;

  /// No description provided for @workNoActiveTask.
  ///
  /// In fr, this message translates to:
  /// **'Aucune tâche en cours.'**
  String get workNoActiveTask;

  /// No description provided for @workTasksToday.
  ///
  /// In fr, this message translates to:
  /// **'Tâches enregistrées'**
  String get workTasksToday;

  /// No description provided for @workTaskStarted.
  ///
  /// In fr, this message translates to:
  /// **'Tâche démarrée.'**
  String get workTaskStarted;

  /// No description provided for @workTaskFinished.
  ///
  /// In fr, this message translates to:
  /// **'Tâche terminée.'**
  String get workTaskFinished;

  /// No description provided for @workHours.
  ///
  /// In fr, this message translates to:
  /// **'h'**
  String get workHours;

  /// No description provided for @workMinutes.
  ///
  /// In fr, this message translates to:
  /// **'min'**
  String get workMinutes;

  /// No description provided for @workOffline.
  ///
  /// In fr, this message translates to:
  /// **'Hors connexion : les actions seront synchronisées au retour du réseau.'**
  String get workOffline;

  /// No description provided for @workPending.
  ///
  /// In fr, this message translates to:
  /// **'{count} événement(s) en attente de synchronisation.'**
  String workPending(int count);

  /// No description provided for @workEventSavedOffline.
  ///
  /// In fr, this message translates to:
  /// **'Action enregistrée hors connexion.'**
  String get workEventSavedOffline;

  /// No description provided for @workAdminTitle.
  ///
  /// In fr, this message translates to:
  /// **'Temps de travail des utilisateurs'**
  String get workAdminTitle;

  /// No description provided for @salaryPageTitle.
  ///
  /// In fr, this message translates to:
  /// **'Salaires'**
  String get salaryPageTitle;

  /// No description provided for @salaryPageDescription.
  ///
  /// In fr, this message translates to:
  /// **'Définissez un tarif horaire et consultez les montants calculés selon les heures travaillées.'**
  String get salaryPageDescription;

  /// No description provided for @salarySelectUser.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un utilisateur'**
  String get salarySelectUser;

  /// No description provided for @salaryHourlyRate.
  ///
  /// In fr, this message translates to:
  /// **'Tarif horaire'**
  String get salaryHourlyRate;

  /// No description provided for @salaryHourlyRateHint.
  ///
  /// In fr, this message translates to:
  /// **'Ex. 8,500'**
  String get salaryHourlyRateHint;

  /// No description provided for @salarySaveRate.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le tarif'**
  String get salarySaveRate;

  /// No description provided for @salaryRateSaved.
  ///
  /// In fr, this message translates to:
  /// **'Tarif horaire enregistré.'**
  String get salaryRateSaved;

  /// No description provided for @salaryRateInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un montant valide supérieur à zéro.'**
  String get salaryRateInvalid;

  /// No description provided for @salaryRateNotSet.
  ///
  /// In fr, this message translates to:
  /// **'Aucun tarif horaire n’est défini pour cet utilisateur.'**
  String get salaryRateNotSet;

  /// No description provided for @salaryPeriod.
  ///
  /// In fr, this message translates to:
  /// **'Période du {start} au {end}'**
  String salaryPeriod(Object start, Object end);

  /// No description provided for @salaryTotal.
  ///
  /// In fr, this message translates to:
  /// **'Salaire total estimé'**
  String get salaryTotal;

  /// No description provided for @salaryDaily.
  ///
  /// In fr, this message translates to:
  /// **'Détail par jour'**
  String get salaryDaily;

  /// No description provided for @salaryDailyAmount.
  ///
  /// In fr, this message translates to:
  /// **'Salaire : {amount}'**
  String salaryDailyAmount(Object amount);

  /// No description provided for @salaryNoUsers.
  ///
  /// In fr, this message translates to:
  /// **'Aucun utilisateur disponible pour calculer les salaires.'**
  String get salaryNoUsers;

  /// No description provided for @salaryLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les salaires.'**
  String get salaryLoadError;

  /// No description provided for @workPresenceTitle.
  ///
  /// In fr, this message translates to:
  /// **'Présence des utilisateurs'**
  String get workPresenceTitle;

  /// No description provided for @workPresenceDescription.
  ///
  /// In fr, this message translates to:
  /// **'La présence GPS est vérifiée toutes les 10 minutes uniquement pendant une journée active. Le serveur conserve l’état de présence, pas les coordonnées précises.'**
  String get workPresenceDescription;

  /// No description provided for @workPresenceZoneMissing.
  ///
  /// In fr, this message translates to:
  /// **'Le propriétaire doit définir le centre de la ferme depuis son appareil, sur place.'**
  String get workPresenceZoneMissing;

  /// No description provided for @workPresenceSetZone.
  ///
  /// In fr, this message translates to:
  /// **'Définir le centre depuis ma position'**
  String get workPresenceSetZone;

  /// No description provided for @workPresenceRadius.
  ///
  /// In fr, this message translates to:
  /// **'Rayon de la zone de travail (m)'**
  String get workPresenceRadius;

  /// No description provided for @workPresenceRadiusInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Le rayon doit être compris entre 30 et 5 000 mètres.'**
  String get workPresenceRadiusInvalid;

  /// No description provided for @workPresenceZoneSaved.
  ///
  /// In fr, this message translates to:
  /// **'La zone de travail a été enregistrée.'**
  String get workPresenceZoneSaved;

  /// No description provided for @workPresenceStatusInside.
  ///
  /// In fr, this message translates to:
  /// **'Dans la ferme'**
  String get workPresenceStatusInside;

  /// No description provided for @workPresenceStatusOutside.
  ///
  /// In fr, this message translates to:
  /// **'Hors de la ferme'**
  String get workPresenceStatusOutside;

  /// No description provided for @workPresenceStatusUnverified.
  ///
  /// In fr, this message translates to:
  /// **'Présence non vérifiée'**
  String get workPresenceStatusUnverified;

  /// No description provided for @workPresenceStatusNotWorking.
  ///
  /// In fr, this message translates to:
  /// **'Pas de journée active'**
  String get workPresenceStatusNotWorking;

  /// No description provided for @workPresenceStatusZoneMissing.
  ///
  /// In fr, this message translates to:
  /// **'Zone non configurée'**
  String get workPresenceStatusZoneMissing;

  /// No description provided for @workPresenceStatusLowAccuracy.
  ///
  /// In fr, this message translates to:
  /// **'Précision insuffisante'**
  String get workPresenceStatusLowAccuracy;

  /// No description provided for @workPresenceLastCheck.
  ///
  /// In fr, this message translates to:
  /// **'Dernière vérification'**
  String get workPresenceLastCheck;

  /// No description provided for @workPresenceTask.
  ///
  /// In fr, this message translates to:
  /// **'Tâche déclarée : {task}'**
  String workPresenceTask(String task);

  /// No description provided for @workPresenceNoEmployees.
  ///
  /// In fr, this message translates to:
  /// **'Aucun utilisateur à superviser.'**
  String get workPresenceNoEmployees;

  /// No description provided for @workPresenceRequestAdminDescription.
  ///
  /// In fr, this message translates to:
  /// **'Touchez un utilisateur pour lui envoyer une demande. Sa position sera transmise uniquement après son accord.'**
  String get workPresenceRequestAdminDescription;

  /// No description provided for @workPresenceRequestTitle.
  ///
  /// In fr, this message translates to:
  /// **'Demande de partage de position'**
  String get workPresenceRequestTitle;

  /// No description provided for @workPresenceRequestDescription.
  ///
  /// In fr, this message translates to:
  /// **'Votre administrateur vous demande de partager votre position actuelle. Si vous acceptez, une seule position sera envoyée et visible sur la carte pendant 15 minutes.'**
  String get workPresenceRequestDescription;

  /// No description provided for @workPresenceRequestAccept.
  ///
  /// In fr, this message translates to:
  /// **'Partager ma position'**
  String get workPresenceRequestAccept;

  /// No description provided for @workPresenceRequestDecline.
  ///
  /// In fr, this message translates to:
  /// **'Refuser la demande'**
  String get workPresenceRequestDecline;

  /// No description provided for @workPresenceRequestSent.
  ///
  /// In fr, this message translates to:
  /// **'Votre position a été envoyée à l’administrateur.'**
  String get workPresenceRequestSent;

  /// No description provided for @workPresenceRequestDeclined.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez refusé la demande de position.'**
  String get workPresenceRequestDeclined;

  /// No description provided for @workPresenceRequestSentAdmin.
  ///
  /// In fr, this message translates to:
  /// **'Demande envoyée. La position sera visible après l’accord de l’utilisateur.'**
  String get workPresenceRequestSentAdmin;

  /// No description provided for @workPresenceRequestPending.
  ///
  /// In fr, this message translates to:
  /// **'Demande envoyée : en attente de réponse'**
  String get workPresenceRequestPending;

  /// No description provided for @workPresenceRequestReceived.
  ///
  /// In fr, this message translates to:
  /// **'Position partagée après accord'**
  String get workPresenceRequestReceived;

  /// No description provided for @workPresenceRequestRefused.
  ///
  /// In fr, this message translates to:
  /// **'Demande refusée'**
  String get workPresenceRequestRefused;

  /// No description provided for @workPresenceViewMap.
  ///
  /// In fr, this message translates to:
  /// **'Afficher la position sur la carte'**
  String get workPresenceViewMap;

  /// No description provided for @workPresenceTrackingActive.
  ///
  /// In fr, this message translates to:
  /// **'La vérification GPS est active pendant cette journée de travail.'**
  String get workPresenceTrackingActive;

  /// No description provided for @workPresenceTrackingUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Présence non vérifiée : le suivi GPS n’est pas actif.'**
  String get workPresenceTrackingUnavailable;

  /// No description provided for @workPresenceResumeTracking.
  ///
  /// In fr, this message translates to:
  /// **'Reprendre le suivi GPS'**
  String get workPresenceResumeTracking;

  /// No description provided for @workPresencePermission.
  ///
  /// In fr, this message translates to:
  /// **'Autorisez la localisation pendant l’utilisation de l’application.'**
  String get workPresencePermission;

  /// No description provided for @workPresenceBackgroundPermission.
  ///
  /// In fr, this message translates to:
  /// **'Autorisez la localisation en arrière-plan pour vérifier la présence pendant que l’application est fermée.'**
  String get workPresenceBackgroundPermission;

  /// No description provided for @workPresenceLocationUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Position indisponible. Activez le GPS et réessayez.'**
  String get workPresenceLocationUnavailable;

  /// No description provided for @workPresenceOpenLocationSettings.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir les réglages de localisation'**
  String get workPresenceOpenLocationSettings;

  /// No description provided for @workPresenceLocationImprecise.
  ///
  /// In fr, this message translates to:
  /// **'La position GPS est trop imprécise. Activez la localisation précise et réessayez dans une zone dégagée.'**
  String get workPresenceLocationImprecise;

  /// No description provided for @workPresenceMockLocation.
  ///
  /// In fr, this message translates to:
  /// **'Une position simulée ne peut pas définir la zone de la ferme.'**
  String get workPresenceMockLocation;

  /// No description provided for @workPresenceZoneDescription.
  ///
  /// In fr, this message translates to:
  /// **'Cette zone est distincte de celle des animaux. Seul l’état « dans la ferme / hors de la ferme » est transmis à la supervision.'**
  String get workPresenceZoneDescription;

  /// No description provided for @workPresenceServiceUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Le suivi de présence n’a pas pu démarrer.'**
  String get workPresenceServiceUnavailable;

  /// No description provided for @workPresenceAndroidOnly.
  ///
  /// In fr, this message translates to:
  /// **'Le suivi de présence est actuellement disponible sur Android.'**
  String get workPresenceAndroidOnly;

  /// No description provided for @workStatsPeriod.
  ///
  /// In fr, this message translates to:
  /// **'Durées déclarées sur les 30 derniers jours'**
  String get workStatsPeriod;

  /// No description provided for @workStatsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune activité enregistrée sur cette période.'**
  String get workStatsEmpty;

  /// No description provided for @workStatsError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les statistiques.'**
  String get workStatsError;

  /// No description provided for @workDaysCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} jour(s)'**
  String workDaysCount(int count);

  /// No description provided for @settingsTab.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get settingsTab;

  /// No description provided for @account.
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get account;

  /// No description provided for @toggleBackgroundImage.
  ///
  /// In fr, this message translates to:
  /// **'Atténuer l’image de fond'**
  String get toggleBackgroundImage;

  /// No description provided for @showBackgroundImage.
  ///
  /// In fr, this message translates to:
  /// **'Afficher l’image en couleurs'**
  String get showBackgroundImage;

  /// No description provided for @disconnect.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get disconnect;

  /// No description provided for @login.
  ///
  /// In fr, this message translates to:
  /// **'Connexion'**
  String get login;

  /// No description provided for @register.
  ///
  /// In fr, this message translates to:
  /// **'Inscription'**
  String get register;

  /// No description provided for @start.
  ///
  /// In fr, this message translates to:
  /// **'Commencer'**
  String get start;

  /// No description provided for @authorizedAccess.
  ///
  /// In fr, this message translates to:
  /// **'Accès réservé aux comptes autorisés'**
  String get authorizedAccess;

  /// No description provided for @authConnecting.
  ///
  /// In fr, this message translates to:
  /// **'Connexion au serveur…'**
  String get authConnecting;

  /// No description provided for @authWelcome.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue'**
  String get authWelcome;

  /// No description provided for @authCreateMainAccount.
  ///
  /// In fr, this message translates to:
  /// **'Créer le compte principal'**
  String get authCreateMainAccount;

  /// No description provided for @authFirstAccountDescription.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte n’existe encore. Ce compte sera le client propriétaire de cet espace : il pourra ajouter des utilisateurs et choisir leurs pages accessibles.'**
  String get authFirstAccountDescription;

  /// No description provided for @authLoginDescription.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous pour accéder au suivi de votre troupeau.'**
  String get authLoginDescription;

  /// No description provided for @loginFarmCode.
  ///
  /// In fr, this message translates to:
  /// **'Code de la ferme (8 chiffres)'**
  String get loginFarmCode;

  /// No description provided for @loginLinkFarm.
  ///
  /// In fr, this message translates to:
  /// **'Associer une ferme'**
  String get loginLinkFarm;

  /// No description provided for @loginChangeFarm.
  ///
  /// In fr, this message translates to:
  /// **'Changer de ferme associée'**
  String get loginChangeFarm;

  /// No description provided for @loginLink.
  ///
  /// In fr, this message translates to:
  /// **'Associer'**
  String get loginLink;

  /// No description provided for @authName.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get authName;

  /// No description provided for @authEnterName.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre nom'**
  String get authEnterName;

  /// No description provided for @authNameRequired.
  ///
  /// In fr, this message translates to:
  /// **'Le nom est obligatoire.'**
  String get authNameRequired;

  /// No description provided for @authMinNameLength.
  ///
  /// In fr, this message translates to:
  /// **'Au moins 2 caractères.'**
  String get authMinNameLength;

  /// No description provided for @authPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get authPassword;

  /// No description provided for @authPasswordRequired.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe est obligatoire.'**
  String get authPasswordRequired;

  /// No description provided for @authMinPasswordLength.
  ///
  /// In fr, this message translates to:
  /// **'Au moins 8 caractères.'**
  String get authMinPasswordLength;

  /// No description provided for @authConfirmPassword.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer le mot de passe'**
  String get authConfirmPassword;

  /// No description provided for @authPasswordsMismatch.
  ///
  /// In fr, this message translates to:
  /// **'Les mots de passe diffèrent.'**
  String get authPasswordsMismatch;

  /// No description provided for @authShowPassword.
  ///
  /// In fr, this message translates to:
  /// **'Afficher'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In fr, this message translates to:
  /// **'Masquer'**
  String get authHidePassword;

  /// No description provided for @authCreateAccount.
  ///
  /// In fr, this message translates to:
  /// **'Créer le compte'**
  String get authCreateAccount;

  /// No description provided for @authNetworkError.
  ///
  /// In fr, this message translates to:
  /// **'Connexion impossible. Vérifiez votre réseau puis réessayez.'**
  String get authNetworkError;

  /// No description provided for @authInvalidInformation.
  ///
  /// In fr, this message translates to:
  /// **'Certaines informations sont invalides.'**
  String get authInvalidInformation;

  /// No description provided for @authServerError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur serveur ({statusCode}).'**
  String authServerError(int statusCode);

  /// No description provided for @roleTitle.
  ///
  /// In fr, this message translates to:
  /// **'Le rôle de l\'application'**
  String get roleTitle;

  /// No description provided for @appRoleDescription.
  ///
  /// In fr, this message translates to:
  /// **'Traceur vous permet de localiser vos animaux en temps réel, de surveiller leurs déplacements et d\'être alerté dès qu\'un animal quitte la zone autorisée.'**
  String get appRoleDescription;

  /// No description provided for @trackingByGps.
  ///
  /// In fr, this message translates to:
  /// **'SUIVI DU TROUPEAU PAR GPS'**
  String get trackingByGps;

  /// No description provided for @configuration.
  ///
  /// In fr, this message translates to:
  /// **'CONFIGURATION'**
  String get configuration;

  /// No description provided for @liveLocation.
  ///
  /// In fr, this message translates to:
  /// **'Localisation en direct'**
  String get liveLocation;

  /// No description provided for @liveLocationDescription.
  ///
  /// In fr, this message translates to:
  /// **'Visualisez la position de chaque animal sur la carte, en temps réel.'**
  String get liveLocationDescription;

  /// No description provided for @securityZone.
  ///
  /// In fr, this message translates to:
  /// **'Zone de sécurité'**
  String get securityZone;

  /// No description provided for @securityZoneDescription.
  ///
  /// In fr, this message translates to:
  /// **'Définissez un périmètre autour du pâturage pour garder le troupeau sous contrôle.'**
  String get securityZoneDescription;

  /// No description provided for @instantAlerts.
  ///
  /// In fr, this message translates to:
  /// **'Alertes instantanées'**
  String get instantAlerts;

  /// No description provided for @instantAlertsDescription.
  ///
  /// In fr, this message translates to:
  /// **'Soyez prévenu immédiatement en cas de sortie de zone ou d\'anomalie.'**
  String get instantAlertsDescription;

  /// No description provided for @routeHistory.
  ///
  /// In fr, this message translates to:
  /// **'Historique des trajets'**
  String get routeHistory;

  /// No description provided for @routeHistoryDescription.
  ///
  /// In fr, this message translates to:
  /// **'Consultez les déplacements passés pour mieux comprendre le comportement du troupeau.'**
  String get routeHistoryDescription;

  /// No description provided for @herdMonitoring.
  ///
  /// In fr, this message translates to:
  /// **'Surveillance du troupeau'**
  String get herdMonitoring;

  /// No description provided for @herdMonitoringDescription.
  ///
  /// In fr, this message translates to:
  /// **'Personnalisez les seuils et les alertes selon vos besoins.'**
  String get herdMonitoringDescription;

  /// No description provided for @availableParameters.
  ///
  /// In fr, this message translates to:
  /// **'{count} paramètres disponibles'**
  String availableParameters(Object count);

  /// No description provided for @loadingParameters.
  ///
  /// In fr, this message translates to:
  /// **'Chargement des paramètres…'**
  String get loadingParameters;

  /// No description provided for @loadingImpossible.
  ///
  /// In fr, this message translates to:
  /// **'Chargement impossible'**
  String get loadingImpossible;

  /// No description provided for @retry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get retry;

  /// No description provided for @saveParameters.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer les paramètres'**
  String get saveParameters;

  /// No description provided for @settingsLanguageSection.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get settingsLanguageSection;

  /// No description provided for @languageToggleHint.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez votre langue préférée'**
  String get languageToggleHint;

  /// No description provided for @settingsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Personnalisez votre expérience et le suivi de votre troupeau'**
  String get settingsSubtitle;

  /// No description provided for @settingsAppearanceTitle.
  ///
  /// In fr, this message translates to:
  /// **'Apparence'**
  String get settingsAppearanceTitle;

  /// No description provided for @settingsAppearanceDescription.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez le mode d’affichage de l’application.'**
  String get settingsAppearanceDescription;

  /// No description provided for @settingsThemeLight.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get settingsThemeDark;

  /// No description provided for @settingsThresholdsTitle.
  ///
  /// In fr, this message translates to:
  /// **'SURVEILLANCE ET SEUILS D’ALERTE'**
  String get settingsThresholdsTitle;

  /// No description provided for @distanceAlertSection.
  ///
  /// In fr, this message translates to:
  /// **'Alertes de distance'**
  String get distanceAlertSection;

  /// No description provided for @distanceAlertSectionDescription.
  ///
  /// In fr, this message translates to:
  /// **'Détectez les animaux qui s’éloignent au-delà de la distance définie.'**
  String get distanceAlertSectionDescription;

  /// No description provided for @parameterGroupingDistance.
  ///
  /// In fr, this message translates to:
  /// **'Distance de regroupement'**
  String get parameterGroupingDistance;

  /// No description provided for @parameterGroupingDistanceDescription.
  ///
  /// In fr, this message translates to:
  /// **'Deux animaux plus proches que cette distance sont dans le même groupe.'**
  String get parameterGroupingDistanceDescription;

  /// No description provided for @parameterMaximumDistance.
  ///
  /// In fr, this message translates to:
  /// **'Éloignement maximal'**
  String get parameterMaximumDistance;

  /// No description provided for @parameterMaximumDistanceDescription.
  ///
  /// In fr, this message translates to:
  /// **'Au-delà de cette distance du troupeau, l’animal est considéré comme isolé.'**
  String get parameterMaximumDistanceDescription;

  /// No description provided for @parameterMinimumHerdSize.
  ///
  /// In fr, this message translates to:
  /// **'Taille minimale du troupeau'**
  String get parameterMinimumHerdSize;

  /// No description provided for @parameterMinimumHerdSizeDescription.
  ///
  /// In fr, this message translates to:
  /// **'Nombre minimum d’animaux pour former un troupeau.'**
  String get parameterMinimumHerdSizeDescription;

  /// No description provided for @parameterMaximumSpeed.
  ///
  /// In fr, this message translates to:
  /// **'Vitesse maximale'**
  String get parameterMaximumSpeed;

  /// No description provided for @parameterMaximumSpeedDescription.
  ///
  /// In fr, this message translates to:
  /// **'Au-dessus de cette vitesse, un dépassement est détecté.'**
  String get parameterMaximumSpeedDescription;

  /// No description provided for @parameterImmobilityDuration.
  ///
  /// In fr, this message translates to:
  /// **'Durée d’immobilité'**
  String get parameterImmobilityDuration;

  /// No description provided for @parameterImmobilityDurationDescription.
  ///
  /// In fr, this message translates to:
  /// **'Temps sans déplacement avant de déclencher une alerte.'**
  String get parameterImmobilityDurationDescription;

  /// No description provided for @parameterCollarSignalDelay.
  ///
  /// In fr, this message translates to:
  /// **'Délai sans signal du collier'**
  String get parameterCollarSignalDelay;

  /// No description provided for @parameterCollarSignalDelayDescription.
  ///
  /// In fr, this message translates to:
  /// **'Temps sans nouvelle donnée avant de déclencher une alerte.'**
  String get parameterCollarSignalDelayDescription;

  /// No description provided for @herdGroupingSection.
  ///
  /// In fr, this message translates to:
  /// **'Regroupement du troupeau'**
  String get herdGroupingSection;

  /// No description provided for @herdGroupingSectionDescription.
  ///
  /// In fr, this message translates to:
  /// **'Comment les animaux sont regroupés et suivis.'**
  String get herdGroupingSectionDescription;

  /// No description provided for @speedAndImmobilitySection.
  ///
  /// In fr, this message translates to:
  /// **'Vitesse et immobilité'**
  String get speedAndImmobilitySection;

  /// No description provided for @speedAndImmobilitySectionDescription.
  ///
  /// In fr, this message translates to:
  /// **'Seuils de vitesse et de repos des animaux.'**
  String get speedAndImmobilitySectionDescription;

  /// No description provided for @collarSignalSection.
  ///
  /// In fr, this message translates to:
  /// **'Signal du collier'**
  String get collarSignalSection;

  /// No description provided for @collarSignalSectionDescription.
  ///
  /// In fr, this message translates to:
  /// **'Surveillance du signal envoyé par le collier.'**
  String get collarSignalSectionDescription;

  /// No description provided for @settingsLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les paramètres. Vérifiez votre connexion, puis réessayez.'**
  String get settingsLoadError;

  /// No description provided for @settingsSaveSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Les paramètres ont bien été enregistrés.'**
  String get settingsSaveSuccess;

  /// No description provided for @settingsSaveError.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement impossible. Vérifiez votre connexion puis réessayez.'**
  String get settingsSaveError;

  /// No description provided for @notificationsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsControlCenter.
  ///
  /// In fr, this message translates to:
  /// **'CENTRE DE CONTRÔLE'**
  String get notificationsControlCenter;

  /// No description provided for @notificationsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Restez informé de votre troupeau'**
  String get notificationsSubtitle;

  /// No description provided for @notificationsDescription.
  ///
  /// In fr, this message translates to:
  /// **'Surveillez les alertes de votre troupeau pendant la durée choisie.'**
  String get notificationsDescription;

  /// No description provided for @monitoringDurationLabel.
  ///
  /// In fr, this message translates to:
  /// **'Durée de surveillance'**
  String get monitoringDurationLabel;

  /// No description provided for @monitoringStart.
  ///
  /// In fr, this message translates to:
  /// **'Activer la surveillance'**
  String get monitoringStart;

  /// No description provided for @monitoringStop.
  ///
  /// In fr, this message translates to:
  /// **'Arrêter la surveillance'**
  String get monitoringStop;

  /// No description provided for @monitoringActive.
  ///
  /// In fr, this message translates to:
  /// **'Surveillance active'**
  String get monitoringActive;

  /// No description provided for @monitoringInactive.
  ///
  /// In fr, this message translates to:
  /// **'Surveillance inactive'**
  String get monitoringInactive;

  /// No description provided for @monitoringStatusLoading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement'**
  String get monitoringStatusLoading;

  /// No description provided for @monitoringStatusActive.
  ///
  /// In fr, this message translates to:
  /// **'Active'**
  String get monitoringStatusActive;

  /// No description provided for @monitoringStatusInactive.
  ///
  /// In fr, this message translates to:
  /// **'Inactive'**
  String get monitoringStatusInactive;

  /// No description provided for @monitoringStatusError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur'**
  String get monitoringStatusError;

  /// No description provided for @monitoringRunningDescription.
  ///
  /// In fr, this message translates to:
  /// **'Les alertes sont vérifiées toutes les 30 secondes, pendant la durée choisie. Une connexion Internet est nécessaire.'**
  String get monitoringRunningDescription;

  /// No description provided for @monitoringPermissionDenied.
  ///
  /// In fr, this message translates to:
  /// **'Autorisez les notifications dans Android pour recevoir les alertes.'**
  String get monitoringPermissionDenied;

  /// No description provided for @monitoringOperationError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de modifier la surveillance des alertes.'**
  String get monitoringOperationError;

  /// No description provided for @messagesNotifications.
  ///
  /// In fr, this message translates to:
  /// **'Notifications de messages'**
  String get messagesNotifications;

  /// No description provided for @messagesNotificationsDescription.
  ///
  /// In fr, this message translates to:
  /// **'Recevez une notification à l’arrivée d’un nouveau message, même si l’application est fermée.'**
  String get messagesNotificationsDescription;

  /// No description provided for @messagesNotificationsEnabled.
  ///
  /// In fr, this message translates to:
  /// **'Notifications de messages activées.'**
  String get messagesNotificationsEnabled;

  /// No description provided for @messagesNotificationsDisabled.
  ///
  /// In fr, this message translates to:
  /// **'Notifications de messages désactivées.'**
  String get messagesNotificationsDisabled;

  /// No description provided for @notificationsPermissionRequired.
  ///
  /// In fr, this message translates to:
  /// **'Autorisez les notifications dans les réglages Android pour continuer.'**
  String get notificationsPermissionRequired;

  /// No description provided for @notificationDurationMinutes.
  ///
  /// In fr, this message translates to:
  /// **'{minutes} min'**
  String notificationDurationMinutes(int minutes);

  /// No description provided for @notificationDurationHours.
  ///
  /// In fr, this message translates to:
  /// **'{hours} h'**
  String notificationDurationHours(int hours);

  /// No description provided for @settingsUnexpectedError.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue.'**
  String get settingsUnexpectedError;

  /// No description provided for @settingsServerError.
  ///
  /// In fr, this message translates to:
  /// **'Le serveur a répondu avec le code {statusCode}.'**
  String settingsServerError(int statusCode);

  /// No description provided for @settingsInvalidValue.
  ///
  /// In fr, this message translates to:
  /// **'{label} : saisissez une valeur valide.'**
  String settingsInvalidValue(Object label);

  /// No description provided for @requiredField.
  ///
  /// In fr, this message translates to:
  /// **'Obligatoire.'**
  String get requiredField;

  /// No description provided for @integerRequired.
  ///
  /// In fr, this message translates to:
  /// **'Nombre entier requis.'**
  String get integerRequired;

  /// No description provided for @numberRequired.
  ///
  /// In fr, this message translates to:
  /// **'Nombre requis.'**
  String get numberRequired;

  /// No description provided for @settingsSaving.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement…'**
  String get settingsSaving;

  /// No description provided for @settingsChangesApplied.
  ///
  /// In fr, this message translates to:
  /// **'Les changements sont appliqués après leur enregistrement.'**
  String get settingsChangesApplied;

  /// No description provided for @languageFrenchOption.
  ///
  /// In fr, this message translates to:
  /// **'Français'**
  String get languageFrenchOption;

  /// No description provided for @languageArabicOption.
  ///
  /// In fr, this message translates to:
  /// **'العربية'**
  String get languageArabicOption;

  /// No description provided for @close.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get close;

  /// No description provided for @countAlerts.
  ///
  /// In fr, this message translates to:
  /// **'{count} en alerte'**
  String countAlerts(Object count);

  /// No description provided for @searchAnimalsAndCoordinates.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un animal ou des coordonnées'**
  String get searchAnimalsAndCoordinates;

  /// No description provided for @zoneLabel.
  ///
  /// In fr, this message translates to:
  /// **'Zone : {name}'**
  String zoneLabel(Object name);

  /// No description provided for @unknownZone.
  ///
  /// In fr, this message translates to:
  /// **'pâturage'**
  String get unknownZone;

  /// No description provided for @positionLive.
  ///
  /// In fr, this message translates to:
  /// **'Position en direct'**
  String get positionLive;

  /// No description provided for @collarNoSignal.
  ///
  /// In fr, this message translates to:
  /// **'Collier sans signal'**
  String get collarNoSignal;

  /// No description provided for @alertActive.
  ///
  /// In fr, this message translates to:
  /// **'Alerte active'**
  String get alertActive;

  /// No description provided for @largestGroupTitle.
  ///
  /// In fr, this message translates to:
  /// **'Le plus grand groupe'**
  String get largestGroupTitle;

  /// No description provided for @herdGroupLabel.
  ///
  /// In fr, this message translates to:
  /// **'Grand troupeau'**
  String get herdGroupLabel;

  /// No description provided for @smallHerdLabel.
  ///
  /// In fr, this message translates to:
  /// **'Petit troupeau {number}'**
  String smallHerdLabel(Object number);

  /// No description provided for @isolatedCow.
  ///
  /// In fr, this message translates to:
  /// **'Vache isolée · {id}'**
  String isolatedCow(Object id);

  /// No description provided for @settingsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get settingsTitle;

  /// No description provided for @languageSection.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get languageSection;

  /// No description provided for @save.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// No description provided for @countAnimals.
  ///
  /// In fr, this message translates to:
  /// **'{count} animaux'**
  String countAnimals(Object count);

  /// No description provided for @onlineStatus.
  ///
  /// In fr, this message translates to:
  /// **'En ligne'**
  String get onlineStatus;

  /// No description provided for @offlineStatus.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne'**
  String get offlineStatus;

  /// No description provided for @alertsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Alertes'**
  String get alertsTitle;

  /// No description provided for @alertsMonitoring.
  ///
  /// In fr, this message translates to:
  /// **'Surveillance du troupeau'**
  String get alertsMonitoring;

  /// No description provided for @alertsToHandle.
  ///
  /// In fr, this message translates to:
  /// **'Alertes à traiter'**
  String get alertsToHandle;

  /// No description provided for @alertsToHandleMessage.
  ///
  /// In fr, this message translates to:
  /// **'Les alertes se mettent à jour en direct.'**
  String get alertsToHandleMessage;

  /// No description provided for @active.
  ///
  /// In fr, this message translates to:
  /// **'Actif'**
  String get active;

  /// No description provided for @information.
  ///
  /// In fr, this message translates to:
  /// **'Information'**
  String get information;

  /// No description provided for @alertSection.
  ///
  /// In fr, this message translates to:
  /// **'Alertes'**
  String get alertSection;

  /// No description provided for @infoSection.
  ///
  /// In fr, this message translates to:
  /// **'Information'**
  String get infoSection;

  /// No description provided for @noAlertsActive.
  ///
  /// In fr, this message translates to:
  /// **'Aucune alerte active'**
  String get noAlertsActive;

  /// No description provided for @noAlertsMessage.
  ///
  /// In fr, this message translates to:
  /// **'Votre troupeau est sous surveillance. Les nouvelles alertes apparaîtront ici.'**
  String get noAlertsMessage;

  /// No description provided for @connectionInterrupted.
  ///
  /// In fr, this message translates to:
  /// **'Connexion interrompue'**
  String get connectionInterrupted;

  /// No description provided for @connectionInterruptedMessage.
  ///
  /// In fr, this message translates to:
  /// **'La connexion est interrompue. Les alertes apparaîtront lorsque la connexion sera rétablie.'**
  String get connectionInterruptedMessage;

  /// No description provided for @animalLeftHerd.
  ///
  /// In fr, this message translates to:
  /// **'Cet animal s\'est éloigné du reste du troupeau'**
  String get animalLeftHerd;

  /// No description provided for @animalOutsidePasture.
  ///
  /// In fr, this message translates to:
  /// **'Cet animal est sorti du pâturage'**
  String get animalOutsidePasture;

  /// No description provided for @animalAtDistanceFromLimit.
  ///
  /// In fr, this message translates to:
  /// **'Il se trouve à {distance} m de la limite.'**
  String animalAtDistanceFromLimit(Object distance);

  /// No description provided for @animalInactive.
  ///
  /// In fr, this message translates to:
  /// **'Cet animal n\'a presque pas bougé depuis longtemps. Vérifiez qu\'il n\'est pas blessé ou malade.'**
  String get animalInactive;

  /// No description provided for @abnormalMovement.
  ///
  /// In fr, this message translates to:
  /// **'Cet animal se déplace plus vite ou plus loin que d\'habitude.'**
  String get abnormalMovement;

  /// No description provided for @collarSilent.
  ///
  /// In fr, this message translates to:
  /// **'Le collier n\'envoie plus de signal. Vérifiez la batterie ou la couverture réseau.'**
  String get collarSilent;

  /// No description provided for @abnormalBehavior.
  ///
  /// In fr, this message translates to:
  /// **'Le comportement de cet animal a changé par rapport à ses habitudes.'**
  String get abnormalBehavior;

  /// No description provided for @noDetailProvided.
  ///
  /// In fr, this message translates to:
  /// **'Aucun détail fourni.'**
  String get noDetailProvided;

  /// No description provided for @dateUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Date non disponible'**
  String get dateUnavailable;

  /// No description provided for @lstmPageTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mouvements inhabituels du troupeau'**
  String get lstmPageTitle;

  /// No description provided for @lstmPageSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Surveillance automatique du troupeau'**
  String get lstmPageSubtitle;

  /// No description provided for @lstmEventTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mouvement inhabituel du troupeau'**
  String get lstmEventTitle;

  /// No description provided for @lstmExpectedPosition.
  ///
  /// In fr, this message translates to:
  /// **'Position attendue'**
  String get lstmExpectedPosition;

  /// No description provided for @lstmActualPosition.
  ///
  /// In fr, this message translates to:
  /// **'Position réelle'**
  String get lstmActualPosition;

  /// No description provided for @lstmDistanceLabel.
  ///
  /// In fr, this message translates to:
  /// **'Écart : {distance}'**
  String lstmDistanceLabel(Object distance);

  /// No description provided for @lstmMeters.
  ///
  /// In fr, this message translates to:
  /// **'{distance} m'**
  String lstmMeters(int distance);

  /// No description provided for @lstmKilometers.
  ///
  /// In fr, this message translates to:
  /// **'{distance} km'**
  String lstmKilometers(Object distance);

  /// No description provided for @lstmMovementDescription.
  ///
  /// In fr, this message translates to:
  /// **'D’après les déplacements habituels du troupeau, son centre devait se trouver au point bleu. Il est détecté au point rouge, à environ {distance}.'**
  String lstmMovementDescription(Object distance);

  /// No description provided for @lstmAdviceStrong.
  ///
  /// In fr, this message translates to:
  /// **'Ce déplacement du troupeau est très inhabituel : nous vous conseillons de vérifier sa situation.'**
  String get lstmAdviceStrong;

  /// No description provided for @lstmAdviceMarked.
  ///
  /// In fr, this message translates to:
  /// **'Ce déplacement du troupeau est inhabituel : une vérification est conseillée.'**
  String get lstmAdviceMarked;

  /// No description provided for @lstmAdviceModerate.
  ///
  /// In fr, this message translates to:
  /// **'Ce déplacement du troupeau est un peu inhabituel : à surveiller.'**
  String get lstmAdviceModerate;

  /// No description provided for @lstmLegacyPositionUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Les positions de cette ancienne alerte ne sont pas disponibles. Les prochaines alertes afficheront la carte.'**
  String get lstmLegacyPositionUnavailable;

  /// No description provided for @lstmTodayAt.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui à {time}'**
  String lstmTodayAt(Object time);

  /// No description provided for @lstmYesterdayAt.
  ///
  /// In fr, this message translates to:
  /// **'Hier à {time}'**
  String lstmYesterdayAt(Object time);

  /// No description provided for @lstmDateAt.
  ///
  /// In fr, this message translates to:
  /// **'{day}/{month}/{year} à {time}'**
  String lstmDateAt(Object day, Object month, int year, Object time);

  /// No description provided for @lstmLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les données. Vérifiez la connexion puis réessayez.'**
  String get lstmLoadError;

  /// No description provided for @lstmNoEvents.
  ///
  /// In fr, this message translates to:
  /// **'Aucun mouvement inhabituel du troupeau'**
  String get lstmNoEvents;

  /// No description provided for @lstmNoEventsMessage.
  ///
  /// In fr, this message translates to:
  /// **'Le troupeau semble se déplacer normalement. Les nouvelles alertes apparaîtront ici.'**
  String get lstmNoEventsMessage;

  /// No description provided for @startedAt.
  ///
  /// In fr, this message translates to:
  /// **'Début ·'**
  String get startedAt;

  /// No description provided for @viewActivityHistory.
  ///
  /// In fr, this message translates to:
  /// **'Voir l\'historique d\'activité'**
  String get viewActivityHistory;

  /// No description provided for @animalNotIdentified.
  ///
  /// In fr, this message translates to:
  /// **'Animal non identifié'**
  String get animalNotIdentified;

  /// No description provided for @unknownAlert.
  ///
  /// In fr, this message translates to:
  /// **'Alerte'**
  String get unknownAlert;

  /// No description provided for @animalSeparatedFromGroup.
  ///
  /// In fr, this message translates to:
  /// **'animal est actuellement séparé du groupe'**
  String get animalSeparatedFromGroup;

  /// No description provided for @animalsSeparatedFromGroup.
  ///
  /// In fr, this message translates to:
  /// **'animaux sont actuellement séparés du groupe'**
  String get animalsSeparatedFromGroup;

  /// No description provided for @alertTypeOutOfZone.
  ///
  /// In fr, this message translates to:
  /// **'Animal éloigné du troupeau'**
  String get alertTypeOutOfZone;

  /// No description provided for @alertTypeOutsidePasture.
  ///
  /// In fr, this message translates to:
  /// **'Animal sorti du pâturage'**
  String get alertTypeOutsidePasture;

  /// No description provided for @alertTypeInactive.
  ///
  /// In fr, this message translates to:
  /// **'Animal immobile depuis longtemps'**
  String get alertTypeInactive;

  /// No description provided for @alertTypeUnusualMovement.
  ///
  /// In fr, this message translates to:
  /// **'Déplacement anormal'**
  String get alertTypeUnusualMovement;

  /// No description provided for @alertTypeCollarSilent.
  ///
  /// In fr, this message translates to:
  /// **'Collier sans signal'**
  String get alertTypeCollarSilent;

  /// No description provided for @alertTypeUnusualBehavior.
  ///
  /// In fr, this message translates to:
  /// **'Comportement inhabituel'**
  String get alertTypeUnusualBehavior;

  /// No description provided for @herdOverviewTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vue d’ensemble des groupes'**
  String get herdOverviewTitle;

  /// No description provided for @herdManagementSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Gestion intelligente de vos animaux'**
  String get herdManagementSubtitle;

  /// No description provided for @herdConnectionActive.
  ///
  /// In fr, this message translates to:
  /// **'Suivi connecté'**
  String get herdConnectionActive;

  /// No description provided for @herdConnectionOffline.
  ///
  /// In fr, this message translates to:
  /// **'Hors connexion'**
  String get herdConnectionOffline;

  /// No description provided for @herdActiveAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Animaux actifs'**
  String get herdActiveAnimals;

  /// No description provided for @herdGroupsToWatch.
  ///
  /// In fr, this message translates to:
  /// **'Groupes à surveiller'**
  String get herdGroupsToWatch;

  /// No description provided for @herdAtRisk.
  ///
  /// In fr, this message translates to:
  /// **'À risque'**
  String get herdAtRisk;

  /// No description provided for @herdNoGroupsToWatch.
  ///
  /// In fr, this message translates to:
  /// **'Aucun groupe n’a dépassé le seuil de distance.'**
  String get herdNoGroupsToWatch;

  /// No description provided for @herdViewAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Voir les animaux'**
  String get herdViewAnimals;

  /// No description provided for @waitingForData.
  ///
  /// In fr, this message translates to:
  /// **'En attente des données'**
  String get waitingForData;

  /// No description provided for @groupsWillAppearHere.
  ///
  /// In fr, this message translates to:
  /// **'Les groupes apparaîtront ici dès réception des premières données.'**
  String get groupsWillAppearHere;

  /// No description provided for @herdDataIncomplete.
  ///
  /// In fr, this message translates to:
  /// **'Données de troupeau incomplètes'**
  String get herdDataIncomplete;

  /// No description provided for @grandHerdNotYetDisplayed.
  ///
  /// In fr, this message translates to:
  /// **'Le grand troupeau ne peut pas encore être affiché. Vérifiez les données reçues.'**
  String get grandHerdNotYetDisplayed;

  /// No description provided for @noHerdDetected.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de troupeau détecté'**
  String get noHerdDetected;

  /// No description provided for @groupAppearsWhenEnoughAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Un groupe apparaîtra lorsqu’il y aura suffisamment d’animaux actifs.'**
  String get groupAppearsWhenEnoughAnimals;

  /// No description provided for @zoomIn.
  ///
  /// In fr, this message translates to:
  /// **'Zoom avant'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In fr, this message translates to:
  /// **'Zoom arrière'**
  String get zoomOut;

  /// No description provided for @centerPasture.
  ///
  /// In fr, this message translates to:
  /// **'Centrer sur la zone de pâturage'**
  String get centerPasture;

  /// No description provided for @centerAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Centrer sur les animaux'**
  String get centerAnimals;

  /// No description provided for @waitingForFirstPositions.
  ///
  /// In fr, this message translates to:
  /// **'En attente des premières positions…'**
  String get waitingForFirstPositions;

  /// No description provided for @trackingConnectionInterrupted.
  ///
  /// In fr, this message translates to:
  /// **'Connexion au suivi interrompue'**
  String get trackingConnectionInterrupted;

  /// No description provided for @noPositionsAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Aucune position disponible pour le moment'**
  String get noPositionsAvailable;

  /// No description provided for @noPastureRecorded.
  ///
  /// In fr, this message translates to:
  /// **'Aucune zone de pâturage enregistrée'**
  String get noPastureRecorded;

  /// No description provided for @noAnimalMatches.
  ///
  /// In fr, this message translates to:
  /// **'Aucun animal ne correspond à « {query} »'**
  String noAnimalMatches(Object query);

  /// No description provided for @enterCoordinatesFormat.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez les coordonnées sous la forme 36.80, 10.18'**
  String get enterCoordinatesFormat;

  /// No description provided for @invalidCoordinatesExample.
  ///
  /// In fr, this message translates to:
  /// **'Coordonnées invalides. Exemple : 36.80, 10.18'**
  String get invalidCoordinatesExample;

  /// No description provided for @pastureName.
  ///
  /// In fr, this message translates to:
  /// **'Pâturage'**
  String get pastureName;

  /// No description provided for @mainPastureName.
  ///
  /// In fr, this message translates to:
  /// **'Pâturage principal'**
  String get mainPastureName;

  /// No description provided for @automaticModeLabel.
  ///
  /// In fr, this message translates to:
  /// **'auto'**
  String get automaticModeLabel;

  /// No description provided for @noGroupsDetected.
  ///
  /// In fr, this message translates to:
  /// **'aucun groupe détecté'**
  String get noGroupsDetected;

  /// No description provided for @groupCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{aucun groupe} one{{count} groupe} other{{count} groupes}}'**
  String groupCount(int count);

  /// No description provided for @detectedGroups.
  ///
  /// In fr, this message translates to:
  /// **'GROUPES DÉTECTÉS'**
  String get detectedGroups;

  /// No description provided for @liveTrackedAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Animaux suivis en direct'**
  String get liveTrackedAnimals;

  /// No description provided for @animalInAlert.
  ///
  /// In fr, this message translates to:
  /// **'Animal en alerte'**
  String get animalInAlert;

  /// No description provided for @alertSuffix.
  ///
  /// In fr, this message translates to:
  /// **'alerte'**
  String get alertSuffix;

  /// No description provided for @pastureZone.
  ///
  /// In fr, this message translates to:
  /// **'Zone de pâturage'**
  String get pastureZone;

  /// No description provided for @distanceToMainHerd.
  ///
  /// In fr, this message translates to:
  /// **'Trait : distance au grand troupeau'**
  String get distanceToMainHerd;

  /// No description provided for @animalsInGroup.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 animal} one{1 animal} other{{count} animaux}}'**
  String animalsInGroup(int count);

  /// No description provided for @animalsOutsideZone.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{# animal hors de la zone : {ids}} other{# animaux hors de la zone : {ids}}}'**
  String animalsOutsideZone(int count, Object ids);

  /// No description provided for @openStreetMapAttribution.
  ///
  /// In fr, this message translates to:
  /// **'© les contributeurs d’OpenStreetMap'**
  String get openStreetMapAttribution;

  /// No description provided for @herdTracking.
  ///
  /// In fr, this message translates to:
  /// **'SUIVI DU TROUPEAU'**
  String get herdTracking;

  /// No description provided for @currentComposition.
  ///
  /// In fr, this message translates to:
  /// **'Composition actuelle'**
  String get currentComposition;

  /// No description provided for @herdCompositionDescription.
  ///
  /// In fr, this message translates to:
  /// **'Retrouvez les groupes et les animaux isolés.'**
  String get herdCompositionDescription;

  /// No description provided for @isolatedGroups.
  ///
  /// In fr, this message translates to:
  /// **'Groupes isolés'**
  String get isolatedGroups;

  /// No description provided for @animalsAlone.
  ///
  /// In fr, this message translates to:
  /// **'Animaux seuls'**
  String get animalsAlone;

  /// No description provided for @animalsInGroupLabel.
  ///
  /// In fr, this message translates to:
  /// **'Animaux dans le groupe'**
  String get animalsInGroupLabel;

  /// No description provided for @otherGroups.
  ///
  /// In fr, this message translates to:
  /// **'Autres groupes'**
  String get otherGroups;

  /// No description provided for @noOtherGroups.
  ///
  /// In fr, this message translates to:
  /// **'Aucun autre groupe détecté pour le moment.'**
  String get noOtherGroups;

  /// No description provided for @isolatedAnimal.
  ///
  /// In fr, this message translates to:
  /// **'Animal isolé'**
  String get isolatedAnimal;

  /// No description provided for @smallHerd.
  ///
  /// In fr, this message translates to:
  /// **'Petit troupeau'**
  String get smallHerd;

  /// No description provided for @distanceUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Distance indisponible'**
  String get distanceUnavailable;

  /// No description provided for @distanceFromMainHerd.
  ///
  /// In fr, this message translates to:
  /// **'À {distance} m du grand troupeau'**
  String distanceFromMainHerd(Object distance);

  /// No description provided for @thresholdExceeded.
  ///
  /// In fr, this message translates to:
  /// **'Seuil dépassé'**
  String get thresholdExceeded;

  /// No description provided for @belowThreshold.
  ///
  /// In fr, this message translates to:
  /// **'Sous le seuil'**
  String get belowThreshold;

  /// No description provided for @animalIdsUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Identifiants des animaux indisponibles.'**
  String get animalIdsUnavailable;

  /// No description provided for @myHerd.
  ///
  /// In fr, this message translates to:
  /// **'Mon troupeau'**
  String get myHerd;

  /// No description provided for @animalTrackingPageTitle.
  ///
  /// In fr, this message translates to:
  /// **'Suivi des animaux'**
  String get animalTrackingPageTitle;

  /// No description provided for @animalTrackingPageSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Consultez et gérez vos animaux'**
  String get animalTrackingPageSubtitle;

  /// No description provided for @animalListTitle.
  ///
  /// In fr, this message translates to:
  /// **'Liste des animaux'**
  String get animalListTitle;

  /// No description provided for @filterAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer les animaux'**
  String get filterAnimals;

  /// No description provided for @allAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get allAnimals;

  /// No description provided for @animalTrackingLive.
  ///
  /// In fr, this message translates to:
  /// **'Suivi des animaux en direct'**
  String get animalTrackingLive;

  /// No description provided for @trackedAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Animaux suivis'**
  String get trackedAnimals;

  /// No description provided for @searchAnimalsGroupsTypes.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un animal, un groupe ou un type'**
  String get searchAnimalsGroupsTypes;

  /// No description provided for @clearSearch.
  ///
  /// In fr, this message translates to:
  /// **'Effacer la recherche'**
  String get clearSearch;

  /// No description provided for @cardsView.
  ///
  /// In fr, this message translates to:
  /// **'Cartes'**
  String get cardsView;

  /// No description provided for @tableView.
  ///
  /// In fr, this message translates to:
  /// **'Tableau'**
  String get tableView;

  /// No description provided for @animalsHeading.
  ///
  /// In fr, this message translates to:
  /// **'ANIMAUX'**
  String get animalsHeading;

  /// No description provided for @resultCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} résultat} other{{count} résultats}}'**
  String resultCount(int count);

  /// No description provided for @identifier.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant'**
  String get identifier;

  /// No description provided for @group.
  ///
  /// In fr, this message translates to:
  /// **'Groupe'**
  String get group;

  /// No description provided for @type.
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @sex.
  ///
  /// In fr, this message translates to:
  /// **'Sexe'**
  String get sex;

  /// No description provided for @age.
  ///
  /// In fr, this message translates to:
  /// **'Âge'**
  String get age;

  /// No description provided for @weight.
  ///
  /// In fr, this message translates to:
  /// **'Poids'**
  String get weight;

  /// No description provided for @gps.
  ///
  /// In fr, this message translates to:
  /// **'GPS'**
  String get gps;

  /// No description provided for @lastMeasurement.
  ///
  /// In fr, this message translates to:
  /// **'Dernière mesure'**
  String get lastMeasurement;

  /// No description provided for @action.
  ///
  /// In fr, this message translates to:
  /// **'Action'**
  String get action;

  /// No description provided for @edit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get edit;

  /// No description provided for @editInformation.
  ///
  /// In fr, this message translates to:
  /// **'Modifier les informations'**
  String get editInformation;

  /// No description provided for @unknownGroup.
  ///
  /// In fr, this message translates to:
  /// **'Groupe inconnu'**
  String get unknownGroup;

  /// No description provided for @addAnimalDetails.
  ///
  /// In fr, this message translates to:
  /// **'Compléter les informations'**
  String get addAnimalDetails;

  /// No description provided for @animalInfoSaved.
  ///
  /// In fr, this message translates to:
  /// **'Informations de {id} enregistrées'**
  String animalInfoSaved(Object id);

  /// No description provided for @animalInfoUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Informations des animaux indisponibles.'**
  String get animalInfoUnavailable;

  /// No description provided for @now.
  ///
  /// In fr, this message translates to:
  /// **'À l’instant'**
  String get now;

  /// No description provided for @timeAgo.
  ///
  /// In fr, this message translates to:
  /// **'Il y a {count} {unit}'**
  String timeAgo(Object count, Object unit);

  /// No description provided for @secondsShort.
  ///
  /// In fr, this message translates to:
  /// **'s'**
  String get secondsShort;

  /// No description provided for @minutesShort.
  ///
  /// In fr, this message translates to:
  /// **'min'**
  String get minutesShort;

  /// No description provided for @hoursShort.
  ///
  /// In fr, this message translates to:
  /// **'h'**
  String get hoursShort;

  /// No description provided for @daysShort.
  ///
  /// In fr, this message translates to:
  /// **'j'**
  String get daysShort;

  /// No description provided for @gpsUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'GPS indisponible'**
  String get gpsUnavailable;

  /// No description provided for @animalFeatures.
  ///
  /// In fr, this message translates to:
  /// **'Caractéristiques de l’animal'**
  String get animalFeatures;

  /// No description provided for @typeAndBreed.
  ///
  /// In fr, this message translates to:
  /// **'Type / race'**
  String get typeAndBreed;

  /// No description provided for @currentValue.
  ///
  /// In fr, this message translates to:
  /// **'Valeur actuelle'**
  String get currentValue;

  /// No description provided for @female.
  ///
  /// In fr, this message translates to:
  /// **'Femelle'**
  String get female;

  /// No description provided for @male.
  ///
  /// In fr, this message translates to:
  /// **'Mâle'**
  String get male;

  /// No description provided for @yearsUnit.
  ///
  /// In fr, this message translates to:
  /// **'ans'**
  String get yearsUnit;

  /// No description provided for @monthsUnit.
  ///
  /// In fr, this message translates to:
  /// **'mois'**
  String get monthsUnit;

  /// No description provided for @ageYears.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} an} other{{count} ans}}'**
  String ageYears(int count);

  /// No description provided for @ageMonths.
  ///
  /// In fr, this message translates to:
  /// **'{count} mois'**
  String ageMonths(Object count);

  /// No description provided for @invalidNumber.
  ///
  /// In fr, this message translates to:
  /// **'Nombre invalide'**
  String get invalidNumber;

  /// No description provided for @ageRangeError.
  ///
  /// In fr, this message translates to:
  /// **'Entre 0 et 480 mois'**
  String get ageRangeError;

  /// No description provided for @weightRangeError.
  ///
  /// In fr, this message translates to:
  /// **'Entre 1 et 1500 kg'**
  String get weightRangeError;

  /// No description provided for @saveFailed.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrement impossible.'**
  String get saveFailed;

  /// No description provided for @waitingPositions.
  ///
  /// In fr, this message translates to:
  /// **'En attente des positions…'**
  String get waitingPositions;

  /// No description provided for @trackingOffline.
  ///
  /// In fr, this message translates to:
  /// **'Suivi hors ligne'**
  String get trackingOffline;

  /// No description provided for @noAnimalFound.
  ///
  /// In fr, this message translates to:
  /// **'Aucun animal trouvé'**
  String get noAnimalFound;

  /// No description provided for @animalsAppearOnGps.
  ///
  /// In fr, this message translates to:
  /// **'Les animaux apparaîtront ici dès la prochaine mise à jour GPS.'**
  String get animalsAppearOnGps;

  /// No description provided for @connectionInterruptedAnimals.
  ///
  /// In fr, this message translates to:
  /// **'La connexion est interrompue. Les positions réapparaîtront à la reconnexion.'**
  String get connectionInterruptedAnimals;

  /// No description provided for @tryDifferentSearch.
  ///
  /// In fr, this message translates to:
  /// **'Essayez un autre identifiant, groupe ou type.'**
  String get tryDifferentSearch;

  /// No description provided for @resetSearch.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser la recherche'**
  String get resetSearch;

  /// No description provided for @speciesCattle.
  ///
  /// In fr, this message translates to:
  /// **'Vaches'**
  String get speciesCattle;

  /// No description provided for @speciesSheep.
  ///
  /// In fr, this message translates to:
  /// **'Moutons'**
  String get speciesSheep;

  /// No description provided for @speciesHorses.
  ///
  /// In fr, this message translates to:
  /// **'Chevaux'**
  String get speciesHorses;

  /// No description provided for @breedHolstein.
  ///
  /// In fr, this message translates to:
  /// **'Prim’Holstein (Pie-noire)'**
  String get breedHolstein;

  /// No description provided for @breedBrownSwiss.
  ///
  /// In fr, this message translates to:
  /// **'Brune des Alpes (Brune)'**
  String get breedBrownSwiss;

  /// No description provided for @breedTarentaise.
  ///
  /// In fr, this message translates to:
  /// **'Tarentaise (Tarasconnaise)'**
  String get breedTarentaise;

  /// No description provided for @breedMontbeliarde.
  ///
  /// In fr, this message translates to:
  /// **'Montbéliarde'**
  String get breedMontbeliarde;

  /// No description provided for @breedNormande.
  ///
  /// In fr, this message translates to:
  /// **'Normande'**
  String get breedNormande;

  /// No description provided for @breedRedPied.
  ///
  /// In fr, this message translates to:
  /// **'Pie Rouge'**
  String get breedRedPied;

  /// No description provided for @breedJersey.
  ///
  /// In fr, this message translates to:
  /// **'Jersiaise'**
  String get breedJersey;

  /// No description provided for @breedAtlasBrown.
  ///
  /// In fr, this message translates to:
  /// **'Brune de l’Atlas (vache locale / « Arbi »)'**
  String get breedAtlasBrown;

  /// No description provided for @breedCapBonBlonde.
  ///
  /// In fr, this message translates to:
  /// **'Blonde du Cap-Bon'**
  String get breedCapBonBlonde;

  /// No description provided for @breedCrossbred.
  ///
  /// In fr, this message translates to:
  /// **'Races croisées'**
  String get breedCrossbred;

  /// No description provided for @breedBarbarine.
  ///
  /// In fr, this message translates to:
  /// **'Barbarine (« Arbi »)'**
  String get breedBarbarine;

  /// No description provided for @breedFineTail.
  ///
  /// In fr, this message translates to:
  /// **'Queue Fine de l’Ouest (« Gharbi »)'**
  String get breedFineTail;

  /// No description provided for @breedThibar.
  ///
  /// In fr, this message translates to:
  /// **'Noire de Thibar'**
  String get breedThibar;

  /// No description provided for @breedSiciloSarde.
  ///
  /// In fr, this message translates to:
  /// **'Sicilo-Sarde'**
  String get breedSiciloSarde;

  /// No description provided for @breedCherki.
  ///
  /// In fr, this message translates to:
  /// **'Cherki (hybride)'**
  String get breedCherki;

  /// No description provided for @breedBarb.
  ///
  /// In fr, this message translates to:
  /// **'Barbe (Barbe tunisien)'**
  String get breedBarb;

  /// No description provided for @breedArabian.
  ///
  /// In fr, this message translates to:
  /// **'Pur-Sang Arabe'**
  String get breedArabian;

  /// No description provided for @breedArabBarb.
  ///
  /// In fr, this message translates to:
  /// **'Arabe-Barbe'**
  String get breedArabBarb;

  /// No description provided for @breedMogodsPony.
  ///
  /// In fr, this message translates to:
  /// **'Poney des Mogods'**
  String get breedMogodsPony;

  /// No description provided for @breedThoroughbred.
  ///
  /// In fr, this message translates to:
  /// **'Pur-Sang (Anglais)'**
  String get breedThoroughbred;

  /// No description provided for @historyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Historique d’activité'**
  String get historyTitle;

  /// No description provided for @recentAnimalActivity.
  ///
  /// In fr, this message translates to:
  /// **'Suivi récent de vos animaux'**
  String get recentAnimalActivity;

  /// No description provided for @searchAnimalId.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher par ID (ex : cow01)'**
  String get searchAnimalId;

  /// No description provided for @clear.
  ///
  /// In fr, this message translates to:
  /// **'Effacer'**
  String get clear;

  /// No description provided for @yourAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Vos animaux'**
  String get yourAnimals;

  /// No description provided for @selectAnimalForActivity.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez un animal pour consulter son activité.'**
  String get selectAnimalForActivity;

  /// No description provided for @viewActivityForSevenDays.
  ///
  /// In fr, this message translates to:
  /// **'Voir l’activité sur 7 jours'**
  String get viewActivityForSevenDays;

  /// No description provided for @noHistoryAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Aucun animal disponible pour l’historique.'**
  String get noHistoryAnimals;

  /// No description provided for @noSearchResults.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat'**
  String get noSearchResults;

  /// No description provided for @noAnimalToDisplay.
  ///
  /// In fr, this message translates to:
  /// **'Aucun animal à afficher'**
  String get noAnimalToDisplay;

  /// No description provided for @noAnimalMatchesSearch.
  ///
  /// In fr, this message translates to:
  /// **'Aucun animal ne correspond à « {query} ».'**
  String noAnimalMatchesSearch(Object query);

  /// No description provided for @lstmAnalysisTitle.
  ///
  /// In fr, this message translates to:
  /// **'Analyse d’activité par LSTM'**
  String get lstmAnalysisTitle;

  /// No description provided for @purposeOfPage.
  ///
  /// In fr, this message translates to:
  /// **'À quoi sert cette page ?'**
  String get purposeOfPage;

  /// No description provided for @lstmExplanation.
  ///
  /// In fr, this message translates to:
  /// **'Cette page rassemble l’historique d’activité de chaque animal. Les données du collier (position GPS et mouvements) sont analysées par un modèle LSTM, un réseau de neurones conçu pour comprendre des séquences dans le temps : il ne regarde pas une mesure isolée, mais la façon dont le comportement évolue d’heure en heure.'**
  String get lstmExplanation;

  /// No description provided for @collection.
  ///
  /// In fr, this message translates to:
  /// **'Collecte'**
  String get collection;

  /// No description provided for @collarSendsMovement.
  ///
  /// In fr, this message translates to:
  /// **'Le collier envoie régulièrement la position et les mouvements de l’animal.'**
  String get collarSendsMovement;

  /// No description provided for @lstmAnalysis.
  ///
  /// In fr, this message translates to:
  /// **'Analyse LSTM'**
  String get lstmAnalysis;

  /// No description provided for @modelStudiesData.
  ///
  /// In fr, this message translates to:
  /// **'Le modèle étudie l’enchaînement des données pour reconnaître l’activité : repos, marche, course…'**
  String get modelStudiesData;

  /// No description provided for @result.
  ///
  /// In fr, this message translates to:
  /// **'Résultat'**
  String get result;

  /// No description provided for @historyHighlightsBehavior.
  ///
  /// In fr, this message translates to:
  /// **'L’historique met en évidence les comportements inhabituels pour vous permettre de réagir plus tôt.'**
  String get historyHighlightsBehavior;

  /// No description provided for @historyAnalysisTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Analyse LSTM : mouvements agités'**
  String get historyAnalysisTooltip;

  /// No description provided for @aiAnalysis.
  ///
  /// In fr, this message translates to:
  /// **'Analyse IA'**
  String get aiAnalysis;

  /// No description provided for @historyPeriod.
  ///
  /// In fr, this message translates to:
  /// **'Période à consulter'**
  String get historyPeriod;

  /// No description provided for @historyPeriodHint.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez le nombre de derniers jours à afficher'**
  String get historyPeriodHint;

  /// No description provided for @dayShort.
  ///
  /// In fr, this message translates to:
  /// **'j'**
  String get dayShort;

  /// No description provided for @dayCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} jour} other{{count} jours}}'**
  String dayCount(int count);

  /// No description provided for @loadingHistory.
  ///
  /// In fr, this message translates to:
  /// **'Chargement de l’historique…'**
  String get loadingHistory;

  /// No description provided for @errorOccurred.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue.'**
  String get errorOccurred;

  /// No description provided for @noMeasurementForAnimal.
  ///
  /// In fr, this message translates to:
  /// **'Aucune mesure disponible pour cet animal.'**
  String get noMeasurementForAnimal;

  /// No description provided for @analysisServiceUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Le service d’analyse est momentanément indisponible.'**
  String get analysisServiceUnavailable;

  /// No description provided for @historyNetworkError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de joindre le serveur. Vérifiez votre connexion, ou réessayez plus tard : le service d’analyse peut être en erreur pour cet animal.'**
  String get historyNetworkError;

  /// No description provided for @invalidHistoryPeriod.
  ///
  /// In fr, this message translates to:
  /// **'La période demandée est invalide.'**
  String get invalidHistoryPeriod;

  /// No description provided for @historyLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue lors du chargement.'**
  String get historyLoadError;

  /// No description provided for @historyUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Historique indisponible'**
  String get historyUnavailable;

  /// No description provided for @insufficientAiReference.
  ///
  /// In fr, this message translates to:
  /// **'Référence IA insuffisante'**
  String get insufficientAiReference;

  /// No description provided for @insufficientHistoryExplanation.
  ///
  /// In fr, this message translates to:
  /// **'Le modèle n’a pas assez de points de référence pour calculer un rythme habituel.'**
  String get insufficientHistoryExplanation;

  /// No description provided for @activityChartTitle.
  ///
  /// In fr, this message translates to:
  /// **'Activité de l’animal'**
  String get activityChartTitle;

  /// No description provided for @noDataYet.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de données'**
  String get noDataYet;

  /// No description provided for @noActivityForAnimal.
  ///
  /// In fr, this message translates to:
  /// **'Aucune activité à afficher pour cet animal.'**
  String get noActivityForAnimal;

  /// No description provided for @noActivityData.
  ///
  /// In fr, this message translates to:
  /// **'Aucune donnée d’activité à afficher.'**
  String get noActivityData;

  /// No description provided for @normalActivity.
  ///
  /// In fr, this message translates to:
  /// **'Normal'**
  String get normalActivity;

  /// No description provided for @calmerThanUsual.
  ///
  /// In fr, this message translates to:
  /// **'Plus calme que d’habitude'**
  String get calmerThanUsual;

  /// No description provided for @moreActiveThanUsual.
  ///
  /// In fr, this message translates to:
  /// **'Plus actif que d’habitude'**
  String get moreActiveThanUsual;

  /// No description provided for @usualRhythmAi.
  ///
  /// In fr, this message translates to:
  /// **'Rythme habituel (IA)'**
  String get usualRhythmAi;

  /// No description provided for @noMeasurement.
  ///
  /// In fr, this message translates to:
  /// **'Aucune'**
  String get noMeasurement;

  /// No description provided for @calm.
  ///
  /// In fr, this message translates to:
  /// **'Calme'**
  String get calm;

  /// No description provided for @measured.
  ///
  /// In fr, this message translates to:
  /// **'Mesuré'**
  String get measured;

  /// No description provided for @partial.
  ///
  /// In fr, this message translates to:
  /// **'Partiel'**
  String get partial;

  /// No description provided for @noMeasurementThisDay.
  ///
  /// In fr, this message translates to:
  /// **'aucune mesure ce jour-là'**
  String get noMeasurementThisDay;

  /// No description provided for @usualActivity.
  ///
  /// In fr, this message translates to:
  /// **'activité normale'**
  String get usualActivity;

  /// No description provided for @noReferenceForComparison.
  ///
  /// In fr, this message translates to:
  /// **'pas encore de référence pour comparer'**
  String get noReferenceForComparison;

  /// No description provided for @incompleteDayNoEvaluation.
  ///
  /// In fr, this message translates to:
  /// **'journée incomplète ({hours} h de mesures) : pas d’évaluation'**
  String incompleteDayNoEvaluation(Object hours);

  /// No description provided for @calmerThanUsualLong.
  ///
  /// In fr, this message translates to:
  /// **'plus calme que d’habitude'**
  String get calmerThanUsualLong;

  /// No description provided for @moreActiveThanUsualLong.
  ///
  /// In fr, this message translates to:
  /// **'plus actif que d’habitude'**
  String get moreActiveThanUsualLong;

  /// No description provided for @daysMondayShort.
  ///
  /// In fr, this message translates to:
  /// **'lun.'**
  String get daysMondayShort;

  /// No description provided for @daysTuesdayShort.
  ///
  /// In fr, this message translates to:
  /// **'mar.'**
  String get daysTuesdayShort;

  /// No description provided for @daysWednesdayShort.
  ///
  /// In fr, this message translates to:
  /// **'mer.'**
  String get daysWednesdayShort;

  /// No description provided for @daysThursdayShort.
  ///
  /// In fr, this message translates to:
  /// **'jeu.'**
  String get daysThursdayShort;

  /// No description provided for @daysFridayShort.
  ///
  /// In fr, this message translates to:
  /// **'ven.'**
  String get daysFridayShort;

  /// No description provided for @daysSaturdayShort.
  ///
  /// In fr, this message translates to:
  /// **'sam.'**
  String get daysSaturdayShort;

  /// No description provided for @daysSundayShort.
  ///
  /// In fr, this message translates to:
  /// **'dim.'**
  String get daysSundayShort;

  /// No description provided for @usualStepsTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Habituel : {steps} pas'**
  String usualStepsTooltip(Object steps);

  /// No description provided for @stepCount.
  ///
  /// In fr, this message translates to:
  /// **'{steps} pas'**
  String stepCount(Object steps);

  /// No description provided for @historyIncompleteDay.
  ///
  /// In fr, this message translates to:
  /// **'Données manquantes'**
  String get historyIncompleteDay;

  /// No description provided for @messengerTab.
  ///
  /// In fr, this message translates to:
  /// **'Messages'**
  String get messengerTab;

  /// No description provided for @messengerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Messagerie'**
  String get messengerTitle;

  /// No description provided for @messengerSearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une conversation'**
  String get messengerSearch;

  /// No description provided for @messengerAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout'**
  String get messengerAll;

  /// No description provided for @messengerPrivate.
  ///
  /// In fr, this message translates to:
  /// **'Privés'**
  String get messengerPrivate;

  /// No description provided for @messengerGroups.
  ///
  /// In fr, this message translates to:
  /// **'Groupes'**
  String get messengerGroups;

  /// No description provided for @messengerNewConversation.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle conversation'**
  String get messengerNewConversation;

  /// No description provided for @messengerNewDiscussion.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle discussion'**
  String get messengerNewDiscussion;

  /// No description provided for @messengerCreateGroup.
  ///
  /// In fr, this message translates to:
  /// **'Créer un groupe'**
  String get messengerCreateGroup;

  /// No description provided for @messengerChoosePeople.
  ///
  /// In fr, this message translates to:
  /// **'Choisir les participants'**
  String get messengerChoosePeople;

  /// No description provided for @messengerGroupName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du groupe'**
  String get messengerGroupName;

  /// No description provided for @messengerMembers.
  ///
  /// In fr, this message translates to:
  /// **'participants'**
  String get messengerMembers;

  /// No description provided for @messengerNoConversations.
  ///
  /// In fr, this message translates to:
  /// **'Aucune conversation pour le moment.'**
  String get messengerNoConversations;

  /// No description provided for @messengerNoConversationsDescription.
  ///
  /// In fr, this message translates to:
  /// **'Vos conversations apparaîtront ici.'**
  String get messengerNoConversationsDescription;

  /// No description provided for @messengerNoSearchResults.
  ///
  /// In fr, this message translates to:
  /// **'Aucun résultat trouvé'**
  String get messengerNoSearchResults;

  /// No description provided for @messengerRecentContacts.
  ///
  /// In fr, this message translates to:
  /// **'Contacts récents'**
  String get messengerRecentContacts;

  /// No description provided for @messengerNoUsers.
  ///
  /// In fr, this message translates to:
  /// **'Aucun autre utilisateur n’est disponible.'**
  String get messengerNoUsers;

  /// No description provided for @messengerLoadingError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les conversations.'**
  String get messengerLoadingError;

  /// No description provided for @messengerRetry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get messengerRetry;

  /// No description provided for @messengerMessageHint.
  ///
  /// In fr, this message translates to:
  /// **'Écrire un message…'**
  String get messengerMessageHint;

  /// No description provided for @messengerSend.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer'**
  String get messengerSend;

  /// No description provided for @messengerNoMessages.
  ///
  /// In fr, this message translates to:
  /// **'Envoyez le premier message.'**
  String get messengerNoMessages;

  /// No description provided for @messengerYou.
  ///
  /// In fr, this message translates to:
  /// **'Vous'**
  String get messengerYou;

  /// No description provided for @messengerCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get messengerCancel;

  /// No description provided for @messengerCreate.
  ///
  /// In fr, this message translates to:
  /// **'Créer'**
  String get messengerCreate;

  /// No description provided for @messengerContinue.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get messengerContinue;

  /// No description provided for @messengerSelectOne.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez au moins un utilisateur.'**
  String get messengerSelectOne;

  /// No description provided for @messengerGroupNameRequired.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le nom du groupe.'**
  String get messengerGroupNameRequired;

  /// No description provided for @messengerAddMembers.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter des participants'**
  String get messengerAddMembers;

  /// No description provided for @messengerGroupCreated.
  ///
  /// In fr, this message translates to:
  /// **'Groupe créé'**
  String get messengerGroupCreated;

  /// No description provided for @messengerConnectionError.
  ///
  /// In fr, this message translates to:
  /// **'La messagerie est momentanément indisponible.'**
  String get messengerConnectionError;

  /// No description provided for @messengerMessageError.
  ///
  /// In fr, this message translates to:
  /// **'Le message n’a pas pu être envoyé.'**
  String get messengerMessageError;

  /// No description provided for @messengerDeleteMessage.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le message'**
  String get messengerDeleteMessage;

  /// No description provided for @messengerDeleteForMe.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer pour moi'**
  String get messengerDeleteForMe;

  /// No description provided for @messengerDeleteForEveryone.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer pour tout le monde'**
  String get messengerDeleteForEveryone;

  /// No description provided for @messengerMessageDeleted.
  ///
  /// In fr, this message translates to:
  /// **'Ce message a été supprimé.'**
  String get messengerMessageDeleted;

  /// No description provided for @messengerToday.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd’hui'**
  String get messengerToday;

  /// No description provided for @editAnimalPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la photo'**
  String get editAnimalPhoto;

  /// No description provided for @animalPhotoUpdated.
  ///
  /// In fr, this message translates to:
  /// **'Photo de {id} mise à jour'**
  String animalPhotoUpdated(Object id);

  /// No description provided for @animalPhotoUpdateFailed.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’enregistrer la photo.'**
  String get animalPhotoUpdateFailed;

  /// No description provided for @animalPhotoBackendNeedsUpdate.
  ///
  /// In fr, this message translates to:
  /// **'Le backend doit être mis à jour pour accepter les photos. Réessayez après son déploiement.'**
  String get animalPhotoBackendNeedsUpdate;

  /// No description provided for @animalPhotoSavedOffline.
  ///
  /// In fr, this message translates to:
  /// **'Photo enregistrée sur cet appareil ; elle sera synchronisée au retour du réseau.'**
  String get animalPhotoSavedOffline;

  /// No description provided for @healthTab.
  ///
  /// In fr, this message translates to:
  /// **'Santé'**
  String get healthTab;

  /// No description provided for @healthTitle.
  ///
  /// In fr, this message translates to:
  /// **'Santé des animaux'**
  String get healthTitle;

  /// No description provided for @healthSync.
  ///
  /// In fr, this message translates to:
  /// **'Synchroniser'**
  String get healthSync;

  /// No description provided for @healthSavedOffline.
  ///
  /// In fr, this message translates to:
  /// **'Soin enregistré sur cet appareil ; il sera synchronisé au retour du réseau.'**
  String get healthSavedOffline;

  /// No description provided for @healthSaved.
  ///
  /// In fr, this message translates to:
  /// **'Événement de santé enregistré.'**
  String get healthSaved;

  /// No description provided for @healthSyncComplete.
  ///
  /// In fr, this message translates to:
  /// **'{count} élément(s) synchronisé(s).'**
  String healthSyncComplete(int count);

  /// No description provided for @healthSaveError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de confirmer l’enregistrement du soin.'**
  String get healthSaveError;

  /// No description provided for @healthSyncError.
  ///
  /// In fr, this message translates to:
  /// **'Échec de la synchronisation.'**
  String get healthSyncError;

  /// No description provided for @healthNoAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Aucun animal suivi.'**
  String get healthNoAnimals;

  /// No description provided for @healthOfflineNoAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Aucun animal n’a encore été téléchargé sur cet appareil. Connectez-vous une première fois pour les consulter hors connexion.'**
  String get healthOfflineNoAnimals;

  /// No description provided for @healthChooseAnimal.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un animal'**
  String get healthChooseAnimal;

  /// No description provided for @healthOfflineBanner.
  ///
  /// In fr, this message translates to:
  /// **'Hors connexion : les données en cache sont affichées. Les soins saisis seront synchronisés au retour du réseau.'**
  String get healthOfflineBanner;

  /// No description provided for @healthPendingCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} élément(s) en attente de synchronisation.'**
  String healthPendingCount(int count);

  /// No description provided for @healthHistory.
  ///
  /// In fr, this message translates to:
  /// **'Historique des soins'**
  String get healthHistory;

  /// No description provided for @healthAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get healthAdd;

  /// No description provided for @healthAddTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un événement de santé'**
  String get healthAddTitle;

  /// No description provided for @healthType.
  ///
  /// In fr, this message translates to:
  /// **'Type de soin'**
  String get healthType;

  /// No description provided for @healthTypeVaccination.
  ///
  /// In fr, this message translates to:
  /// **'Vaccination'**
  String get healthTypeVaccination;

  /// No description provided for @healthTypeTreatment.
  ///
  /// In fr, this message translates to:
  /// **'Traitement'**
  String get healthTypeTreatment;

  /// No description provided for @healthTypeConsultation.
  ///
  /// In fr, this message translates to:
  /// **'Consultation vétérinaire'**
  String get healthTypeConsultation;

  /// No description provided for @healthTypeWeight.
  ///
  /// In fr, this message translates to:
  /// **'Pesée'**
  String get healthTypeWeight;

  /// No description provided for @healthTypeNote.
  ///
  /// In fr, this message translates to:
  /// **'Note'**
  String get healthTypeNote;

  /// No description provided for @healthTitleField.
  ///
  /// In fr, this message translates to:
  /// **'Titre'**
  String get healthTitleField;

  /// No description provided for @healthRequired.
  ///
  /// In fr, this message translates to:
  /// **'Ce champ est obligatoire.'**
  String get healthRequired;

  /// No description provided for @healthWeightKg.
  ///
  /// In fr, this message translates to:
  /// **'Poids (kg)'**
  String get healthWeightKg;

  /// No description provided for @healthWeightInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un poids supérieur à 0 et inférieur ou égal à 1 500 kg.'**
  String get healthWeightInvalid;

  /// No description provided for @healthDate.
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get healthDate;

  /// No description provided for @healthAddDueDate.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une échéance (facultatif)'**
  String get healthAddDueDate;

  /// No description provided for @healthDueDate.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine échéance'**
  String get healthDueDate;

  /// No description provided for @healthNote.
  ///
  /// In fr, this message translates to:
  /// **'Notes (facultatif)'**
  String get healthNote;

  /// No description provided for @healthPendingSync.
  ///
  /// In fr, this message translates to:
  /// **'En attente de synchronisation'**
  String get healthPendingSync;

  /// No description provided for @healthEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun événement de santé pour cet animal.'**
  String get healthEmpty;

  /// No description provided for @offlineCacheBanner.
  ///
  /// In fr, this message translates to:
  /// **'Données enregistrées sur l’appareil'**
  String get offlineCacheBanner;

  /// No description provided for @offlineSaveQueued.
  ///
  /// In fr, this message translates to:
  /// **'Modification enregistrée localement, en attente de synchronisation.'**
  String get offlineSaveQueued;

  /// No description provided for @animalSaleTab.
  ///
  /// In fr, this message translates to:
  /// **'Fiches de vente'**
  String get animalSaleTab;

  /// No description provided for @animalSaleTitle.
  ///
  /// In fr, this message translates to:
  /// **'Vente privée d’animaux'**
  String get animalSaleTitle;

  /// No description provided for @animalSaleAdd.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle fiche'**
  String get animalSaleAdd;

  /// No description provided for @animalSaleFormTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fiche confidentielle'**
  String get animalSaleFormTitle;

  /// No description provided for @animalSalePrivacyHint.
  ///
  /// In fr, this message translates to:
  /// **'Cette fiche reste privée. Seuls les destinataires choisis pourront la consulter.'**
  String get animalSalePrivacyHint;

  /// No description provided for @animalSaleEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune fiche de vente à afficher.'**
  String get animalSaleEmpty;

  /// No description provided for @animalSaleError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger ou d’enregistrer la fiche.'**
  String get animalSaleError;

  /// No description provided for @animalSaleSaved.
  ///
  /// In fr, this message translates to:
  /// **'La fiche privée a été enregistrée.'**
  String get animalSaleSaved;

  /// No description provided for @animalSaleId.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant de l’animal'**
  String get animalSaleId;

  /// No description provided for @animalSaleBreed.
  ///
  /// In fr, this message translates to:
  /// **'Espèce / race'**
  String get animalSaleBreed;

  /// No description provided for @animalSaleAgeSex.
  ///
  /// In fr, this message translates to:
  /// **'Âge / sexe'**
  String get animalSaleAgeSex;

  /// No description provided for @animalSalePrice.
  ///
  /// In fr, this message translates to:
  /// **'Prix demandé'**
  String get animalSalePrice;

  /// No description provided for @animalSalePriceInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un prix supérieur à zéro.'**
  String get animalSalePriceInvalid;

  /// No description provided for @animalSaleHealth.
  ///
  /// In fr, this message translates to:
  /// **'État sanitaire'**
  String get animalSaleHealth;

  /// No description provided for @animalSaleNotes.
  ///
  /// In fr, this message translates to:
  /// **'Observations'**
  String get animalSaleNotes;

  /// No description provided for @animalSaleSavePrivate.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer en privé'**
  String get animalSaleSavePrivate;

  /// No description provided for @animalSaleShare.
  ///
  /// In fr, this message translates to:
  /// **'Partager avec un utilisateur'**
  String get animalSaleShare;

  /// No description provided for @animalSaleShareTitle.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un destinataire'**
  String get animalSaleShareTitle;

  /// No description provided for @animalSaleNoRecipients.
  ///
  /// In fr, this message translates to:
  /// **'Aucun autre utilisateur disponible dans cette ferme.'**
  String get animalSaleNoRecipients;

  /// No description provided for @animalSaleShared.
  ///
  /// In fr, this message translates to:
  /// **'La fiche a été partagée avec le destinataire choisi.'**
  String get animalSaleShared;

  /// No description provided for @animalSaleSharedWith.
  ///
  /// In fr, this message translates to:
  /// **'Destinataires autorisés'**
  String get animalSaleSharedWith;

  /// No description provided for @animalSaleRevokeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Retirer l’accès à la fiche ?'**
  String get animalSaleRevokeTitle;

  /// No description provided for @animalSaleRevokeConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'Retirer l’accès de {name} à cette fiche ?'**
  String animalSaleRevokeConfirmation(Object name);

  /// No description provided for @animalSaleRevoke.
  ///
  /// In fr, this message translates to:
  /// **'Retirer l’accès'**
  String get animalSaleRevoke;

  /// No description provided for @animalSaleSharedBy.
  ///
  /// In fr, this message translates to:
  /// **'Partagée par {name}'**
  String animalSaleSharedBy(Object name);

  /// No description provided for @animalContractCreate.
  ///
  /// In fr, this message translates to:
  /// **'Créer un contrat PDF'**
  String get animalContractCreate;

  /// No description provided for @animalContractTitle.
  ///
  /// In fr, this message translates to:
  /// **'Contrat de vente d’animaux'**
  String get animalContractTitle;

  /// No description provided for @animalContractSeller.
  ///
  /// In fr, this message translates to:
  /// **'Nom du vendeur'**
  String get animalContractSeller;

  /// No description provided for @animalContractBuyer.
  ///
  /// In fr, this message translates to:
  /// **'Nom de l’acheteur'**
  String get animalContractBuyer;

  /// No description provided for @animalContractAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Animal(s) vendu(s)'**
  String get animalContractAnimals;

  /// No description provided for @animalContractAnimalsHint.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un identifiant par ligne ou séparez-les par des virgules.'**
  String get animalContractAnimalsHint;

  /// No description provided for @animalContractDate.
  ///
  /// In fr, this message translates to:
  /// **'Date de vente'**
  String get animalContractDate;

  /// No description provided for @animalContractTime.
  ///
  /// In fr, this message translates to:
  /// **'Heure de vente'**
  String get animalContractTime;

  /// No description provided for @animalContractPlace.
  ///
  /// In fr, this message translates to:
  /// **'Lieu de vente'**
  String get animalContractPlace;

  /// No description provided for @animalContractPrice.
  ///
  /// In fr, this message translates to:
  /// **'Prix total de la vente'**
  String get animalContractPrice;

  /// No description provided for @animalContractPriceInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un montant supérieur à zéro.'**
  String get animalContractPriceInvalid;

  /// No description provided for @animalContractStatement.
  ///
  /// In fr, this message translates to:
  /// **'Les parties déclarent avoir convenu de la vente des animaux indiqués ci-dessus.'**
  String get animalContractStatement;

  /// No description provided for @animalContractSellerSignature.
  ///
  /// In fr, this message translates to:
  /// **'Signature du vendeur'**
  String get animalContractSellerSignature;

  /// No description provided for @animalContractBuyerSignature.
  ///
  /// In fr, this message translates to:
  /// **'Signature de l’acheteur'**
  String get animalContractBuyerSignature;

  /// No description provided for @animalContractGeneratePdf.
  ///
  /// In fr, this message translates to:
  /// **'Générer le PDF'**
  String get animalContractGeneratePdf;

  /// No description provided for @animalContractPrintDialogOpened.
  ///
  /// In fr, this message translates to:
  /// **'Le dialogue d’impression est ouvert. Choisissez « Enregistrer au format PDF » pour enregistrer le contrat.'**
  String get animalContractPrintDialogOpened;

  /// No description provided for @animalContractPdfError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’ouvrir l’enregistrement du PDF.'**
  String get animalContractPdfError;

  /// No description provided for @animalContractFormIntro.
  ///
  /// In fr, this message translates to:
  /// **'Renseignez clairement les parties et les détails de la vente.'**
  String get animalContractFormIntro;

  /// No description provided for @animalContractPartiesSection.
  ///
  /// In fr, this message translates to:
  /// **'Informations des parties'**
  String get animalContractPartiesSection;

  /// No description provided for @animalContractAnimalsSection.
  ///
  /// In fr, this message translates to:
  /// **'Animaux vendus'**
  String get animalContractAnimalsSection;

  /// No description provided for @animalContractMeetingSection.
  ///
  /// In fr, this message translates to:
  /// **'Date, heure et lieu'**
  String get animalContractMeetingSection;

  /// No description provided for @animalContractPdfSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Document constatant l’accord entre le vendeur et l’acheteur.'**
  String get animalContractPdfSubtitle;

  /// No description provided for @animalContractSellerData.
  ///
  /// In fr, this message translates to:
  /// **'Données du vendeur'**
  String get animalContractSellerData;

  /// No description provided for @animalContractBuyerData.
  ///
  /// In fr, this message translates to:
  /// **'Données de l’acheteur'**
  String get animalContractBuyerData;

  /// No description provided for @animalContractSaleDetails.
  ///
  /// In fr, this message translates to:
  /// **'Détails de la vente'**
  String get animalContractSaleDetails;

  /// No description provided for @phoneDirectoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Annuaire téléphonique'**
  String get phoneDirectoryTitle;

  /// No description provided for @phoneDirectoryMyNumber.
  ///
  /// In fr, this message translates to:
  /// **'Mon numéro'**
  String get phoneDirectoryMyNumber;

  /// No description provided for @phoneDirectoryPrivacyHint.
  ///
  /// In fr, this message translates to:
  /// **'Les numéros enregistrés sont visibles par les utilisateurs de cette ferme. Vous pouvez modifier ou supprimer le vôtre.'**
  String get phoneDirectoryPrivacyHint;

  /// No description provided for @phoneDirectoryNumberEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier mon numéro'**
  String get phoneDirectoryNumberEdit;

  /// No description provided for @phoneDirectoryNumberDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer mon numéro'**
  String get phoneDirectoryNumberDelete;

  /// No description provided for @phoneDirectoryDeleteConfirmation.
  ///
  /// In fr, this message translates to:
  /// **'Votre numéro sera retiré de l’annuaire de la ferme. Confirmez-vous sa suppression ?'**
  String get phoneDirectoryDeleteConfirmation;

  /// No description provided for @phoneDirectoryNoPhone.
  ///
  /// In fr, this message translates to:
  /// **'Aucun numéro enregistré pour l’instant.'**
  String get phoneDirectoryNoPhone;

  /// No description provided for @phoneDirectoryNumberSaved.
  ///
  /// In fr, this message translates to:
  /// **'Numéro enregistré.'**
  String get phoneDirectoryNumberSaved;

  /// No description provided for @phoneDirectoryNumberRemoved.
  ///
  /// In fr, this message translates to:
  /// **'Numéro supprimé de l’annuaire.'**
  String get phoneDirectoryNumberRemoved;

  /// No description provided for @phoneDirectoryUpdateError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de mettre à jour le numéro.'**
  String get phoneDirectoryUpdateError;

  /// No description provided for @phoneDirectoryLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger l’annuaire.'**
  String get phoneDirectoryLoadError;

  /// No description provided for @phoneDirectoryContacts.
  ///
  /// In fr, this message translates to:
  /// **'Contacts de la ferme'**
  String get phoneDirectoryContacts;

  /// No description provided for @phoneDirectorySearch.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un contact...'**
  String get phoneDirectorySearch;

  /// No description provided for @phoneDirectoryEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun autre utilisateur n’a encore enregistré son numéro.'**
  String get phoneDirectoryEmpty;

  /// No description provided for @phoneDirectoryCopied.
  ///
  /// In fr, this message translates to:
  /// **'Numéro copié.'**
  String get phoneDirectoryCopied;

  /// No description provided for @phoneDirectoryCopy.
  ///
  /// In fr, this message translates to:
  /// **'Copier le numéro'**
  String get phoneDirectoryCopy;

  /// No description provided for @toWatch.
  ///
  /// In fr, this message translates to:
  /// **'À surveiller'**
  String get toWatch;

  /// No description provided for @statusAllGrouped.
  ///
  /// In fr, this message translates to:
  /// **'Tous les animaux sont regroupés'**
  String get statusAllGrouped;

  /// No description provided for @statusAllGroupedDesc.
  ///
  /// In fr, this message translates to:
  /// **'Aucun animal n’est éloigné du troupeau principal.'**
  String get statusAllGroupedDesc;

  /// No description provided for @statusWatch.
  ///
  /// In fr, this message translates to:
  /// **'Des animaux sont à surveiller'**
  String get statusWatch;

  /// No description provided for @statusAwayCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{Aucun animal éloigné} one{# animal éloigné} other{# animaux éloignés}}'**
  String statusAwayCount(int count);

  /// No description provided for @statusAlert.
  ///
  /// In fr, this message translates to:
  /// **'Alerte : animaux éloignés'**
  String get statusAlert;

  /// No description provided for @totalAnimals.
  ///
  /// In fr, this message translates to:
  /// **'Total'**
  String get totalAnimals;

  /// No description provided for @inHerd.
  ///
  /// In fr, this message translates to:
  /// **'Dans le troupeau'**
  String get inHerd;

  /// No description provided for @awayLabel.
  ///
  /// In fr, this message translates to:
  /// **'À l’écart'**
  String get awayLabel;

  /// No description provided for @fromMainHerd.
  ///
  /// In fr, this message translates to:
  /// **'du grand troupeau'**
  String get fromMainHerd;

  /// No description provided for @seeOnMap.
  ///
  /// In fr, this message translates to:
  /// **'Voir sur la carte'**
  String get seeOnMap;

  /// No description provided for @showLess.
  ///
  /// In fr, this message translates to:
  /// **'Afficher moins'**
  String get showLess;

  /// No description provided for @showAll.
  ///
  /// In fr, this message translates to:
  /// **'Afficher les {count} animaux'**
  String showAll(int count);

  /// No description provided for @plusMenuSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Tous vos outils au même endroit'**
  String get plusMenuSubtitle;

  /// No description provided for @plusMenuClose.
  ///
  /// In fr, this message translates to:
  /// **'Fermer le menu'**
  String get plusMenuClose;

  /// No description provided for @plusMenuLivestockSection.
  ///
  /// In fr, this message translates to:
  /// **'GESTION DE L’ÉLEVAGE'**
  String get plusMenuLivestockSection;

  /// No description provided for @plusMenuActivitySection.
  ///
  /// In fr, this message translates to:
  /// **'GESTION DE L’ACTIVITÉ'**
  String get plusMenuActivitySection;

  /// No description provided for @plusMenuAccountSection.
  ///
  /// In fr, this message translates to:
  /// **'COMPTE'**
  String get plusMenuAccountSection;

  /// No description provided for @plusMenuAdministrationSection.
  ///
  /// In fr, this message translates to:
  /// **'ADMINISTRATION'**
  String get plusMenuAdministrationSection;

  /// No description provided for @plusMenuOtherSection.
  ///
  /// In fr, this message translates to:
  /// **'AUTRES OUTILS'**
  String get plusMenuOtherSection;

  /// No description provided for @plusMenuNotificationsDescription.
  ///
  /// In fr, this message translates to:
  /// **'Consulter vos alertes'**
  String get plusMenuNotificationsDescription;

  /// No description provided for @plusMenuAnimalsDescription.
  ///
  /// In fr, this message translates to:
  /// **'Gérer vos animaux'**
  String get plusMenuAnimalsDescription;

  /// No description provided for @plusMenuHealthDescription.
  ///
  /// In fr, this message translates to:
  /// **'Suivi sanitaire'**
  String get plusMenuHealthDescription;

  /// No description provided for @plusMenuHistoryDescription.
  ///
  /// In fr, this message translates to:
  /// **'Consulter l’activité des animaux'**
  String get plusMenuHistoryDescription;

  /// No description provided for @plusMenuMessagesDescription.
  ///
  /// In fr, this message translates to:
  /// **'Vos conversations'**
  String get plusMenuMessagesDescription;

  /// No description provided for @plusMenuSettingsDescription.
  ///
  /// In fr, this message translates to:
  /// **'Personnaliser l’application'**
  String get plusMenuSettingsDescription;

  /// No description provided for @plusMenuWorkTimeDescription.
  ///
  /// In fr, this message translates to:
  /// **'Suivre les heures travaillées'**
  String get plusMenuWorkTimeDescription;

  /// No description provided for @plusMenuSalesDescription.
  ///
  /// In fr, this message translates to:
  /// **'Gérer vos ventes'**
  String get plusMenuSalesDescription;

  /// No description provided for @plusMenuWorkAdminDescription.
  ///
  /// In fr, this message translates to:
  /// **'Suivre l’activité des utilisateurs'**
  String get plusMenuWorkAdminDescription;

  /// No description provided for @plusMenuProfileDescription.
  ///
  /// In fr, this message translates to:
  /// **'Informations du compte'**
  String get plusMenuProfileDescription;

  /// No description provided for @plusMenuUsersDescription.
  ///
  /// In fr, this message translates to:
  /// **'Gérer les utilisateurs'**
  String get plusMenuUsersDescription;

  /// No description provided for @plusMenuFallbackDescription.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir cette fonctionnalité'**
  String get plusMenuFallbackDescription;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
