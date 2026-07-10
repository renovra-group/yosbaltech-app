import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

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
    Locale('en'),
    Locale('es'),
  ];

  /// Saludo principal del header de la pantalla de login
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get loginWelcome;

  /// Subtítulo bajo el saludo del login
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue'**
  String get loginSubtitle;

  /// Etiqueta sobre el selector de rol
  ///
  /// In en, this message translates to:
  /// **'Choose your profile'**
  String get chooseProfile;

  /// No description provided for @roleCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get roleCustomer;

  /// No description provided for @roleVendor.
  ///
  /// In en, this message translates to:
  /// **'Vendor'**
  String get roleVendor;

  /// No description provided for @roleAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get roleAdmin;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot Password?'**
  String get forgotPassword;

  /// Título centrado de la sección de login
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get loginTitle;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get loginButton;

  /// No description provided for @emailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get emailRequired;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get emailInvalid;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get passwordRequired;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @termsOfUse.
  ///
  /// In en, this message translates to:
  /// **'Terms of Use (EULA)'**
  String get termsOfUse;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @continueWithApple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get continueWithApple;

  /// No description provided for @orDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get orDivider;

  /// No description provided for @noAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get noAccountPrompt;

  /// No description provided for @signUpLink.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get signUpLink;

  /// No description provided for @vendorRegisterTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your vendor account'**
  String get vendorRegisterTitle;

  /// No description provided for @vendorRegisterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use your personal details to create manual access'**
  String get vendorRegisterSubtitle;

  /// No description provided for @vendorRegisterManualFlowTitle.
  ///
  /// In en, this message translates to:
  /// **'Manual registration with verification'**
  String get vendorRegisterManualFlowTitle;

  /// No description provided for @vendorRegisterManualFlowDescription.
  ///
  /// In en, this message translates to:
  /// **'We will send you a 6-digit code. Then you can request activation with a Yosbal company.'**
  String get vendorRegisterManualFlowDescription;

  /// No description provided for @businessNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Business name (optional)'**
  String get businessNameLabel;

  /// No description provided for @businessNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your business name'**
  String get businessNameRequired;

  /// No description provided for @contactFirstNameLabel.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get contactFirstNameLabel;

  /// No description provided for @contactFirstNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your first name'**
  String get contactFirstNameRequired;

  /// No description provided for @contactLastNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get contactLastNameLabel;

  /// No description provided for @contactLastNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your last name'**
  String get contactLastNameRequired;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phoneLabel;

  /// No description provided for @phoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number'**
  String get phoneRequired;

  /// No description provided for @taxIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Tax ID (optional)'**
  String get taxIdLabel;

  /// No description provided for @passwordMinLength.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters'**
  String get passwordMinLength;

  /// No description provided for @registerButton.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get registerButton;

  /// No description provided for @haveAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get haveAccountPrompt;

  /// No description provided for @signInLink.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInLink;

  /// No description provided for @verifyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get verifyEmailTitle;

  /// Subtítulo de la pantalla de verificación OTP con el email destino
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {email}'**
  String verifyEmailSubtitle(String email);

  /// No description provided for @otpLabel.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get otpLabel;

  /// No description provided for @otpRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get otpRequired;

  /// No description provided for @otpInvalidLength.
  ///
  /// In en, this message translates to:
  /// **'The code has 6 digits'**
  String get otpInvalidLength;

  /// No description provided for @verifyButton.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyButton;

  /// No description provided for @resendOtpButton.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendOtpButton;

  /// Texto del botón de reenvío durante el cooldown
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String resendOtpCooldown(int seconds);

  /// No description provided for @otpResent.
  ///
  /// In en, this message translates to:
  /// **'We sent you a new code'**
  String get otpResent;

  /// No description provided for @registrationSuccess.
  ///
  /// In en, this message translates to:
  /// **'Account created. Verify your email to continue.'**
  String get registrationSuccess;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password'**
  String get errorInvalidCredentials;

  /// No description provided for @errorInvalidOtp.
  ///
  /// In en, this message translates to:
  /// **'Invalid or expired code'**
  String get errorInvalidOtp;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get errorRateLimited;

  /// No description provided for @errorEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'That email is already registered'**
  String get errorEmailTaken;

  /// No description provided for @errorSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Sign in again.'**
  String get errorSessionExpired;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Connection error. Check your internet.'**
  String get errorNetwork;

  /// No description provided for @errorUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get errorUnknown;

  /// No description provided for @vendorProfileOpen.
  ///
  /// In en, this message translates to:
  /// **'Open vendor profile'**
  String get vendorProfileOpen;

  /// No description provided for @vendorProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Vendor profile'**
  String get vendorProfileTitle;

  /// No description provided for @vendorProfilePersonalSection.
  ///
  /// In en, this message translates to:
  /// **'Personal information'**
  String get vendorProfilePersonalSection;

  /// No description provided for @vendorProfileBusinessSection.
  ///
  /// In en, this message translates to:
  /// **'Business information'**
  String get vendorProfileBusinessSection;

  /// No description provided for @vendorProfileAttachmentsSection.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get vendorProfileAttachmentsSection;

  /// No description provided for @vendorProfileStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get vendorProfileStatusLabel;

  /// No description provided for @vendorProfileBusinessEmpty.
  ///
  /// In en, this message translates to:
  /// **'Complete your business profile'**
  String get vendorProfileBusinessEmpty;

  /// No description provided for @vendorProfileChangeAvatar.
  ///
  /// In en, this message translates to:
  /// **'Change avatar'**
  String get vendorProfileChangeAvatar;

  /// No description provided for @vendorProfileChooseGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get vendorProfileChooseGallery;

  /// No description provided for @vendorProfileChooseCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get vendorProfileChooseCamera;

  /// No description provided for @vendorProfileSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get vendorProfileSaveButton;

  /// No description provided for @vendorProfileLogoutButton.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get vendorProfileLogoutButton;

  /// No description provided for @vendorProfileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get vendorProfileSaved;

  /// No description provided for @vendorProfileNoChanges.
  ///
  /// In en, this message translates to:
  /// **'No changes to save'**
  String get vendorProfileNoChanges;

  /// No description provided for @vendorProfileAvatarSaved.
  ///
  /// In en, this message translates to:
  /// **'Avatar updated'**
  String get vendorProfileAvatarSaved;

  /// No description provided for @vendorProfileAttachmentSaved.
  ///
  /// In en, this message translates to:
  /// **'Attachment uploaded'**
  String get vendorProfileAttachmentSaved;

  /// No description provided for @vendorProfileAttachmentDeleted.
  ///
  /// In en, this message translates to:
  /// **'Attachment deleted'**
  String get vendorProfileAttachmentDeleted;

  /// No description provided for @vendorProfileAddAttachment.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get vendorProfileAddAttachment;

  /// No description provided for @vendorProfileNoAttachments.
  ///
  /// In en, this message translates to:
  /// **'No attachments yet. Add images that help companies validate your profile.'**
  String get vendorProfileNoAttachments;

  /// No description provided for @vendorProfileDeleteAttachmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete attachment?'**
  String get vendorProfileDeleteAttachmentTitle;

  /// No description provided for @vendorProfileDeleteAttachmentMessage.
  ///
  /// In en, this message translates to:
  /// **'This removes the file from your profile.'**
  String get vendorProfileDeleteAttachmentMessage;

  /// No description provided for @vendorProfileDeleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get vendorProfileDeleteButton;

  /// No description provided for @vendorProfileErrorTaxIdConflict.
  ///
  /// In en, this message translates to:
  /// **'That Tax ID is already registered.'**
  String get vendorProfileErrorTaxIdConflict;

  /// No description provided for @vendorProfileErrorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You cannot update this profile right now.'**
  String get vendorProfileErrorForbidden;

  /// No description provided for @vendorProfileErrorInvalidFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a valid image file.'**
  String get vendorProfileErrorInvalidFile;

  /// No description provided for @vendorLinksTitle.
  ///
  /// In en, this message translates to:
  /// **'Activate your vendor profile'**
  String get vendorLinksTitle;

  /// No description provided for @vendorLinksCompaniesTab.
  ///
  /// In en, this message translates to:
  /// **'Companies'**
  String get vendorLinksCompaniesTab;

  /// No description provided for @vendorLinksInvitesTab.
  ///
  /// In en, this message translates to:
  /// **'Invites'**
  String get vendorLinksInvitesTab;

  /// No description provided for @vendorLinksDirectoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Request access'**
  String get vendorLinksDirectoryTitle;

  /// No description provided for @vendorLinksDirectorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find active Yosbal companies and ask to work with them.'**
  String get vendorLinksDirectorySubtitle;

  /// No description provided for @vendorLinksInvitesTitle.
  ///
  /// In en, this message translates to:
  /// **'Pending invitations'**
  String get vendorLinksInvitesTitle;

  /// No description provided for @vendorLinksInvitesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Accept invitations from companies that already invited you.'**
  String get vendorLinksInvitesSubtitle;

  /// No description provided for @vendorLinksSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search companies'**
  String get vendorLinksSearchLabel;

  /// No description provided for @vendorLinksRequestAccessButton.
  ///
  /// In en, this message translates to:
  /// **'Request access'**
  String get vendorLinksRequestAccessButton;

  /// Title for the dialog used to request a link with a subscriber
  ///
  /// In en, this message translates to:
  /// **'Request access to {companyName}'**
  String vendorLinksRequestDialogTitle(String companyName);

  /// No description provided for @vendorLinksRequestMessageLabel.
  ///
  /// In en, this message translates to:
  /// **'Message (optional)'**
  String get vendorLinksRequestMessageLabel;

  /// No description provided for @vendorLinksSendRequestButton.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get vendorLinksSendRequestButton;

  /// No description provided for @vendorLinksCancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get vendorLinksCancelButton;

  /// No description provided for @vendorLinksRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. The company will review it.'**
  String get vendorLinksRequestSent;

  /// No description provided for @vendorLinksInviteAccepted.
  ///
  /// In en, this message translates to:
  /// **'Invitation accepted. Your vendor profile is active.'**
  String get vendorLinksInviteAccepted;

  /// No description provided for @vendorLinksInviteCancelled.
  ///
  /// In en, this message translates to:
  /// **'Invitation cancelled.'**
  String get vendorLinksInviteCancelled;

  /// No description provided for @vendorLinksNoCompaniesTitle.
  ///
  /// In en, this message translates to:
  /// **'No companies found'**
  String get vendorLinksNoCompaniesTitle;

  /// No description provided for @vendorLinksNoCompaniesMessage.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or come back later.'**
  String get vendorLinksNoCompaniesMessage;

  /// No description provided for @vendorLinksNoInvitesTitle.
  ///
  /// In en, this message translates to:
  /// **'No pending invites'**
  String get vendorLinksNoInvitesTitle;

  /// No description provided for @vendorLinksNoInvitesMessage.
  ///
  /// In en, this message translates to:
  /// **'When a company invites you, it will appear here.'**
  String get vendorLinksNoInvitesMessage;

  /// No description provided for @vendorLinksInvitePendingLabel.
  ///
  /// In en, this message translates to:
  /// **'Invitation pending'**
  String get vendorLinksInvitePendingLabel;

  /// No description provided for @vendorLinksAcceptButton.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get vendorLinksAcceptButton;

  /// No description provided for @vendorLinksRejectButton.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get vendorLinksRejectButton;

  /// No description provided for @vendorLinksEnterButton.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get vendorLinksEnterButton;

  /// No description provided for @vendorLinksActiveRequired.
  ///
  /// In en, this message translates to:
  /// **'You need an active company link to enter.'**
  String get vendorLinksActiveRequired;

  /// No description provided for @vendorLinksBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Link a company first'**
  String get vendorLinksBlockedTitle;

  /// No description provided for @vendorLinksBlockedHint.
  ///
  /// In en, this message translates to:
  /// **'Request access above or check the Invites tab.'**
  String get vendorLinksBlockedHint;

  /// No description provided for @vendorLinksPendingRequests.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You have 1 pending request} other{You have {count} pending requests}}'**
  String vendorLinksPendingRequests(int count);

  /// No description provided for @vendorLinksReadyMessage.
  ///
  /// In en, this message translates to:
  /// **'Your vendor profile is active. You can enter now.'**
  String get vendorLinksReadyMessage;

  /// No description provided for @vendorLinksVerifying.
  ///
  /// In en, this message translates to:
  /// **'Checking your link…'**
  String get vendorLinksVerifying;

  /// No description provided for @vendorLinksVerifyError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t verify your link. Check your connection.'**
  String get vendorLinksVerifyError;

  /// No description provided for @vendorLinksRetryButton.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get vendorLinksRetryButton;

  /// No description provided for @vendorLinksCompanyFallback.
  ///
  /// In en, this message translates to:
  /// **'Yosbal company'**
  String get vendorLinksCompanyFallback;

  /// No description provided for @vendorLinksStatusNone.
  ///
  /// In en, this message translates to:
  /// **'No link'**
  String get vendorLinksStatusNone;

  /// No description provided for @vendorLinksStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get vendorLinksStatusPending;

  /// No description provided for @vendorLinksStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Linked'**
  String get vendorLinksStatusActive;

  /// No description provided for @vendorLinksStatusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get vendorLinksStatusSuspended;

  /// No description provided for @vendorLinksStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get vendorLinksStatusRejected;

  /// No description provided for @vendorLinksStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get vendorLinksStatusCancelled;

  /// No description provided for @vendorLinksStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get vendorLinksStatusUnknown;

  /// No description provided for @vendorLinksErrorUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Sign in again.'**
  String get vendorLinksErrorUnauthorized;

  /// No description provided for @vendorLinksErrorConflict.
  ///
  /// In en, this message translates to:
  /// **'There is already an active or pending request.'**
  String get vendorLinksErrorConflict;

  /// No description provided for @vendorLinksErrorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You cannot perform this action right now.'**
  String get vendorLinksErrorForbidden;

  /// No description provided for @vendorSelectCompanyTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a company'**
  String get vendorSelectCompanyTitle;

  /// No description provided for @vendorSelectCompanySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select the company you want to work with now. Your dashboard will show only that company\'s projects and tasks.'**
  String get vendorSelectCompanySubtitle;

  /// No description provided for @vendorSelectCompanyActiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Active connection'**
  String get vendorSelectCompanyActiveLabel;

  /// No description provided for @vendorSelectCompanyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No active companies'**
  String get vendorSelectCompanyEmptyTitle;

  /// No description provided for @vendorSelectCompanyEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Accept an invitation or request access before entering your dashboard.'**
  String get vendorSelectCompanyEmptyMessage;

  /// No description provided for @dashboardNoProjects.
  ///
  /// In en, this message translates to:
  /// **'You have no assigned contracts with this company yet.'**
  String get dashboardNoProjects;

  /// No description provided for @dashboardErrorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have access to this company, or the company is not available.'**
  String get dashboardErrorForbidden;

  /// No description provided for @dashboardErrorNotFound.
  ///
  /// In en, this message translates to:
  /// **'Your vendor profile is not registered in this company yet.'**
  String get dashboardErrorNotFound;

  /// No description provided for @dashboardErrorUnknown.
  ///
  /// In en, this message translates to:
  /// **'We could not load your dashboard. Try again.'**
  String get dashboardErrorUnknown;

  /// No description provided for @dashboardLoadingMoreContracts.
  ///
  /// In en, this message translates to:
  /// **'Loading more contracts…'**
  String get dashboardLoadingMoreContracts;

  /// No description provided for @projectStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get projectStatusDraft;

  /// No description provided for @projectStatusPendingApproval.
  ///
  /// In en, this message translates to:
  /// **'Pending approval'**
  String get projectStatusPendingApproval;

  /// No description provided for @projectStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get projectStatusActive;

  /// No description provided for @projectStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get projectStatusInProgress;

  /// No description provided for @projectStatusOnHold.
  ///
  /// In en, this message translates to:
  /// **'On hold'**
  String get projectStatusOnHold;

  /// No description provided for @projectStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get projectStatusCompleted;

  /// No description provided for @projectStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get projectStatusPending;

  /// No description provided for @projectStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get projectStatusCancelled;

  /// No description provided for @projectStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get projectStatusUnknown;

  /// No description provided for @contractStatusActionAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get contractStatusActionAccept;

  /// No description provided for @contractStatusActionReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get contractStatusActionReject;

  /// No description provided for @contractStatusActionStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get contractStatusActionStart;

  /// No description provided for @contractStatusActionComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get contractStatusActionComplete;

  /// No description provided for @contractStatusCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get contractStatusCancel;

  /// No description provided for @contractStatusConfirmAcceptTitle.
  ///
  /// In en, this message translates to:
  /// **'Accept contract?'**
  String get contractStatusConfirmAcceptTitle;

  /// No description provided for @contractStatusConfirmRejectTitle.
  ///
  /// In en, this message translates to:
  /// **'Reject contract?'**
  String get contractStatusConfirmRejectTitle;

  /// No description provided for @contractStatusConfirmStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Start work?'**
  String get contractStatusConfirmStartTitle;

  /// No description provided for @contractStatusConfirmCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark as completed?'**
  String get contractStatusConfirmCompleteTitle;

  /// No description provided for @contractStatusDecisionTitle.
  ///
  /// In en, this message translates to:
  /// **'Accept or reject?'**
  String get contractStatusDecisionTitle;

  /// Confirmación al cambiar el estado de un contrato
  ///
  /// In en, this message translates to:
  /// **'This will update \"{name}\".'**
  String contractStatusConfirmMessage(String name);

  /// No description provided for @contractStatusSuccessAccepted.
  ///
  /// In en, this message translates to:
  /// **'Contract accepted.'**
  String get contractStatusSuccessAccepted;

  /// No description provided for @contractStatusSuccessRejected.
  ///
  /// In en, this message translates to:
  /// **'Contract rejected.'**
  String get contractStatusSuccessRejected;

  /// No description provided for @contractStatusSuccessStarted.
  ///
  /// In en, this message translates to:
  /// **'Work started.'**
  String get contractStatusSuccessStarted;

  /// No description provided for @contractStatusSuccessCompleted.
  ///
  /// In en, this message translates to:
  /// **'Contract completed.'**
  String get contractStatusSuccessCompleted;

  /// No description provided for @contractStatusErrorInvalidTransition.
  ///
  /// In en, this message translates to:
  /// **'That status change is not allowed.'**
  String get contractStatusErrorInvalidTransition;

  /// No description provided for @contractStatusErrorUnknown.
  ///
  /// In en, this message translates to:
  /// **'We could not update the contract. Try again.'**
  String get contractStatusErrorUnknown;

  /// No description provided for @contractStatusSwipeHintBoth.
  ///
  /// In en, this message translates to:
  /// **'Swipe left to accept · right to reject'**
  String get contractStatusSwipeHintBoth;

  /// No description provided for @contractStatusSwipeHintForward.
  ///
  /// In en, this message translates to:
  /// **'Swipe left to update status'**
  String get contractStatusSwipeHintForward;

  /// No description provided for @contractStatusDraftHint.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the company to send it for approval'**
  String get contractStatusDraftHint;

  /// No description provided for @contractDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Contract detail'**
  String get contractDetailTitle;

  /// No description provided for @contractDetailCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get contractDetailCustomer;

  /// No description provided for @contractDetailClients.
  ///
  /// In en, this message translates to:
  /// **'Clients and locations'**
  String get contractDetailClients;

  /// No description provided for @contractDetailClientsHint.
  ///
  /// In en, this message translates to:
  /// **'Select a client or location to see its pending services.'**
  String get contractDetailClientsHint;

  /// No description provided for @contractDetailPendingServices.
  ///
  /// In en, this message translates to:
  /// **'Pending services'**
  String get contractDetailPendingServices;

  /// No description provided for @contractDetailOtherServices.
  ///
  /// In en, this message translates to:
  /// **'Other services'**
  String get contractDetailOtherServices;

  /// No description provided for @contractDetailNoPendingServices.
  ///
  /// In en, this message translates to:
  /// **'There are no pending services at this location.'**
  String get contractDetailNoPendingServices;

  /// No description provided for @contractDetailSiteNotFound.
  ///
  /// In en, this message translates to:
  /// **'We could not find that location in the contract.'**
  String get contractDetailSiteNotFound;

  /// No description provided for @contractDetailSitePendingCount.
  ///
  /// In en, this message translates to:
  /// **'{pending} pending of {total}'**
  String contractDetailSitePendingCount(int pending, int total);

  /// No description provided for @contractDetailServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get contractDetailServices;

  /// No description provided for @contractDetailTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get contractDetailTotal;

  /// No description provided for @contractDetailDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get contractDetailDates;

  /// No description provided for @contractDetailOpenPdf.
  ///
  /// In en, this message translates to:
  /// **'Open PDF'**
  String get contractDetailOpenPdf;

  /// No description provided for @contractDetailOpenMap.
  ///
  /// In en, this message translates to:
  /// **'View on map'**
  String get contractDetailOpenMap;

  /// No description provided for @contractDetailNoAddress.
  ///
  /// In en, this message translates to:
  /// **'No address available'**
  String get contractDetailNoAddress;

  /// No description provided for @contractDetailNoDetails.
  ///
  /// In en, this message translates to:
  /// **'This contract has no services yet.'**
  String get contractDetailNoDetails;

  /// No description provided for @contractDetailServiceFallback.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get contractDetailServiceFallback;

  /// No description provided for @contractDetailServiceStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get contractDetailServiceStatusPending;

  /// No description provided for @contractDetailServiceStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get contractDetailServiceStatusInProgress;

  /// No description provided for @contractDetailServiceStatusDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get contractDetailServiceStatusDelivered;

  /// No description provided for @contractDetailServiceStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get contractDetailServiceStatusCancelled;

  /// No description provided for @contractDetailServiceActionStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get contractDetailServiceActionStart;

  /// No description provided for @contractDetailServiceActionDeliver.
  ///
  /// In en, this message translates to:
  /// **'Deliver'**
  String get contractDetailServiceActionDeliver;

  /// No description provided for @contractDetailServiceActionReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get contractDetailServiceActionReject;

  /// No description provided for @contractDetailServiceStatusUpdated.
  ///
  /// In en, this message translates to:
  /// **'Service status updated.'**
  String get contractDetailServiceStatusUpdated;

  /// No description provided for @contractDetailServiceStatusSection.
  ///
  /// In en, this message translates to:
  /// **'Service status'**
  String get contractDetailServiceStatusSection;

  /// No description provided for @contractDetailServiceStatusLockedHint.
  ///
  /// In en, this message translates to:
  /// **'Accept the contract to change each service\'s status.'**
  String get contractDetailServiceStatusLockedHint;

  /// No description provided for @contractDetailPriceLockedHint.
  ///
  /// In en, this message translates to:
  /// **'Prices can\'t be edited while the contract is in this state.'**
  String get contractDetailPriceLockedHint;

  /// No description provided for @contractDetailEditPriceButton.
  ///
  /// In en, this message translates to:
  /// **'Edit unit price'**
  String get contractDetailEditPriceButton;

  /// No description provided for @contractDetailEditPrice.
  ///
  /// In en, this message translates to:
  /// **'Edit final price'**
  String get contractDetailEditPrice;

  /// No description provided for @contractDetailUnitPrice.
  ///
  /// In en, this message translates to:
  /// **'Unit price'**
  String get contractDetailUnitPrice;

  /// No description provided for @contractDetailQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get contractDetailQuantity;

  /// No description provided for @contractDetailSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get contractDetailSubtotal;

  /// No description provided for @contractDetailSavePrice.
  ///
  /// In en, this message translates to:
  /// **'Save price'**
  String get contractDetailSavePrice;

  /// No description provided for @contractDetailPriceUpdated.
  ///
  /// In en, this message translates to:
  /// **'Price updated.'**
  String get contractDetailPriceUpdated;

  /// No description provided for @contractDetailErrorInvalidPrice.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid price.'**
  String get contractDetailErrorInvalidPrice;

  /// No description provided for @contractDetailEvidenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo evidence'**
  String get contractDetailEvidenceTitle;

  /// No description provided for @contractDetailBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get contractDetailBefore;

  /// No description provided for @contractDetailAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get contractDetailAfter;

  /// No description provided for @contractDetailNoEvidence.
  ///
  /// In en, this message translates to:
  /// **'No photos yet.'**
  String get contractDetailNoEvidence;

  /// No description provided for @contractDetailAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get contractDetailAddPhoto;

  /// No description provided for @contractDetailTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get contractDetailTakePhoto;

  /// No description provided for @contractDetailGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get contractDetailGallery;

  /// No description provided for @contractDetailImageLimit.
  ///
  /// In en, this message translates to:
  /// **'Each evidence section supports up to 50 photos.'**
  String get contractDetailImageLimit;

  /// No description provided for @contractDetailCommentsLabel.
  ///
  /// In en, this message translates to:
  /// **'Service comments'**
  String get contractDetailCommentsLabel;

  /// No description provided for @contractDetailSaveEvidence.
  ///
  /// In en, this message translates to:
  /// **'Save evidence'**
  String get contractDetailSaveEvidence;

  /// No description provided for @contractDetailEvidenceSaved.
  ///
  /// In en, this message translates to:
  /// **'Evidence updated.'**
  String get contractDetailEvidenceSaved;

  /// No description provided for @contractDetailEvidenceLockedHint.
  ///
  /// In en, this message translates to:
  /// **'You can\'t modify evidence or extras while the contract is in this state.'**
  String get contractDetailEvidenceLockedHint;

  /// No description provided for @contractDetailExtrasTitle.
  ///
  /// In en, this message translates to:
  /// **'Extra services'**
  String get contractDetailExtrasTitle;

  /// No description provided for @contractDetailAddExtra.
  ///
  /// In en, this message translates to:
  /// **'Add extra service'**
  String get contractDetailAddExtra;

  /// No description provided for @contractDetailEditExtra.
  ///
  /// In en, this message translates to:
  /// **'Edit extra'**
  String get contractDetailEditExtra;

  /// No description provided for @contractDetailDeleteExtra.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get contractDetailDeleteExtra;

  /// No description provided for @contractDetailSaveExtra.
  ///
  /// In en, this message translates to:
  /// **'Save extra'**
  String get contractDetailSaveExtra;

  /// No description provided for @contractDetailNoExtras.
  ///
  /// In en, this message translates to:
  /// **'No extra services yet.'**
  String get contractDetailNoExtras;

  /// No description provided for @contractDetailExtraFallback.
  ///
  /// In en, this message translates to:
  /// **'Extra service'**
  String get contractDetailExtraFallback;

  /// No description provided for @contractDetailExtraServiceLabel.
  ///
  /// In en, this message translates to:
  /// **'Extra service'**
  String get contractDetailExtraServiceLabel;

  /// No description provided for @contractDetailExtraSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search extra service'**
  String get contractDetailExtraSearchLabel;

  /// No description provided for @contractDetailExtraSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No extras match your search.'**
  String get contractDetailExtraSearchEmpty;

  /// No description provided for @contractDetailExtraDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Short description'**
  String get contractDetailExtraDescriptionLabel;

  /// No description provided for @contractDetailExtraPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get contractDetailExtraPriceLabel;

  /// No description provided for @contractDetailExtraPriceHint.
  ///
  /// In en, this message translates to:
  /// **'The extra price is informational and does not change the contract total.'**
  String get contractDetailExtraPriceHint;

  /// No description provided for @contractDetailExtraCatalogEmpty.
  ///
  /// In en, this message translates to:
  /// **'This company has no active extra services.'**
  String get contractDetailExtraCatalogEmpty;

  /// No description provided for @contractDetailExtraCatalogError.
  ///
  /// In en, this message translates to:
  /// **'We could not load the extra services catalog.'**
  String get contractDetailExtraCatalogError;

  /// No description provided for @contractDetailExtraLimit.
  ///
  /// In en, this message translates to:
  /// **'Each service supports up to 20 extras.'**
  String get contractDetailExtraLimit;

  /// No description provided for @contractDetailExtraLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Extra limit reached'**
  String get contractDetailExtraLimitReached;

  /// No description provided for @contractDetailExtraAdded.
  ///
  /// In en, this message translates to:
  /// **'Extra service added.'**
  String get contractDetailExtraAdded;

  /// No description provided for @contractDetailExtraUpdated.
  ///
  /// In en, this message translates to:
  /// **'Extra service updated.'**
  String get contractDetailExtraUpdated;

  /// No description provided for @contractDetailExtraDeleted.
  ///
  /// In en, this message translates to:
  /// **'Extra service deleted.'**
  String get contractDetailExtraDeleted;

  /// No description provided for @contractDetailExtraDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete extra service?'**
  String get contractDetailExtraDeleteTitle;

  /// No description provided for @contractDetailUploadProgress.
  ///
  /// In en, this message translates to:
  /// **'Uploading {uploaded} of {total}'**
  String contractDetailUploadProgress(int uploaded, int total);

  /// No description provided for @scheduleSectionPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get scheduleSectionPending;

  /// No description provided for @scheduleSectionActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get scheduleSectionActive;

  /// No description provided for @scheduleSectionCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get scheduleSectionCompleted;

  /// No description provided for @scheduleSectionRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get scheduleSectionRejected;

  /// No description provided for @scheduleFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get scheduleFilterAll;

  /// No description provided for @scheduleFilterPending.
  ///
  /// In en, this message translates to:
  /// **'Pending approval'**
  String get scheduleFilterPending;

  /// No description provided for @scheduleUnscheduled.
  ///
  /// In en, this message translates to:
  /// **'Unscheduled'**
  String get scheduleUnscheduled;

  /// No description provided for @scheduleDayTasksTitle.
  ///
  /// In en, this message translates to:
  /// **'Day\'s tasks'**
  String get scheduleDayTasksTitle;

  /// No description provided for @scheduleUnscheduledTitle.
  ///
  /// In en, this message translates to:
  /// **'Unscheduled contracts'**
  String get scheduleUnscheduledTitle;

  /// No description provided for @scheduleNoUnscheduled.
  ///
  /// In en, this message translates to:
  /// **'No unscheduled contracts.'**
  String get scheduleNoUnscheduled;

  /// No description provided for @scheduleNoTasksForDay.
  ///
  /// In en, this message translates to:
  /// **'No tasks scheduled for this day.'**
  String get scheduleNoTasksForDay;

  /// No description provided for @scheduleNoPendingForDay.
  ///
  /// In en, this message translates to:
  /// **'No contracts pending approval for this day.'**
  String get scheduleNoPendingForDay;

  /// Cantidad de tareas del día seleccionado
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No tasks} =1{1 task} other{{count} tasks}}'**
  String scheduleTaskCount(int count);

  /// No description provided for @homeAssignedContracts.
  ///
  /// In en, this message translates to:
  /// **'Assigned contracts'**
  String get homeAssignedContracts;

  /// Total assigned contracts under the active contracts metric
  ///
  /// In en, this message translates to:
  /// **'{count} total'**
  String homeContractsTotal(int count);

  /// Saludo del header del home
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}'**
  String homeGreeting(String name);

  /// Subtítulo del header del home con la fecha actual
  ///
  /// In en, this message translates to:
  /// **'Your operation at a glance · {date}'**
  String homeSummary(DateTime date);

  /// No description provided for @homeActiveProjects.
  ///
  /// In en, this message translates to:
  /// **'Active contracts'**
  String get homeActiveProjects;

  /// Variación mensual bajo la métrica de contratos activos
  ///
  /// In en, this message translates to:
  /// **'+{count} this month'**
  String homeDeltaThisMonth(int count);

  /// No description provided for @homePendingContracts.
  ///
  /// In en, this message translates to:
  /// **'Pending contracts'**
  String get homePendingContracts;

  /// Contratos rechazados/cancelados bajo la métrica de pendientes
  ///
  /// In en, this message translates to:
  /// **'{count} rejected'**
  String homeRejectedCount(int count);

  /// No description provided for @homeTasksToday.
  ///
  /// In en, this message translates to:
  /// **'Tasks today'**
  String get homeTasksToday;

  /// Cantidad de tareas críticas bajo la métrica de tareas (dashboard estático)
  ///
  /// In en, this message translates to:
  /// **'{count} critical'**
  String homeCriticalCount(int count);

  /// Etiqueta dentro del anillo de avance
  ///
  /// In en, this message translates to:
  /// **'PROGRESS'**
  String get homeProgressLabel;

  /// No description provided for @homeCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get homeCompleted;

  /// No description provided for @homeInProgress.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get homeInProgress;

  /// No description provided for @homePending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get homePending;

  /// No description provided for @homeMyProjects.
  ///
  /// In en, this message translates to:
  /// **'My contracts'**
  String get homeMyProjects;

  /// No description provided for @homeStageShell.
  ///
  /// In en, this message translates to:
  /// **'Shell work'**
  String get homeStageShell;

  /// No description provided for @homeStageStructure.
  ///
  /// In en, this message translates to:
  /// **'Structure'**
  String get homeStageStructure;

  /// No description provided for @homeStageFinishes.
  ///
  /// In en, this message translates to:
  /// **'Finishes'**
  String get homeStageFinishes;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navPanel.
  ///
  /// In en, this message translates to:
  /// **'Panel'**
  String get navPanel;

  /// No description provided for @navCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get navSchedule;

  /// No description provided for @navMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get navMessages;

  /// No description provided for @navAiChat.
  ///
  /// In en, this message translates to:
  /// **'AI Chat'**
  String get navAiChat;

  /// Título del encabezado de la pestaña de agenda del vendor
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get scheduleHeaderTitle;

  /// Subtítulo del encabezado de la pestaña de agenda del vendor
  ///
  /// In en, this message translates to:
  /// **'Your contracts by status'**
  String get scheduleHeaderSubtitle;

  /// No description provided for @scheduleSectionToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get scheduleSectionToday;

  /// No description provided for @scheduleSectionUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get scheduleSectionUpcoming;

  /// No description provided for @scheduleStatusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get scheduleStatusConfirmed;

  /// No description provided for @scheduleStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get scheduleStatusPending;

  /// Título del encabezado de la pestaña de mensajería del vendor
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messagingHeaderTitle;

  /// Subtítulo del encabezado de la pestaña de mensajería del vendor
  ///
  /// In en, this message translates to:
  /// **'Chat with your clients and team'**
  String get messagingHeaderSubtitle;

  /// No description provided for @aiChatConversationsTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Maintenance Chat'**
  String get aiChatConversationsTitle;

  /// No description provided for @aiChatConversationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask for help with paint, repairs, cleaning, resurfacing, electrical safety, and field decisions.'**
  String get aiChatConversationsSubtitle;

  /// No description provided for @aiChatNewConversation.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get aiChatNewConversation;

  /// No description provided for @aiChatUntitledConversation.
  ///
  /// In en, this message translates to:
  /// **'New conversation'**
  String get aiChatUntitledConversation;

  /// No description provided for @aiChatEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Start your first AI chat'**
  String get aiChatEmptyTitle;

  /// No description provided for @aiChatEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Use the assistant for maintenance steps, material estimates, safety checks, or troubleshooting in the field.'**
  String get aiChatEmptyMessage;

  /// No description provided for @aiChatDeleteConversationTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete conversation?'**
  String get aiChatDeleteConversationTitle;

  /// No description provided for @aiChatDeleteConversationMessage.
  ///
  /// In en, this message translates to:
  /// **'This removes the conversation and its messages.'**
  String get aiChatDeleteConversationMessage;

  /// No description provided for @aiChatConversationDeleted.
  ///
  /// In en, this message translates to:
  /// **'Conversation deleted.'**
  String get aiChatConversationDeleted;

  /// No description provided for @aiChatMessageCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No messages yet} =1{1 message} other{{count} messages}}'**
  String aiChatMessageCount(int count);

  /// No description provided for @aiChatSafetyDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'AI recommendations are for guidance only. Major electrical, plumbing, HVAC, lead/asbestos, or hazardous work requires a licensed professional.'**
  String get aiChatSafetyDisclaimer;

  /// No description provided for @aiChatRetryMessage.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get aiChatRetryMessage;

  /// No description provided for @aiChatTyping.
  ///
  /// In en, this message translates to:
  /// **'Writing…'**
  String get aiChatTyping;

  /// No description provided for @aiChatInputHint.
  ///
  /// In en, this message translates to:
  /// **'Ask about a maintenance task…'**
  String get aiChatInputHint;

  /// No description provided for @aiChatSendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get aiChatSendMessage;

  /// No description provided for @aiChatErrorInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check your message and try again.'**
  String get aiChatErrorInvalid;

  /// No description provided for @aiChatErrorForbidden.
  ///
  /// In en, this message translates to:
  /// **'Your vendor account cannot use the assistant right now.'**
  String get aiChatErrorForbidden;

  /// No description provided for @aiChatErrorNotFound.
  ///
  /// In en, this message translates to:
  /// **'We could not find that conversation.'**
  String get aiChatErrorNotFound;

  /// No description provided for @aiChatErrorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'You reached today’s AI message limit. Try again tomorrow.'**
  String get aiChatErrorRateLimited;

  /// No description provided for @aiChatErrorUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The AI assistant is not available right now.'**
  String get aiChatErrorUnavailable;

  /// No description provided for @aiChatWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'How can I help on this job?'**
  String get aiChatWelcomeTitle;

  /// No description provided for @aiChatWelcomeMessage.
  ///
  /// In en, this message translates to:
  /// **'Describe the problem, surface, material, or safety concern. The assistant will answer with practical steps.'**
  String get aiChatWelcomeMessage;

  /// No description provided for @aiChatPromptPaint.
  ///
  /// In en, this message translates to:
  /// **'What paint should I use for a humid bathroom?'**
  String get aiChatPromptPaint;

  /// No description provided for @aiChatPromptMold.
  ///
  /// In en, this message translates to:
  /// **'How do I prepare a wall with mold before painting?'**
  String get aiChatPromptMold;

  /// No description provided for @aiChatPromptResurfacing.
  ///
  /// In en, this message translates to:
  /// **'Guide me through resurfacing a fiberglass bathtub.'**
  String get aiChatPromptResurfacing;

  /// No description provided for @aiChatAttachImage.
  ///
  /// In en, this message translates to:
  /// **'Attach image'**
  String get aiChatAttachImage;

  /// No description provided for @aiChatChooseGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get aiChatChooseGallery;

  /// No description provided for @aiChatChooseCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get aiChatChooseCamera;

  /// No description provided for @aiChatRemoveImage.
  ///
  /// In en, this message translates to:
  /// **'Remove image'**
  String get aiChatRemoveImage;

  /// No description provided for @aiChatImageLimit.
  ///
  /// In en, this message translates to:
  /// **'You can attach up to 3 images per message.'**
  String get aiChatImageLimit;

  /// No description provided for @aiChatImageTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That image is too large. Choose an image under 10 MB.'**
  String get aiChatImageTooLarge;

  /// No description provided for @aiChatImageUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Use a JPEG, PNG, GIF, or WebP image.'**
  String get aiChatImageUnsupported;

  /// No description provided for @aiChatHoldToTalk.
  ///
  /// In en, this message translates to:
  /// **'Hold to talk'**
  String get aiChatHoldToTalk;

  /// No description provided for @aiChatReleaseToStop.
  ///
  /// In en, this message translates to:
  /// **'Release to stop'**
  String get aiChatReleaseToStop;

  /// No description provided for @aiChatStartDictation.
  ///
  /// In en, this message translates to:
  /// **'Start dictation'**
  String get aiChatStartDictation;

  /// No description provided for @aiChatStopDictation.
  ///
  /// In en, this message translates to:
  /// **'Stop dictation'**
  String get aiChatStopDictation;

  /// No description provided for @aiChatListening.
  ///
  /// In en, this message translates to:
  /// **'Listening'**
  String get aiChatListening;

  /// No description provided for @aiChatMicPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is required to dictate a message.'**
  String get aiChatMicPermissionDenied;

  /// No description provided for @aiChatSpeechUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition is not available on this device.'**
  String get aiChatSpeechUnavailable;

  /// Botón de cierre del modal global de feedback
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get feedbackOk;

  /// Título por defecto del feedback de éxito
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get feedbackSuccessTitle;

  /// Título por defecto del feedback de error
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get feedbackErrorTitle;

  /// Título por defecto del feedback de advertencia
  ///
  /// In en, this message translates to:
  /// **'Attention'**
  String get feedbackWarningTitle;

  /// Título por defecto del feedback informativo
  ///
  /// In en, this message translates to:
  /// **'Notice'**
  String get feedbackInfoTitle;

  /// Placeholder del buscador de la lista de conversaciones
  ///
  /// In en, this message translates to:
  /// **'Search conversations'**
  String get chatSearchConversationsHint;

  /// Título del estado vacío de la lista de conversaciones
  ///
  /// In en, this message translates to:
  /// **'No conversations yet'**
  String get chatEmptyConversationsTitle;

  /// Ayuda del estado vacío de la lista de conversaciones
  ///
  /// In en, this message translates to:
  /// **'Start a chat with someone on your team using the + button.'**
  String get chatEmptyConversationsHint;

  /// Estado vacío al buscar conversaciones sin coincidencias
  ///
  /// In en, this message translates to:
  /// **'No conversations match your search.'**
  String get chatNoResults;

  /// Título cuando no hay empresa ACTIVE seleccionada para chatear
  ///
  /// In en, this message translates to:
  /// **'Select a company'**
  String get chatNoCompanyTitle;

  /// Ayuda cuando no hay empresa ACTIVE seleccionada para chatear
  ///
  /// In en, this message translates to:
  /// **'Pick a company you\'re linked to before starting a chat.'**
  String get chatNoCompanyHint;

  /// Título del sheet para iniciar un chat y tooltip del botón +
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get chatNewChat;

  /// Placeholder del buscador de usuarios del sheet nuevo chat
  ///
  /// In en, this message translates to:
  /// **'Search by name or email'**
  String get chatSearchUsersHint;

  /// Estado vacío de la búsqueda de usuarios
  ///
  /// In en, this message translates to:
  /// **'No users found'**
  String get chatNoUsersFound;

  /// Subtítulo de presencia cuando el otro usuario está en línea
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get chatOnline;

  /// Subtítulo cuando el otro usuario está escribiendo
  ///
  /// In en, this message translates to:
  /// **'typing…'**
  String get chatTyping;

  /// Placeholder del campo de texto del composer
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get chatMessageHint;

  /// Separador de día para mensajes de hoy
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get chatToday;

  /// Separador de día y hora relativa para ayer
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get chatYesterday;

  /// Texto del último mensaje cuando solo contiene imágenes
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get chatPhotoLabel;

  /// Aviso cuando el envío de un mensaje falla
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the message.'**
  String get chatSendFailed;

  /// Acción para reintentar un mensaje fallido
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get chatRetry;

  /// Acción para descartar un mensaje fallido
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get chatDiscard;

  /// Banner mientras el socket del chat se reconecta
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get chatReconnecting;

  /// Banner cuando el servidor rechaza la sesión del chat
  ///
  /// In en, this message translates to:
  /// **'Chat isn\'t available for this account.'**
  String get chatUnavailable;

  /// Estado de error al cargar conversaciones o mensajes
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the chat.'**
  String get chatErrorLoading;

  /// Error al abrir una conversación inexistente o ajena
  ///
  /// In en, this message translates to:
  /// **'This conversation is not available.'**
  String get chatConversationNotFound;

  /// Estado vacío de una conversación sin mensajes
  ///
  /// In en, this message translates to:
  /// **'Say hi to start the conversation.'**
  String get chatStartOfConversation;

  /// No description provided for @navPayroll.
  ///
  /// In en, this message translates to:
  /// **'Payroll'**
  String get navPayroll;

  /// No description provided for @payrollHeaderTitle.
  ///
  /// In en, this message translates to:
  /// **'Payroll & Payments'**
  String get payrollHeaderTitle;

  /// No description provided for @payrollHeaderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track your earnings and payments'**
  String get payrollHeaderSubtitle;

  /// No description provided for @payrollStatTotalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total Paid'**
  String get payrollStatTotalPaid;

  /// No description provided for @payrollStatPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get payrollStatPending;

  /// No description provided for @payrollStatNext.
  ///
  /// In en, this message translates to:
  /// **'Next Payment'**
  String get payrollStatNext;

  /// No description provided for @payrollFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get payrollFilterAll;

  /// No description provided for @payrollFilterPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get payrollFilterPaid;

  /// No description provided for @payrollFilterPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get payrollFilterPending;

  /// No description provided for @payrollFilterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get payrollFilterOverdue;

  /// No description provided for @payrollEmptyState.
  ///
  /// In en, this message translates to:
  /// **'No payments found'**
  String get payrollEmptyState;

  /// No description provided for @payrollDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment Detail'**
  String get payrollDetailTitle;

  /// No description provided for @payrollDetailAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get payrollDetailAmount;

  /// No description provided for @payrollDetailStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get payrollDetailStatus;

  /// No description provided for @payrollDetailDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get payrollDetailDate;

  /// No description provided for @payrollDetailDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due Date'**
  String get payrollDetailDueDate;

  /// No description provided for @payrollDetailPaymentDate.
  ///
  /// In en, this message translates to:
  /// **'Payment Date'**
  String get payrollDetailPaymentDate;

  /// No description provided for @payrollDetailReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get payrollDetailReference;

  /// No description provided for @payrollDetailContract.
  ///
  /// In en, this message translates to:
  /// **'Contract / Project'**
  String get payrollDetailContract;

  /// No description provided for @payrollDetailInvoiceAction.
  ///
  /// In en, this message translates to:
  /// **'Download Receipt'**
  String get payrollDetailInvoiceAction;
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
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
