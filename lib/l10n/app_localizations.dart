import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
    Locale('en'),
    Locale('fr')
  ];

  /// Nom de l'application, écran de démarrage et titre.
  ///
  /// In fr, this message translates to:
  /// **'Suivi des Chantiers'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In fr, this message translates to:
  /// **'Suivi de chantiers en temps réel'**
  String get appTagline;

  /// No description provided for @loading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement…'**
  String get loading;

  /// No description provided for @retry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer'**
  String get confirm;

  /// No description provided for @save.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get edit;

  /// No description provided for @add.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter'**
  String get add;

  /// No description provided for @search.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher'**
  String get search;

  /// No description provided for @close.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get close;

  /// No description provided for @ok.
  ///
  /// In fr, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @yes.
  ///
  /// In fr, this message translates to:
  /// **'Oui'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In fr, this message translates to:
  /// **'Non'**
  String get no;

  /// No description provided for @back.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get back;

  /// No description provided for @next.
  ///
  /// In fr, this message translates to:
  /// **'Suivant'**
  String get next;

  /// No description provided for @done.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get done;

  /// No description provided for @seeAll.
  ///
  /// In fr, this message translates to:
  /// **'Voir tout'**
  String get seeAll;

  /// No description provided for @noData.
  ///
  /// In fr, this message translates to:
  /// **'Aucune donnée'**
  String get noData;

  /// No description provided for @somethingWentWrong.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur est survenue'**
  String get somethingWentWrong;

  /// No description provided for @navHome.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navHome;

  /// No description provided for @navPlanning.
  ///
  /// In fr, this message translates to:
  /// **'Planning'**
  String get navPlanning;

  /// No description provided for @navChantiers.
  ///
  /// In fr, this message translates to:
  /// **'Chantiers'**
  String get navChantiers;

  /// No description provided for @navTasks.
  ///
  /// In fr, this message translates to:
  /// **'Tâches'**
  String get navTasks;

  /// No description provided for @navReports.
  ///
  /// In fr, this message translates to:
  /// **'Rapports'**
  String get navReports;

  /// No description provided for @navUsers.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateurs'**
  String get navUsers;

  /// No description provided for @navEnterprises.
  ///
  /// In fr, this message translates to:
  /// **'Entreprises'**
  String get navEnterprises;

  /// No description provided for @navProfile.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// No description provided for @navSettings.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get navSettings;

  /// No description provided for @navLogout.
  ///
  /// In fr, this message translates to:
  /// **'Déconnexion'**
  String get navLogout;

  /// No description provided for @loginTitle.
  ///
  /// In fr, this message translates to:
  /// **'Connexion'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous pour accéder à vos chantiers'**
  String get loginSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In fr, this message translates to:
  /// **'Adresse email'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get passwordLabel;

  /// No description provided for @loginButton.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get loginButton;

  /// No description provided for @forgotPasswordLink.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié ?'**
  String get forgotPasswordLink;

  /// No description provided for @registerLink.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte'**
  String get registerLink;

  /// No description provided for @registerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Inscription'**
  String get registerTitle;

  /// No description provided for @firstNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Prénom'**
  String get firstNameLabel;

  /// No description provided for @lastNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get lastNameLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get phoneLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer le mot de passe'**
  String get confirmPasswordLabel;

  /// No description provided for @registerButton.
  ///
  /// In fr, this message translates to:
  /// **'S\'inscrire'**
  String get registerButton;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In fr, this message translates to:
  /// **'Vous avez déjà un compte ?'**
  String get alreadyHaveAccount;

  /// No description provided for @dontHaveAccount.
  ///
  /// In fr, this message translates to:
  /// **'Vous n\'avez pas de compte ?'**
  String get dontHaveAccount;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oublié'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez votre adresse email pour recevoir un code de vérification'**
  String get forgotPasswordSubtitle;

  /// No description provided for @sendCodeButton.
  ///
  /// In fr, this message translates to:
  /// **'Envoyer le code'**
  String get sendCodeButton;

  /// No description provided for @emailNotRegistered.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte n\'est associé à cette adresse email'**
  String get emailNotRegistered;

  /// No description provided for @codeSentMessage.
  ///
  /// In fr, this message translates to:
  /// **'Un code de vérification a été envoyé à votre adresse email'**
  String get codeSentMessage;

  /// No description provided for @verifyCodeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Code de vérification'**
  String get verifyCodeTitle;

  /// No description provided for @verifyCodeSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez le code à 6 chiffres reçu par email'**
  String get verifyCodeSubtitle;

  /// No description provided for @codeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Code de vérification'**
  String get codeLabel;

  /// No description provided for @verifyCodeButton.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier le code'**
  String get verifyCodeButton;

  /// No description provided for @invalidOrExpiredCode.
  ///
  /// In fr, this message translates to:
  /// **'Code invalide ou expiré'**
  String get invalidOrExpiredCode;

  /// No description provided for @resendCode.
  ///
  /// In fr, this message translates to:
  /// **'Renvoyer le code'**
  String get resendCode;

  /// No description provided for @resetPasswordTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get resetPasswordTitle;

  /// No description provided for @resetPasswordSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez un nouveau mot de passe pour votre compte'**
  String get resetPasswordSubtitle;

  /// No description provided for @newPasswordLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get newPasswordLabel;

  /// No description provided for @resetPasswordButton.
  ///
  /// In fr, this message translates to:
  /// **'Réinitialiser le mot de passe'**
  String get resetPasswordButton;

  /// No description provided for @passwordResetSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Votre mot de passe a été réinitialisé avec succès'**
  String get passwordResetSuccess;

  /// No description provided for @backToLogin.
  ///
  /// In fr, this message translates to:
  /// **'Retour à la connexion'**
  String get backToLogin;

  /// No description provided for @fieldRequired.
  ///
  /// In fr, this message translates to:
  /// **'Ce champ est obligatoire'**
  String get fieldRequired;

  /// No description provided for @invalidEmail.
  ///
  /// In fr, this message translates to:
  /// **'Adresse email invalide'**
  String get invalidEmail;

  /// No description provided for @passwordTooShort.
  ///
  /// In fr, this message translates to:
  /// **'Le mot de passe doit contenir au moins 8 caractères'**
  String get passwordTooShort;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In fr, this message translates to:
  /// **'Les mots de passe ne correspondent pas'**
  String get passwordsDoNotMatch;

  /// No description provided for @invalidCode.
  ///
  /// In fr, this message translates to:
  /// **'Le code doit contenir 6 chiffres'**
  String get invalidCode;

  /// No description provided for @sessionExpiredMessage.
  ///
  /// In fr, this message translates to:
  /// **'Votre session a expiré, veuillez vous reconnecter'**
  String get sessionExpiredMessage;

  /// No description provided for @networkErrorMessage.
  ///
  /// In fr, this message translates to:
  /// **'Problème de connexion réseau'**
  String get networkErrorMessage;

  /// No description provided for @genericErrorMessage.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur inattendue est survenue'**
  String get genericErrorMessage;

  /// No description provided for @successMessage.
  ///
  /// In fr, this message translates to:
  /// **'Opération réussie'**
  String get successMessage;

  /// No description provided for @savedSuccessfully.
  ///
  /// In fr, this message translates to:
  /// **'Enregistré avec succès'**
  String get savedSuccessfully;

  /// No description provided for @deletedSuccessfully.
  ///
  /// In fr, this message translates to:
  /// **'Supprimé avec succès'**
  String get deletedSuccessfully;

  /// No description provided for @offlineBannerMessage.
  ///
  /// In fr, this message translates to:
  /// **'Vous êtes hors ligne — les modifications seront synchronisées automatiquement'**
  String get offlineBannerMessage;

  /// No description provided for @syncInProgress.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation en cours…'**
  String get syncInProgress;

  /// No description provided for @syncCompleted.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation terminée'**
  String get syncCompleted;

  /// No description provided for @usersTitle.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateurs'**
  String get usersTitle;

  /// No description provided for @addUserButton.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un utilisateur'**
  String get addUserButton;

  /// No description provided for @userRole.
  ///
  /// In fr, this message translates to:
  /// **'Rôle'**
  String get userRole;

  /// No description provided for @userStatus.
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get userStatus;

  /// No description provided for @active.
  ///
  /// In fr, this message translates to:
  /// **'Actif'**
  String get active;

  /// No description provided for @inactive.
  ///
  /// In fr, this message translates to:
  /// **'Inactif'**
  String get inactive;

  /// No description provided for @enterprisesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Entreprises'**
  String get enterprisesTitle;

  /// No description provided for @addEnterpriseButton.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une entreprise'**
  String get addEnterpriseButton;

  /// No description provided for @enterpriseName.
  ///
  /// In fr, this message translates to:
  /// **'Nom de l\'entreprise'**
  String get enterpriseName;

  /// No description provided for @enterpriseUsersCount.
  ///
  /// In fr, this message translates to:
  /// **'Nombre d\'utilisateurs'**
  String get enterpriseUsersCount;

  /// No description provided for @planningTitle.
  ///
  /// In fr, this message translates to:
  /// **'Planning'**
  String get planningTitle;

  /// No description provided for @chantiersTitle.
  ///
  /// In fr, this message translates to:
  /// **'Chantiers'**
  String get chantiersTitle;

  /// No description provided for @chantierName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du chantier'**
  String get chantierName;

  /// No description provided for @chantierStatus.
  ///
  /// In fr, this message translates to:
  /// **'Statut du chantier'**
  String get chantierStatus;

  /// No description provided for @chantierAddButton.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un chantier'**
  String get chantierAddButton;

  /// No description provided for @tasksTitle.
  ///
  /// In fr, this message translates to:
  /// **'Tâches'**
  String get tasksTitle;

  /// No description provided for @taskAddButton.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une tâche'**
  String get taskAddButton;

  /// No description provided for @taskStatus.
  ///
  /// In fr, this message translates to:
  /// **'Statut de la tâche'**
  String get taskStatus;

  /// No description provided for @taskAssignedTo.
  ///
  /// In fr, this message translates to:
  /// **'Assignée à'**
  String get taskAssignedTo;

  /// No description provided for @taskDueDate.
  ///
  /// In fr, this message translates to:
  /// **'Date d\'échéance'**
  String get taskDueDate;

  /// No description provided for @reportsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rapports'**
  String get reportsTitle;

  /// No description provided for @reportAddButton.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un rapport'**
  String get reportAddButton;

  /// No description provided for @reportDate.
  ///
  /// In fr, this message translates to:
  /// **'Date du rapport'**
  String get reportDate;

  /// No description provided for @reportDescription.
  ///
  /// In fr, this message translates to:
  /// **'Description'**
  String get reportDescription;

  /// No description provided for @profileTitle.
  ///
  /// In fr, this message translates to:
  /// **'Profil'**
  String get profileTitle;

  /// No description provided for @myInformation.
  ///
  /// In fr, this message translates to:
  /// **'Mes informations'**
  String get myInformation;

  /// No description provided for @editProfile.
  ///
  /// In fr, this message translates to:
  /// **'Modifier mes informations'**
  String get editProfile;

  /// No description provided for @changePassword.
  ///
  /// In fr, this message translates to:
  /// **'Changer le mot de passe'**
  String get changePassword;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Déconnexion'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmMessage.
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous vraiment vous déconnecter ?'**
  String get logoutConfirmMessage;

  /// No description provided for @settingsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Paramètres'**
  String get settingsTitle;

  /// No description provided for @languageLabel.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get languageLabel;

  /// No description provided for @chooseLanguageTitle.
  ///
  /// In fr, this message translates to:
  /// **'Choisir la langue'**
  String get chooseLanguageTitle;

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

  /// No description provided for @languageEnglish.
  ///
  /// In fr, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @themeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Thème'**
  String get themeLabel;

  /// No description provided for @darkMode.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get darkMode;

  /// No description provided for @lightMode.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get lightMode;

  /// No description provided for @systemDefault.
  ///
  /// In fr, this message translates to:
  /// **'Système'**
  String get systemDefault;

  /// No description provided for @identifierLabel.
  ///
  /// In fr, this message translates to:
  /// **'E-mail ou téléphone'**
  String get identifierLabel;

  /// No description provided for @pleaseEnterIdentifier.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir votre identifiant'**
  String get pleaseEnterIdentifier;

  /// No description provided for @pleaseEnterPassword.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir votre mot de passe'**
  String get pleaseEnterPassword;

  /// No description provided for @orSeparator.
  ///
  /// In fr, this message translates to:
  /// **'ou'**
  String get orSeparator;

  /// No description provided for @secureLoginLabel.
  ///
  /// In fr, this message translates to:
  /// **'Connexion sécurisée'**
  String get secureLoginLabel;

  /// No description provided for @registerEnterpriseLink.
  ///
  /// In fr, this message translates to:
  /// **'Inscrire mon entreprise'**
  String get registerEnterpriseLink;

  /// No description provided for @invalidCredentials.
  ///
  /// In fr, this message translates to:
  /// **'Email ou mot de passe incorrect'**
  String get invalidCredentials;

  /// No description provided for @accountDisabled.
  ///
  /// In fr, this message translates to:
  /// **'Ce compte a été désactivé'**
  String get accountDisabled;

  /// No description provided for @generalSection.
  ///
  /// In fr, this message translates to:
  /// **'Général'**
  String get generalSection;

  /// No description provided for @dataSection.
  ///
  /// In fr, this message translates to:
  /// **'Données'**
  String get dataSection;

  /// No description provided for @aboutSection.
  ///
  /// In fr, this message translates to:
  /// **'À propos'**
  String get aboutSection;

  /// No description provided for @notificationsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Notifications'**
  String get notificationsLabel;

  /// No description provided for @darkModeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Mode sombre'**
  String get darkModeLabel;

  /// No description provided for @autoSyncLabel.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation automatique'**
  String get autoSyncLabel;

  /// No description provided for @autoSyncSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Wi-Fi et données mobiles'**
  String get autoSyncSubtitle;

  /// No description provided for @syncStatusLabel.
  ///
  /// In fr, this message translates to:
  /// **'État de synchronisation'**
  String get syncStatusLabel;

  /// No description provided for @appVersionLabel.
  ///
  /// In fr, this message translates to:
  /// **'Version de l\'application'**
  String get appVersionLabel;

  /// No description provided for @aboutAppLabel.
  ///
  /// In fr, this message translates to:
  /// **'À propos de l\'application'**
  String get aboutAppLabel;

  /// No description provided for @termsOfUseLabel.
  ///
  /// In fr, this message translates to:
  /// **'Conditions d\'utilisation'**
  String get termsOfUseLabel;

  /// No description provided for @versionPrefix.
  ///
  /// In fr, this message translates to:
  /// **'Version'**
  String get versionPrefix;

  /// No description provided for @missionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Notre mission'**
  String get missionTitle;

  /// No description provided for @whatsInsideLabel.
  ///
  /// In fr, this message translates to:
  /// **'Fonctionnalités clés'**
  String get whatsInsideLabel;

  /// No description provided for @missionBody.
  ///
  /// In fr, this message translates to:
  /// **'BuildTrack aide les entreprises du BTP à suivre leurs chantiers au quotidien : avancement des tâches, rapports journaliers, photos, dépenses et alertes, accessibles à toute l\'équipe depuis le terrain comme depuis le bureau, même hors connexion.'**
  String get missionBody;

  /// No description provided for @featureSitesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Suivi de chantiers'**
  String get featureSitesTitle;

  /// No description provided for @featureSitesDesc.
  ///
  /// In fr, this message translates to:
  /// **'Avancement réel vs théorique, budgets et échéances en un coup d\'œil.'**
  String get featureSitesDesc;

  /// No description provided for @featureTasksTeamsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Tâches & équipes'**
  String get featureTasksTeamsTitle;

  /// No description provided for @featureTasksTeamsDesc.
  ///
  /// In fr, this message translates to:
  /// **'Planification, affectation et suivi de l\'avancement de chaque tâche.'**
  String get featureTasksTeamsDesc;

  /// No description provided for @featureReportsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rapports journaliers'**
  String get featureReportsTitle;

  /// No description provided for @featureReportsDesc.
  ///
  /// In fr, this message translates to:
  /// **'Météo, effectif, incidents et photos, synchronisés automatiquement.'**
  String get featureReportsDesc;

  /// No description provided for @featureAlertsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Alertes intelligentes'**
  String get featureAlertsTitle;

  /// No description provided for @featureAlertsDesc.
  ///
  /// In fr, this message translates to:
  /// **'Retards et dépassements budgétaires détectés automatiquement.'**
  String get featureAlertsDesc;

  /// No description provided for @featureOfflineTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mode hors ligne'**
  String get featureOfflineTitle;

  /// No description provided for @featureOfflineDesc.
  ///
  /// In fr, this message translates to:
  /// **'Continuez à travailler sur le terrain, la synchronisation se fait dès le retour du réseau.'**
  String get featureOfflineDesc;

  /// No description provided for @copyrightText.
  ///
  /// In fr, this message translates to:
  /// **'© BuildTrack — Tous droits réservés.'**
  String get copyrightText;

  /// No description provided for @termsLastUpdated.
  ///
  /// In fr, this message translates to:
  /// **'Dernière mise à jour : Août 2026'**
  String get termsLastUpdated;

  /// No description provided for @termsSection1Title.
  ///
  /// In fr, this message translates to:
  /// **'1. Objet'**
  String get termsSection1Title;

  /// No description provided for @termsSection1Body.
  ///
  /// In fr, this message translates to:
  /// **'Les présentes conditions régissent l\'utilisation de l\'application BuildTrack par les entreprises du bâtiment et travaux publics (BTP) et leurs collaborateurs (ci-après « les Utilisateurs »), pour le suivi de leurs chantiers, tâches, rapports journaliers, photos, dépenses et alertes.'**
  String get termsSection1Body;

  /// No description provided for @termsSection2Title.
  ///
  /// In fr, this message translates to:
  /// **'2. Compte et accès'**
  String get termsSection2Title;

  /// No description provided for @termsSection2Body.
  ///
  /// In fr, this message translates to:
  /// **'L\'accès à l\'application nécessite un compte rattaché à une entreprise validée. Chaque Utilisateur est responsable de la confidentialité de ses identifiants et de toute activité effectuée depuis son compte. Les droits d\'accès (rôle, chantiers assignés) sont attribués par l\'administrateur de son entreprise.'**
  String get termsSection2Body;

  /// No description provided for @termsSection3Title.
  ///
  /// In fr, this message translates to:
  /// **'3. Cloisonnement des données'**
  String get termsSection3Title;

  /// No description provided for @termsSection3Body.
  ///
  /// In fr, this message translates to:
  /// **'Les données d\'une entreprise (chantiers, utilisateurs, tâches, rapports, photos, budgets et alertes) ne sont accessibles qu\'aux membres de cette entreprise, selon leur rôle et leurs droits. Aucune entreprise ne peut accéder aux données d\'une autre entreprise utilisant l\'application.'**
  String get termsSection3Body;

  /// No description provided for @termsSection4Title.
  ///
  /// In fr, this message translates to:
  /// **'4. Utilisation autorisée'**
  String get termsSection4Title;

  /// No description provided for @termsSection4Body.
  ///
  /// In fr, this message translates to:
  /// **'L\'application est destinée exclusivement au suivi professionnel de chantiers de construction. L\'Utilisateur s\'engage à ne pas y déposer de contenu illicite, trompeur ou portant atteinte aux droits de tiers, et à utiliser les fonctionnalités conformément à leur finalité.'**
  String get termsSection4Body;

  /// No description provided for @termsSection5Title.
  ///
  /// In fr, this message translates to:
  /// **'5. Fonctionnement hors ligne'**
  String get termsSection5Title;

  /// No description provided for @termsSection5Body.
  ///
  /// In fr, this message translates to:
  /// **'Certaines fonctionnalités (saisie de rapports, photos) restent disponibles sans connexion et sont synchronisées automatiquement dès le retour du réseau. L\'Utilisateur reste responsable de synchroniser ses données dans un délai raisonnable pour éviter toute perte en cas de changement d\'appareil.'**
  String get termsSection5Body;

  /// No description provided for @termsSection6Title.
  ///
  /// In fr, this message translates to:
  /// **'6. Propriété des données'**
  String get termsSection6Title;

  /// No description provided for @termsSection6Body.
  ///
  /// In fr, this message translates to:
  /// **'Les données saisies par une entreprise (chantiers, rapports, photos, dépenses) restent la propriété de cette entreprise. L\'éditeur de l\'application agit en tant qu\'hébergeur technique et ne revendique aucun droit de propriété sur ce contenu.'**
  String get termsSection6Body;

  /// No description provided for @termsSection7Title.
  ///
  /// In fr, this message translates to:
  /// **'7. Disponibilité et évolutions'**
  String get termsSection7Title;

  /// No description provided for @termsSection7Body.
  ///
  /// In fr, this message translates to:
  /// **'L\'éditeur s\'efforce d\'assurer la disponibilité et la fiabilité du service, sans garantie d\'absence totale d\'interruption. Les fonctionnalités peuvent évoluer afin d\'améliorer l\'application ; les Utilisateurs en seront informés au sein de l\'application.'**
  String get termsSection7Body;

  /// No description provided for @termsSection8Title.
  ///
  /// In fr, this message translates to:
  /// **'8. Résiliation'**
  String get termsSection8Title;

  /// No description provided for @termsSection8Body.
  ///
  /// In fr, this message translates to:
  /// **'L\'entreprise peut demander la clôture de son compte à tout moment. En cas de manquement grave aux présentes conditions, l\'éditeur se réserve le droit de suspendre ou de résilier l\'accès d\'un compte, après notification lorsque cela est possible.'**
  String get termsSection8Body;

  /// No description provided for @termsSection9Title.
  ///
  /// In fr, this message translates to:
  /// **'9. Modification des conditions'**
  String get termsSection9Title;

  /// No description provided for @termsSection9Body.
  ///
  /// In fr, this message translates to:
  /// **'Les présentes conditions peuvent être mises à jour. Toute modification substantielle sera communiquée aux Utilisateurs au sein de l\'application avant son entrée en vigueur.'**
  String get termsSection9Body;

  /// No description provided for @termsSection10Title.
  ///
  /// In fr, this message translates to:
  /// **'10. Contact'**
  String get termsSection10Title;

  /// No description provided for @termsSection10Body.
  ///
  /// In fr, this message translates to:
  /// **'Pour toute question relative à ces conditions d\'utilisation, l\'Utilisateur peut contacter l\'administrateur de son entreprise ou le support de l\'application.'**
  String get termsSection10Body;

  /// No description provided for @adminTitle.
  ///
  /// In fr, this message translates to:
  /// **'Administration'**
  String get adminTitle;

  /// No description provided for @connectedAsSuperAdmin.
  ///
  /// In fr, this message translates to:
  /// **'Connecté en tant que {nom} · Super Admin'**
  String connectedAsSuperAdmin(Object nom);

  /// No description provided for @entreprisesToValidateTitle.
  ///
  /// In fr, this message translates to:
  /// **'Entreprises à valider'**
  String get entreprisesToValidateTitle;

  /// No description provided for @managementSectionLabel.
  ///
  /// In fr, this message translates to:
  /// **'Gestion'**
  String get managementSectionLabel;

  /// No description provided for @entreprisesToValidateDesc.
  ///
  /// In fr, this message translates to:
  /// **'Vérifier les documents justificatifs et valider ou rejeter les entreprises inscrites.'**
  String get entreprisesToValidateDesc;

  /// No description provided for @queuePageTitle.
  ///
  /// In fr, this message translates to:
  /// **'Demandes d\'entreprise à traiter'**
  String get queuePageTitle;

  /// No description provided for @loadRequestsError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les demandes en attente.'**
  String get loadRequestsError;

  /// No description provided for @noRequestsPending.
  ///
  /// In fr, this message translates to:
  /// **'Aucune demande en attente d\'approbation.'**
  String get noRequestsPending;

  /// No description provided for @rejectDialogTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rejeter {nom}'**
  String rejectDialogTitle(Object nom);

  /// No description provided for @rejectReasonHint.
  ///
  /// In fr, this message translates to:
  /// **'Motif du rejet'**
  String get rejectReasonHint;

  /// No description provided for @rejectAction.
  ///
  /// In fr, this message translates to:
  /// **'Rejeter'**
  String get rejectAction;

  /// No description provided for @approveAction.
  ///
  /// In fr, this message translates to:
  /// **'Approuver'**
  String get approveAction;

  /// No description provided for @documentOpenError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'ouvrir le document.'**
  String get documentOpenError;

  /// No description provided for @viewDocumentLabel.
  ///
  /// In fr, this message translates to:
  /// **'Voir le document justificatif'**
  String get viewDocumentLabel;

  /// No description provided for @contactWithEmail.
  ///
  /// In fr, this message translates to:
  /// **'Contact : {email}'**
  String contactWithEmail(Object email);

  /// No description provided for @responsableWithName.
  ///
  /// In fr, this message translates to:
  /// **'Responsable : {nom}'**
  String responsableWithName(Object nom);

  /// No description provided for @submittedOn.
  ///
  /// In fr, this message translates to:
  /// **'Soumis le {date}'**
  String submittedOn(Object date);

  /// No description provided for @approvedMessage.
  ///
  /// In fr, this message translates to:
  /// **'{nom} approuvée.'**
  String approvedMessage(Object nom);

  /// No description provided for @credentialsSentTo.
  ///
  /// In fr, this message translates to:
  /// **'Identifiants envoyés à {email}.'**
  String credentialsSentTo(Object email);

  /// No description provided for @rejectedMessage.
  ///
  /// In fr, this message translates to:
  /// **'{nom} rejetée.'**
  String rejectedMessage(Object nom);

  /// No description provided for @loadUsersError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les utilisateurs.'**
  String get loadUsersError;

  /// No description provided for @memberCountLabel.
  ///
  /// In fr, this message translates to:
  /// **'{count} membres · BTP Mauritanie SA'**
  String memberCountLabel(Object count);

  /// No description provided for @searchUserHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un utilisateur…'**
  String get searchUserHint;

  /// No description provided for @noUserFound.
  ///
  /// In fr, this message translates to:
  /// **'Aucun utilisateur trouvé.'**
  String get noUserFound;

  /// No description provided for @accountStatusLabel.
  ///
  /// In fr, this message translates to:
  /// **'Statut du compte'**
  String get accountStatusLabel;

  /// No description provided for @companyLabel.
  ///
  /// In fr, this message translates to:
  /// **'Entreprise'**
  String get companyLabel;

  /// No description provided for @userSheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fiche utilisateur'**
  String get userSheetTitle;

  /// No description provided for @contactSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Contact'**
  String get contactSectionTitle;

  /// No description provided for @assignedSitesCount.
  ///
  /// In fr, this message translates to:
  /// **'Chantiers assignés ({count})'**
  String assignedSitesCount(Object count);

  /// No description provided for @noSiteAssigned.
  ///
  /// In fr, this message translates to:
  /// **'Aucun chantier assigné.'**
  String get noSiteAssigned;

  /// No description provided for @assignedTasksCount.
  ///
  /// In fr, this message translates to:
  /// **'Tâches assignées ({count})'**
  String assignedTasksCount(Object count);

  /// No description provided for @noTaskAssigned.
  ///
  /// In fr, this message translates to:
  /// **'Aucune tâche assignée.'**
  String get noTaskAssigned;

  /// No description provided for @loadUserSheetError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger la fiche utilisateur.'**
  String get loadUserSheetError;

  /// No description provided for @noSiteForTaskCreation.
  ///
  /// In fr, this message translates to:
  /// **'Aucun chantier disponible pour créer une tâche.'**
  String get noSiteForTaskCreation;

  /// No description provided for @createTaskButton.
  ///
  /// In fr, this message translates to:
  /// **'Créer une tâche'**
  String get createTaskButton;

  /// No description provided for @filterAll.
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get filterAll;

  /// No description provided for @filterTodo.
  ///
  /// In fr, this message translates to:
  /// **'À faire'**
  String get filterTodo;

  /// No description provided for @filterInProgress.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get filterInProgress;

  /// No description provided for @filterDone.
  ///
  /// In fr, this message translates to:
  /// **'Terminées'**
  String get filterDone;

  /// No description provided for @noTaskForFilter.
  ///
  /// In fr, this message translates to:
  /// **'Aucune tâche pour ce filtre.'**
  String get noTaskForFilter;

  /// No description provided for @loadTasksError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les tâches.'**
  String get loadTasksError;

  /// No description provided for @addUserIntro.
  ///
  /// In fr, this message translates to:
  /// **'Renseignez les informations du nouveau membre de votre entreprise. Un mot de passe temporaire sera généré automatiquement et envoyé par e-mail avec ses identifiants de connexion.'**
  String get addUserIntro;

  /// No description provided for @fullNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom complet'**
  String get fullNameLabel;

  /// No description provided for @nameRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir le nom'**
  String get nameRequired;

  /// No description provided for @emailRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir un e-mail'**
  String get emailRequired;

  /// No description provided for @phoneRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir le téléphone'**
  String get phoneRequired;

  /// No description provided for @companyIdLabel.
  ///
  /// In fr, this message translates to:
  /// **'ID entreprise'**
  String get companyIdLabel;

  /// No description provided for @companyIdHelperText.
  ///
  /// In fr, this message translates to:
  /// **'Votre entreprise — ce champ ne peut pas être modifié'**
  String get companyIdHelperText;

  /// No description provided for @companyIdRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir l\'ID de l\'entreprise'**
  String get companyIdRequired;

  /// No description provided for @createUserButton.
  ///
  /// In fr, this message translates to:
  /// **'Créer l\'utilisateur'**
  String get createUserButton;

  /// No description provided for @userCreatedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateur créé avec succès. Ses identifiants de connexion lui ont été envoyés par e-mail.'**
  String get userCreatedSuccess;

  /// No description provided for @serverContactError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de contacter le serveur. Vérifiez votre connexion.'**
  String get serverContactError;

  /// No description provided for @registerScreenTitle.
  ///
  /// In fr, this message translates to:
  /// **'Inscrire une entreprise'**
  String get registerScreenTitle;

  /// No description provided for @documentPickerError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'ouvrir le sélecteur de fichiers.'**
  String get documentPickerError;

  /// No description provided for @documentRequiredError.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez joindre le document justificatif d\'autorisation.'**
  String get documentRequiredError;

  /// No description provided for @requestSentTitle.
  ///
  /// In fr, this message translates to:
  /// **'Demande envoyée'**
  String get requestSentTitle;

  /// No description provided for @requestSentBody.
  ///
  /// In fr, this message translates to:
  /// **'Votre demande a été soumise et est en attente d\'approbation par un administrateur.\n\nN° de demande : {demandeId}\n\nUne fois approuvée, les identifiants de connexion du compte administrateur ({email}) seront envoyés par e-mail.'**
  String requestSentBody(Object demandeId, Object email);

  /// No description provided for @understoodButton.
  ///
  /// In fr, this message translates to:
  /// **'Compris'**
  String get understoodButton;

  /// No description provided for @registerIntro.
  ///
  /// In fr, this message translates to:
  /// **'Renseignez les informations de votre entreprise. Un document prouvant que vous êtes autorisé(e) à créer ce compte sera vérifié par un administrateur avant activation.'**
  String get registerIntro;

  /// No description provided for @addressLabel.
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get addressLabel;

  /// No description provided for @contactEmailLabel.
  ///
  /// In fr, this message translates to:
  /// **'E-mail de contact'**
  String get contactEmailLabel;

  /// No description provided for @contactEmailRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir l\'e-mail de contact'**
  String get contactEmailRequired;

  /// No description provided for @accountManagerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Responsable du compte'**
  String get accountManagerTitle;

  /// No description provided for @accountManagerDesc.
  ///
  /// In fr, this message translates to:
  /// **'Cette personne recevra par e-mail les identifiants du compte administrateur de votre entreprise une fois la demande approuvée.'**
  String get accountManagerDesc;

  /// No description provided for @managerNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom du responsable'**
  String get managerNameLabel;

  /// No description provided for @managerNameRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir le nom du responsable'**
  String get managerNameRequired;

  /// No description provided for @managerFirstNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Prénom du responsable'**
  String get managerFirstNameLabel;

  /// No description provided for @managerPhoneLabel.
  ///
  /// In fr, this message translates to:
  /// **'Numéro du responsable'**
  String get managerPhoneLabel;

  /// No description provided for @managerEmailLabel.
  ///
  /// In fr, this message translates to:
  /// **'E-mail du responsable (identifiant de connexion)'**
  String get managerEmailLabel;

  /// No description provided for @managerEmailRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir l\'e-mail du responsable'**
  String get managerEmailRequired;

  /// No description provided for @authDocumentLabel.
  ///
  /// In fr, this message translates to:
  /// **'Document justificatif d\'autorisation'**
  String get authDocumentLabel;

  /// No description provided for @documentPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'PDF ou image — cliquez pour joindre'**
  String get documentPlaceholder;

  /// No description provided for @submitRegistrationButton.
  ///
  /// In fr, this message translates to:
  /// **'Soumettre l\'inscription'**
  String get submitRegistrationButton;

  /// No description provided for @loadDashboardError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger le dashboard.'**
  String get loadDashboardError;

  /// No description provided for @noSiteYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucun chantier pour le moment.'**
  String get noSiteYet;

  /// No description provided for @globalProgressLabel.
  ///
  /// In fr, this message translates to:
  /// **'Avancement global'**
  String get globalProgressLabel;

  /// No description provided for @budgetConsumedLabel.
  ///
  /// In fr, this message translates to:
  /// **'Budget consommé'**
  String get budgetConsumedLabel;

  /// No description provided for @activeSitesLabel.
  ///
  /// In fr, this message translates to:
  /// **'Chantiers actifs'**
  String get activeSitesLabel;

  /// No description provided for @activeAlertsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Alertes actives'**
  String get activeAlertsLabel;

  /// No description provided for @globalProgressPlannedVsReal.
  ///
  /// In fr, this message translates to:
  /// **'Avancement global — planifié vs réel'**
  String get globalProgressPlannedVsReal;

  /// No description provided for @plannedLabel.
  ///
  /// In fr, this message translates to:
  /// **'Planifié'**
  String get plannedLabel;

  /// No description provided for @realLabel.
  ///
  /// In fr, this message translates to:
  /// **'Réel'**
  String get realLabel;

  /// No description provided for @multiSiteView.
  ///
  /// In fr, this message translates to:
  /// **'Vue multi-chantiers'**
  String get multiSiteView;

  /// No description provided for @totalPlannedBudget.
  ///
  /// In fr, this message translates to:
  /// **'Budget prévu total : {amount}'**
  String totalPlannedBudget(Object amount);

  /// No description provided for @realVsTheoreticalProgress.
  ///
  /// In fr, this message translates to:
  /// **'{real}% réel · {theoretical}% théorique'**
  String realVsTheoreticalProgress(Object real, Object theoretical);

  /// No description provided for @openTasksCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} ouvertes sur tous les chantiers'**
  String openTasksCount(Object count);

  /// No description provided for @openTasksCountForSite.
  ///
  /// In fr, this message translates to:
  /// **'{count} tâches ouvertes'**
  String openTasksCountForSite(Object count);

  /// No description provided for @loadSitesError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger vos chantiers.'**
  String get loadSitesError;

  /// No description provided for @sitesTabLabel.
  ///
  /// In fr, this message translates to:
  /// **'Chantiers'**
  String get sitesTabLabel;

  /// No description provided for @mySitesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mes chantiers'**
  String get mySitesTitle;

  /// No description provided for @tasksTabTitle.
  ///
  /// In fr, this message translates to:
  /// **'Tâches'**
  String get tasksTabTitle;

  /// No description provided for @alertsTabLabel.
  ///
  /// In fr, this message translates to:
  /// **'Alertes'**
  String get alertsTabLabel;

  /// No description provided for @alertsNeedAttentionSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'{count} à traiter'**
  String alertsNeedAttentionSubtitle(Object count);

  /// No description provided for @dashboardTabLabel.
  ///
  /// In fr, this message translates to:
  /// **'Dashboard'**
  String get dashboardTabLabel;

  /// No description provided for @listViewTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Vue liste'**
  String get listViewTooltip;

  /// No description provided for @mapViewTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Vue carte'**
  String get mapViewTooltip;

  /// No description provided for @createSiteButton.
  ///
  /// In fr, this message translates to:
  /// **'Créer un chantier'**
  String get createSiteButton;

  /// No description provided for @myProfileTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mon profil'**
  String get myProfileTitle;

  /// No description provided for @notConnectedMessage.
  ///
  /// In fr, this message translates to:
  /// **'Non connecté.'**
  String get notConnectedMessage;

  /// No description provided for @loadProfileError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger le profil.'**
  String get loadProfileError;

  /// No description provided for @assignedSitesLabel.
  ///
  /// In fr, this message translates to:
  /// **'Chantiers assignés'**
  String get assignedSitesLabel;

  /// No description provided for @myCompanyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mon entreprise'**
  String get myCompanyTitle;

  /// No description provided for @platformAccountNoCompany.
  ///
  /// In fr, this message translates to:
  /// **'Compte de gestion plateforme, non rattaché à une entreprise.'**
  String get platformAccountNoCompany;

  /// No description provided for @companyInfoUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Informations de l\'entreprise indisponibles pour le moment.'**
  String get companyInfoUnavailable;

  /// No description provided for @nameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get nameLabel;

  /// No description provided for @editMyInfoTile.
  ///
  /// In fr, this message translates to:
  /// **'Modifier mes informations'**
  String get editMyInfoTile;

  /// No description provided for @notificationPrefsTile.
  ///
  /// In fr, this message translates to:
  /// **'Préférences de notification'**
  String get notificationPrefsTile;

  /// No description provided for @notificationPrefsComingSoon.
  ///
  /// In fr, this message translates to:
  /// **'Préférences à venir.'**
  String get notificationPrefsComingSoon;

  /// No description provided for @manageUsersTile.
  ///
  /// In fr, this message translates to:
  /// **'Gérer les utilisateurs'**
  String get manageUsersTile;

  /// No description provided for @logoutButton.
  ///
  /// In fr, this message translates to:
  /// **'Se déconnecter'**
  String get logoutButton;

  /// No description provided for @infoVisibleToTeam.
  ///
  /// In fr, this message translates to:
  /// **'Ces informations sont visibles par les autres membres de votre entreprise.'**
  String get infoVisibleToTeam;

  /// No description provided for @infoUpdatedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Informations mises à jour.'**
  String get infoUpdatedSuccess;

  /// No description provided for @selectDatesError.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez sélectionner les dates de début et de fin.'**
  String get selectDatesError;

  /// No description provided for @endDateAfterStartError.
  ///
  /// In fr, this message translates to:
  /// **'La date de fin doit être postérieure à la date de début.'**
  String get endDateAfterStartError;

  /// No description provided for @taskDatesOutsideSiteRangeError.
  ///
  /// In fr, this message translates to:
  /// **'Les dates de la tâche doivent être comprises dans la période du chantier.'**
  String get taskDatesOutsideSiteRangeError;

  /// No description provided for @taskDatesMustFitSiteHint.
  ///
  /// In fr, this message translates to:
  /// **'Doit être compris entre le {start} et le {end} (dates du chantier).'**
  String taskDatesMustFitSiteHint(Object end, Object start);

  /// No description provided for @siteCreatedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Chantier créé avec succès.'**
  String get siteCreatedSuccess;

  /// No description provided for @selectDatePlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner une date'**
  String get selectDatePlaceholder;

  /// No description provided for @createSiteIntro.
  ///
  /// In fr, this message translates to:
  /// **'Renseignez les informations du nouveau chantier.'**
  String get createSiteIntro;

  /// No description provided for @siteNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom du chantier'**
  String get siteNameLabel;

  /// No description provided for @siteNameRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir le nom du chantier'**
  String get siteNameRequired;

  /// No description provided for @descriptionLabel.
  ///
  /// In fr, this message translates to:
  /// **'Description'**
  String get descriptionLabel;

  /// No description provided for @addressRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir l\'adresse'**
  String get addressRequired;

  /// No description provided for @conducteurLabel.
  ///
  /// In fr, this message translates to:
  /// **'Conducteur de travaux'**
  String get conducteurLabel;

  /// No description provided for @conducteurRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez sélectionner un conducteur de travaux'**
  String get conducteurRequired;

  /// No description provided for @selectConducteurPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner un conducteur'**
  String get selectConducteurPlaceholder;

  /// No description provided for @noConducteurAvailable.
  ///
  /// In fr, this message translates to:
  /// **'Aucun conducteur de travaux disponible. Créez d\'abord un utilisateur avec ce rôle.'**
  String get noConducteurAvailable;

  /// No description provided for @clientLabel.
  ///
  /// In fr, this message translates to:
  /// **'Client'**
  String get clientLabel;

  /// No description provided for @selectClientPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner un client'**
  String get selectClientPlaceholder;

  /// No description provided for @latitudeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Latitude'**
  String get latitudeLabel;

  /// No description provided for @longitudeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Longitude'**
  String get longitudeLabel;

  /// No description provided for @startDateLabel.
  ///
  /// In fr, this message translates to:
  /// **'Date de début'**
  String get startDateLabel;

  /// No description provided for @endDateLabel.
  ///
  /// In fr, this message translates to:
  /// **'Date de fin'**
  String get endDateLabel;

  /// No description provided for @budgetLabel.
  ///
  /// In fr, this message translates to:
  /// **'Budget (MRU)'**
  String get budgetLabel;

  /// No description provided for @budgetRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir le budget'**
  String get budgetRequired;

  /// No description provided for @invalidBudget.
  ///
  /// In fr, this message translates to:
  /// **'Budget invalide'**
  String get invalidBudget;

  /// No description provided for @statusLabel.
  ///
  /// In fr, this message translates to:
  /// **'Statut'**
  String get statusLabel;

  /// No description provided for @alertThresholdLabel.
  ///
  /// In fr, this message translates to:
  /// **'Seuil alerte budget (%)'**
  String get alertThresholdLabel;

  /// No description provided for @alertThresholdHelper.
  ///
  /// In fr, this message translates to:
  /// **'Pourcentage du budget déclenchant une alerte (ex. 80)'**
  String get alertThresholdHelper;

  /// No description provided for @percentRangeError.
  ///
  /// In fr, this message translates to:
  /// **'Doit être compris entre 0 et 100'**
  String get percentRangeError;

  /// No description provided for @delayToleranceLabel.
  ///
  /// In fr, this message translates to:
  /// **'Tolérance de retard (points %)'**
  String get delayToleranceLabel;

  /// No description provided for @delayToleranceHelper.
  ///
  /// In fr, this message translates to:
  /// **'Écart toléré avant déclenchement d\'une alerte de retard'**
  String get delayToleranceHelper;

  /// No description provided for @createSiteSubmitButton.
  ///
  /// In fr, this message translates to:
  /// **'Créer le chantier'**
  String get createSiteSubmitButton;

  /// No description provided for @selectSiteError.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez sélectionner un chantier.'**
  String get selectSiteError;

  /// No description provided for @editTaskTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la tâche'**
  String get editTaskTitle;

  /// No description provided for @updateTaskIntro.
  ///
  /// In fr, this message translates to:
  /// **'Mettez à jour les informations de cette tâche.'**
  String get updateTaskIntro;

  /// No description provided for @createTaskIntro.
  ///
  /// In fr, this message translates to:
  /// **'Renseignez les informations de la nouvelle tâche.'**
  String get createTaskIntro;

  /// No description provided for @siteFieldLabel.
  ///
  /// In fr, this message translates to:
  /// **'Chantier'**
  String get siteFieldLabel;

  /// No description provided for @selectSiteRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez sélectionner un chantier'**
  String get selectSiteRequired;

  /// No description provided for @taskTitleLabel.
  ///
  /// In fr, this message translates to:
  /// **'Titre de la tâche'**
  String get taskTitleLabel;

  /// No description provided for @taskTitleRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir le titre de la tâche'**
  String get taskTitleRequired;

  /// No description provided for @priorityLabel.
  ///
  /// In fr, this message translates to:
  /// **'Priorité'**
  String get priorityLabel;

  /// No description provided for @assignedWorkerLabel.
  ///
  /// In fr, this message translates to:
  /// **'Travailleur assigné'**
  String get assignedWorkerLabel;

  /// No description provided for @selectUserPlaceholder.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionner un utilisateur'**
  String get selectUserPlaceholder;

  /// No description provided for @progressLabel.
  ///
  /// In fr, this message translates to:
  /// **'Avancement (%)'**
  String get progressLabel;

  /// No description provided for @offlineSavedMessage.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne : modification enregistrée localement, elle sera synchronisée automatiquement.'**
  String get offlineSavedMessage;

  /// No description provided for @taskUpdatedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Tâche modifiée avec succès.'**
  String get taskUpdatedSuccess;

  /// No description provided for @taskCreatedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Tâche créée avec succès.'**
  String get taskCreatedSuccess;

  /// No description provided for @unexpectedError.
  ///
  /// In fr, this message translates to:
  /// **'Une erreur inattendue est survenue.'**
  String get unexpectedError;

  /// No description provided for @saveChangesButton.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer les modifications'**
  String get saveChangesButton;

  /// No description provided for @loadSiteError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger ce chantier.'**
  String get loadSiteError;

  /// No description provided for @siteNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Chantier introuvable.'**
  String get siteNotFound;

  /// No description provided for @planningTabLabel.
  ///
  /// In fr, this message translates to:
  /// **'Planning'**
  String get planningTabLabel;

  /// No description provided for @reportsTabLabel.
  ///
  /// In fr, this message translates to:
  /// **'Rapports'**
  String get reportsTabLabel;

  /// No description provided for @budgetTabLabel.
  ///
  /// In fr, this message translates to:
  /// **'Budget'**
  String get budgetTabLabel;

  /// No description provided for @photosTabLabel.
  ///
  /// In fr, this message translates to:
  /// **'Photos'**
  String get photosTabLabel;

  /// No description provided for @teamTabLabel.
  ///
  /// In fr, this message translates to:
  /// **'Équipe'**
  String get teamTabLabel;

  /// No description provided for @dailyReportButton.
  ///
  /// In fr, this message translates to:
  /// **'Rapport du jour'**
  String get dailyReportButton;

  /// No description provided for @loadPlanningError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger le planning.'**
  String get loadPlanningError;

  /// No description provided for @planningProgressLabel.
  ///
  /// In fr, this message translates to:
  /// **'Avancement du projet'**
  String get planningProgressLabel;

  /// No description provided for @planningDaysRemainingLabel.
  ///
  /// In fr, this message translates to:
  /// **'Jours restants'**
  String get planningDaysRemainingLabel;

  /// No description provided for @planningMonthsRemainingLabel.
  ///
  /// In fr, this message translates to:
  /// **'≈ Mois restants'**
  String get planningMonthsRemainingLabel;

  /// No description provided for @planningOverdueLabel.
  ///
  /// In fr, this message translates to:
  /// **'Délai dépassé'**
  String get planningOverdueLabel;

  /// No description provided for @planningTasksListLabel.
  ///
  /// In fr, this message translates to:
  /// **'Tâches du chantier'**
  String get planningTasksListLabel;

  /// No description provided for @planningNoTasks.
  ///
  /// In fr, this message translates to:
  /// **'Aucune tâche pour ce chantier.'**
  String get planningNoTasks;

  /// No description provided for @loadReportsError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les rapports.'**
  String get loadReportsError;

  /// No description provided for @noReportYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucun rapport pour le moment.'**
  String get noReportYet;

  /// No description provided for @loadTeamError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger l\'équipe.'**
  String get loadTeamError;

  /// No description provided for @noTeamMemberAssigned.
  ///
  /// In fr, this message translates to:
  /// **'Aucun intervenant assigné.'**
  String get noTeamMemberAssigned;

  /// No description provided for @weatherWorkforceStatus.
  ///
  /// In fr, this message translates to:
  /// **'{weather} · Effectif : {workforce} · {status}'**
  String weatherWorkforceStatus(
      Object status, Object weather, Object workforce);

  /// No description provided for @reportApprovedReadOnly.
  ///
  /// In fr, this message translates to:
  /// **'Ce rapport a été approuvé : il est en lecture seule.'**
  String get reportApprovedReadOnly;

  /// No description provided for @addPhotoTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une photo'**
  String get addPhotoTitle;

  /// No description provided for @takePhotoOption.
  ///
  /// In fr, this message translates to:
  /// **'Prendre une photo'**
  String get takePhotoOption;

  /// No description provided for @choosePhotoGalleryOption.
  ///
  /// In fr, this message translates to:
  /// **'Choisir dans la galerie'**
  String get choosePhotoGalleryOption;

  /// No description provided for @uploadFailedError.
  ///
  /// In fr, this message translates to:
  /// **'Échec du téléversement'**
  String get uploadFailedError;

  /// No description provided for @sessionExpiredError.
  ///
  /// In fr, this message translates to:
  /// **'Session expirée, veuillez vous reconnecter.'**
  String get sessionExpiredError;

  /// No description provided for @photosStillUploading.
  ///
  /// In fr, this message translates to:
  /// **'Le téléversement des photos est encore en cours…'**
  String get photosStillUploading;

  /// No description provided for @offlineReportSaved.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne : rapport enregistré localement, il sera synchronisé automatiquement.'**
  String get offlineReportSaved;

  /// No description provided for @reportUpdatedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Rapport mis à jour avec succès.'**
  String get reportUpdatedSuccess;

  /// No description provided for @reportSavedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Rapport enregistré avec succès.'**
  String get reportSavedSuccess;

  /// No description provided for @editReportTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le rapport'**
  String get editReportTitle;

  /// No description provided for @dailyReportTitle.
  ///
  /// In fr, this message translates to:
  /// **'Rapport journalier'**
  String get dailyReportTitle;

  /// No description provided for @previousButton.
  ///
  /// In fr, this message translates to:
  /// **'Précédent'**
  String get previousButton;

  /// No description provided for @continueButton.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get continueButton;

  /// No description provided for @validateAndSignButton.
  ///
  /// In fr, this message translates to:
  /// **'Valider et signer'**
  String get validateAndSignButton;

  /// No description provided for @weatherWorkforceStepTitle.
  ///
  /// In fr, this message translates to:
  /// **'Météo & effectif'**
  String get weatherWorkforceStepTitle;

  /// No description provided for @stepXofY.
  ///
  /// In fr, this message translates to:
  /// **'Étape {step} / {total}'**
  String stepXofY(Object step, Object total);

  /// No description provided for @weatherConditionsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Conditions météo'**
  String get weatherConditionsLabel;

  /// No description provided for @workforcePresentLabel.
  ///
  /// In fr, this message translates to:
  /// **'Effectif présent sur le chantier'**
  String get workforcePresentLabel;

  /// No description provided for @incidentsObservationsStepTitle.
  ///
  /// In fr, this message translates to:
  /// **'Incidents & observations'**
  String get incidentsObservationsStepTitle;

  /// No description provided for @incidentsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Incidents'**
  String get incidentsLabel;

  /// No description provided for @incidentsHint.
  ///
  /// In fr, this message translates to:
  /// **'Décrire tout incident, arrêt de travail ou remarque particulière (facultatif)…'**
  String get incidentsHint;

  /// No description provided for @observationsLabel.
  ///
  /// In fr, this message translates to:
  /// **'Observations'**
  String get observationsLabel;

  /// No description provided for @observationsHint.
  ///
  /// In fr, this message translates to:
  /// **'Observations générales sur la journée (facultatif)…'**
  String get observationsHint;

  /// No description provided for @progressPhotosStepTitle.
  ///
  /// In fr, this message translates to:
  /// **'Photos d\'avancement'**
  String get progressPhotosStepTitle;

  /// No description provided for @photoInstructions.
  ///
  /// In fr, this message translates to:
  /// **'Prenez une photo avec l\'appareil ou choisissez-en une dans la galerie. Elle sera téléversée immédiatement.'**
  String get photoInstructions;

  /// No description provided for @eSignatureStepTitle.
  ///
  /// In fr, this message translates to:
  /// **'Signature électronique'**
  String get eSignatureStepTitle;

  /// No description provided for @signToValidate.
  ///
  /// In fr, this message translates to:
  /// **'Signez pour valider le rapport du jour.'**
  String get signToValidate;

  /// No description provided for @signatureSaved.
  ///
  /// In fr, this message translates to:
  /// **'Signature enregistrée'**
  String get signatureSaved;

  /// No description provided for @traceSignatureAbove.
  ///
  /// In fr, this message translates to:
  /// **'Tracez votre signature ci-dessus'**
  String get traceSignatureAbove;

  /// No description provided for @eraseButton.
  ///
  /// In fr, this message translates to:
  /// **'Effacer'**
  String get eraseButton;

  /// No description provided for @weatherSunny.
  ///
  /// In fr, this message translates to:
  /// **'Ensoleillé'**
  String get weatherSunny;

  /// No description provided for @weatherCloudy.
  ///
  /// In fr, this message translates to:
  /// **'Nuageux'**
  String get weatherCloudy;

  /// No description provided for @weatherRain.
  ///
  /// In fr, this message translates to:
  /// **'Pluie'**
  String get weatherRain;

  /// No description provided for @weatherSandstorm.
  ///
  /// In fr, this message translates to:
  /// **'Vent de sable'**
  String get weatherSandstorm;

  /// No description provided for @signedElectronicallyLabel.
  ///
  /// In fr, this message translates to:
  /// **'Signé électroniquement'**
  String get signedElectronicallyLabel;

  /// No description provided for @authorLabel.
  ///
  /// In fr, this message translates to:
  /// **'Auteur'**
  String get authorLabel;

  /// No description provided for @weatherLabel.
  ///
  /// In fr, this message translates to:
  /// **'Météo'**
  String get weatherLabel;

  /// No description provided for @workforcePresentShortLabel.
  ///
  /// In fr, this message translates to:
  /// **'Effectif présent'**
  String get workforcePresentShortLabel;

  /// No description provided for @workersCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} ouvriers'**
  String workersCount(Object count);

  /// No description provided for @noIncidentReported.
  ///
  /// In fr, this message translates to:
  /// **'Aucun incident signalé.'**
  String get noIncidentReported;

  /// No description provided for @noObservation.
  ///
  /// In fr, this message translates to:
  /// **'Aucune observation.'**
  String get noObservation;

  /// No description provided for @approveThisReportButton.
  ///
  /// In fr, this message translates to:
  /// **'Approuver ce rapport'**
  String get approveThisReportButton;

  /// No description provided for @requestFollowUpButton.
  ///
  /// In fr, this message translates to:
  /// **'Demander un complément'**
  String get requestFollowUpButton;

  /// No description provided for @reportApprovedMessage.
  ///
  /// In fr, this message translates to:
  /// **'Rapport approuvé.'**
  String get reportApprovedMessage;

  /// No description provided for @followUpRequestedMessage.
  ///
  /// In fr, this message translates to:
  /// **'Complément demandé au chef de chantier.'**
  String get followUpRequestedMessage;

  /// No description provided for @reportReadOnlyBanner.
  ///
  /// In fr, this message translates to:
  /// **'Ce rapport a été approuvé : il est désormais en lecture seule.'**
  String get reportReadOnlyBanner;

  /// No description provided for @loadBudgetError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger le budget.'**
  String get loadBudgetError;

  /// No description provided for @budgetUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Budget indisponible.'**
  String get budgetUnavailable;

  /// No description provided for @alertThresholdExceededMessage.
  ///
  /// In fr, this message translates to:
  /// **'Seuil d\'alerte budgétaire dépassé (>{pct}% du budget prévu consommé).'**
  String alertThresholdExceededMessage(Object pct);

  /// No description provided for @plannedVsActualTitle.
  ///
  /// In fr, this message translates to:
  /// **'Prévu vs réalisé'**
  String get plannedVsActualTitle;

  /// No description provided for @actualOnlyValidatedNote.
  ///
  /// In fr, this message translates to:
  /// **'Le réalisé ne compte que les dépenses validées.'**
  String get actualOnlyValidatedNote;

  /// No description provided for @plannedBudgetLabel.
  ///
  /// In fr, this message translates to:
  /// **'Budget prévu'**
  String get plannedBudgetLabel;

  /// No description provided for @actualBudgetLabel.
  ///
  /// In fr, this message translates to:
  /// **'Budget réalisé'**
  String get actualBudgetLabel;

  /// No description provided for @gapLabel.
  ///
  /// In fr, this message translates to:
  /// **'Écart'**
  String get gapLabel;

  /// No description provided for @breakdownByCategoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Répartition par catégorie'**
  String get breakdownByCategoryTitle;

  /// No description provided for @pendingExpensesNote.
  ///
  /// In fr, this message translates to:
  /// **'{count} dépense(s) en attente de validation, non comptabilisée(s) ci-dessous.'**
  String pendingExpensesNote(Object count);

  /// No description provided for @noValidatedExpenseYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dépense validée pour le moment.'**
  String get noValidatedExpenseYet;

  /// No description provided for @addExpenseButton.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une dépense'**
  String get addExpenseButton;

  /// No description provided for @addExpenseIntro.
  ///
  /// In fr, this message translates to:
  /// **'Renseignez les informations de la dépense. Le montant sera automatiquement déduit du budget du chantier.'**
  String get addExpenseIntro;

  /// No description provided for @expenseReasonLabel.
  ///
  /// In fr, this message translates to:
  /// **'Motif / Description'**
  String get expenseReasonLabel;

  /// No description provided for @expenseReasonRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez sélectionner un motif'**
  String get expenseReasonRequired;

  /// No description provided for @expenseReasonOtherLabel.
  ///
  /// In fr, this message translates to:
  /// **'Précisez le motif'**
  String get expenseReasonOtherLabel;

  /// No description provided for @expenseReasonOtherRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez préciser le motif'**
  String get expenseReasonOtherRequired;

  /// No description provided for @expenseCategoryMaterials.
  ///
  /// In fr, this message translates to:
  /// **'Achat de matériaux de construction'**
  String get expenseCategoryMaterials;

  /// No description provided for @expenseCategoryLabor.
  ///
  /// In fr, this message translates to:
  /// **'Salaires des ouvriers'**
  String get expenseCategoryLabor;

  /// No description provided for @expenseCategoryEquipment.
  ///
  /// In fr, this message translates to:
  /// **'Achat d\'équipement'**
  String get expenseCategoryEquipment;

  /// No description provided for @expenseCategoryTransport.
  ///
  /// In fr, this message translates to:
  /// **'Frais de transport'**
  String get expenseCategoryTransport;

  /// No description provided for @expenseCategoryOther.
  ///
  /// In fr, this message translates to:
  /// **'Autres dépenses liées à la construction'**
  String get expenseCategoryOther;

  /// No description provided for @expenseAmountLabel.
  ///
  /// In fr, this message translates to:
  /// **'Montant (MRU)'**
  String get expenseAmountLabel;

  /// No description provided for @expenseAmountRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez saisir le montant'**
  String get expenseAmountRequired;

  /// No description provided for @expenseAmountInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Montant invalide'**
  String get expenseAmountInvalid;

  /// No description provided for @expenseReceiptLabel.
  ///
  /// In fr, this message translates to:
  /// **'Justificatif de paiement (facultatif)'**
  String get expenseReceiptLabel;

  /// No description provided for @expenseReceiptHint.
  ///
  /// In fr, this message translates to:
  /// **'Photo du paiement, de la facture ou du reçu'**
  String get expenseReceiptHint;

  /// No description provided for @addReceiptButton.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un justificatif'**
  String get addReceiptButton;

  /// No description provided for @changeReceiptButton.
  ///
  /// In fr, this message translates to:
  /// **'Changer le justificatif'**
  String get changeReceiptButton;

  /// No description provided for @removeReceiptButton.
  ///
  /// In fr, this message translates to:
  /// **'Retirer le justificatif'**
  String get removeReceiptButton;

  /// No description provided for @createExpenseButton.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer la dépense'**
  String get createExpenseButton;

  /// No description provided for @expenseCreatedSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Dépense enregistrée, le budget a été mis à jour.'**
  String get expenseCreatedSuccess;

  /// No description provided for @expensesListTitle.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses'**
  String get expensesListTitle;

  /// No description provided for @noExpenseYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dépense enregistrée pour le moment.'**
  String get noExpenseYet;

  /// No description provided for @expenseDetailTitle.
  ///
  /// In fr, this message translates to:
  /// **'Détail de la dépense'**
  String get expenseDetailTitle;

  /// No description provided for @expenseDateLabel.
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get expenseDateLabel;

  /// No description provided for @expenseReceiptSectionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Justificatif'**
  String get expenseReceiptSectionTitle;

  /// No description provided for @noReceiptProvided.
  ///
  /// In fr, this message translates to:
  /// **'Aucun justificatif fourni.'**
  String get noReceiptProvided;

  /// No description provided for @loadAlertsError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les alertes.'**
  String get loadAlertsError;

  /// No description provided for @markAllReadButton.
  ///
  /// In fr, this message translates to:
  /// **'Tout marquer comme lu'**
  String get markAllReadButton;

  /// No description provided for @noAlertYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucune alerte pour le moment.'**
  String get noAlertYet;

  /// No description provided for @syncCompleteMessage.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation terminée.'**
  String get syncCompleteMessage;

  /// No description provided for @syncScreenTitle.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation'**
  String get syncScreenTitle;

  /// No description provided for @networkStatusLabel.
  ///
  /// In fr, this message translates to:
  /// **'État réseau'**
  String get networkStatusLabel;

  /// No description provided for @connectedLabel.
  ///
  /// In fr, this message translates to:
  /// **'Connecté'**
  String get connectedLabel;

  /// No description provided for @offlineLabel.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne'**
  String get offlineLabel;

  /// No description provided for @lastSyncLabel.
  ///
  /// In fr, this message translates to:
  /// **'Dernière synchro'**
  String get lastSyncLabel;

  /// No description provided for @neverLabel.
  ///
  /// In fr, this message translates to:
  /// **'Jamais'**
  String get neverLabel;

  /// No description provided for @pendingDataLabel.
  ///
  /// In fr, this message translates to:
  /// **'Données en attente'**
  String get pendingDataLabel;

  /// No description provided for @itemSingular.
  ///
  /// In fr, this message translates to:
  /// **'élément'**
  String get itemSingular;

  /// No description provided for @itemPlural.
  ///
  /// In fr, this message translates to:
  /// **'éléments'**
  String get itemPlural;

  /// No description provided for @itemsToSyncCount.
  ///
  /// In fr, this message translates to:
  /// **'{count} élément(s) à synchroniser'**
  String itemsToSyncCount(Object count);

  /// No description provided for @syncedStatLabel.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisés'**
  String get syncedStatLabel;

  /// No description provided for @failedStatLabel.
  ///
  /// In fr, this message translates to:
  /// **'Échoués'**
  String get failedStatLabel;

  /// No description provided for @syncNowButton.
  ///
  /// In fr, this message translates to:
  /// **'Synchroniser maintenant'**
  String get syncNowButton;

  /// No description provided for @historyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Historique'**
  String get historyTitle;

  /// No description provided for @noLocalOperationYet.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération locale pour le moment.'**
  String get noLocalOperationYet;

  /// No description provided for @reportOperationLabel.
  ///
  /// In fr, this message translates to:
  /// **'Rapport journalier'**
  String get reportOperationLabel;

  /// No description provided for @photoOperationLabel.
  ///
  /// In fr, this message translates to:
  /// **'Photo'**
  String get photoOperationLabel;

  /// No description provided for @taskProgressOperationLabel.
  ///
  /// In fr, this message translates to:
  /// **'Avancement de tâche'**
  String get taskProgressOperationLabel;

  /// No description provided for @actionCreated.
  ///
  /// In fr, this message translates to:
  /// **'créé'**
  String get actionCreated;

  /// No description provided for @actionUpdated.
  ///
  /// In fr, this message translates to:
  /// **'mis à jour'**
  String get actionUpdated;

  /// No description provided for @actionDeleted.
  ///
  /// In fr, this message translates to:
  /// **'supprimé'**
  String get actionDeleted;

  /// No description provided for @statusSendingSuffix.
  ///
  /// In fr, this message translates to:
  /// **' — envoi…'**
  String get statusSendingSuffix;

  /// No description provided for @statusFailedRetrySuffix.
  ///
  /// In fr, this message translates to:
  /// **' — échec, nouvel essai à venir'**
  String get statusFailedRetrySuffix;

  /// No description provided for @statusOfflineWaitingSuffix.
  ///
  /// In fr, this message translates to:
  /// **' — en attente hors ligne'**
  String get statusOfflineWaitingSuffix;

  /// No description provided for @syncingInProgress.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation en cours…'**
  String get syncingInProgress;

  /// No description provided for @allDataUpToDate.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les données sont à jour'**
  String get allDataUpToDate;

  /// No description provided for @syncFailed.
  ///
  /// In fr, this message translates to:
  /// **'Échec de synchronisation'**
  String get syncFailed;

  /// No description provided for @todayAt.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui, {time}'**
  String todayAt(Object time);

  /// No description provided for @loadPhotosError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de charger les photos.'**
  String get loadPhotosError;

  /// No description provided for @compareModeTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Mode comparaison avant / après'**
  String get compareModeTooltip;

  /// No description provided for @galleryModeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Galerie'**
  String get galleryModeLabel;

  /// No description provided for @compareModeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Avant / Après'**
  String get compareModeLabel;

  /// No description provided for @photoGalleryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Galerie photos'**
  String get photoGalleryTitle;

  /// No description provided for @noPhotoForFilter.
  ///
  /// In fr, this message translates to:
  /// **'Aucune photo pour ce filtre.'**
  String get noPhotoForFilter;

  /// No description provided for @notEnoughPhotosToCompare.
  ///
  /// In fr, this message translates to:
  /// **'Pas assez de photos pour comparer.'**
  String get notEnoughPhotosToCompare;

  /// No description provided for @beforeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Avant'**
  String get beforeLabel;

  /// No description provided for @afterLabel.
  ///
  /// In fr, this message translates to:
  /// **'Après'**
  String get afterLabel;

  /// No description provided for @noPhotosForReport.
  ///
  /// In fr, this message translates to:
  /// **'Aucune photo jointe à ce rapport.'**
  String get noPhotosForReport;

  /// No description provided for @deleteUserAction.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer l\'utilisateur'**
  String get deleteUserAction;

  /// No description provided for @deleteUserDialogTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer {nom} ?'**
  String deleteUserDialogTitle(Object nom);

  /// No description provided for @deleteUserDialogMessage.
  ///
  /// In fr, this message translates to:
  /// **'Cette action est définitive : le compte et son accès à l\'application seront supprimés.'**
  String get deleteUserDialogMessage;

  /// No description provided for @deleteUserSuccessMessage.
  ///
  /// In fr, this message translates to:
  /// **'{nom} a été supprimé.'**
  String deleteUserSuccessMessage(Object nom);

  /// No description provided for @deleteUserError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de supprimer cet utilisateur.'**
  String get deleteUserError;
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
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
