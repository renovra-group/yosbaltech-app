// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get loginWelcome => 'Welcome';

  @override
  String get loginSubtitle => 'Sign in to continue';

  @override
  String get chooseProfile => 'Choose your profile';

  @override
  String get roleCustomer => 'Customer';

  @override
  String get roleVendor => 'Vendor';

  @override
  String get roleAdmin => 'Admin';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get forgotPassword => 'Forgot Password?';

  @override
  String get loginTitle => 'Login';

  @override
  String get loginButton => 'Login';

  @override
  String get emailRequired => 'Enter your email';

  @override
  String get emailInvalid => 'Enter a valid email';

  @override
  String get passwordRequired => 'Enter your password';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get termsOfUse => 'Terms of Use (EULA)';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get continueWithApple => 'Continue with Apple';

  @override
  String get orDivider => 'or';

  @override
  String get noAccountPrompt => 'Don\'t have an account?';

  @override
  String get signUpLink => 'Sign up';

  @override
  String get vendorRegisterTitle => 'Create your vendor account';

  @override
  String get vendorRegisterSubtitle =>
      'Use your personal details to create manual access';

  @override
  String get vendorRegisterManualFlowTitle =>
      'Manual registration with verification';

  @override
  String get vendorRegisterManualFlowDescription =>
      'We will send you a 6-digit code. Then you can request activation with a Yosbal company.';

  @override
  String get businessNameLabel => 'Business name (optional)';

  @override
  String get businessNameRequired => 'Enter your business name';

  @override
  String get contactFirstNameLabel => 'First name';

  @override
  String get contactFirstNameRequired => 'Enter your first name';

  @override
  String get contactLastNameLabel => 'Last name';

  @override
  String get contactLastNameRequired => 'Enter your last name';

  @override
  String get phoneLabel => 'Phone';

  @override
  String get phoneRequired => 'Enter your phone number';

  @override
  String get taxIdLabel => 'Tax ID (optional)';

  @override
  String get passwordMinLength => 'Password must be at least 8 characters';

  @override
  String get registerButton => 'Create account';

  @override
  String get haveAccountPrompt => 'Already have an account?';

  @override
  String get signInLink => 'Sign in';

  @override
  String get verifyEmailTitle => 'Verify your email';

  @override
  String verifyEmailSubtitle(String email) {
    return 'We sent a 6-digit code to $email';
  }

  @override
  String get otpLabel => 'Verification code';

  @override
  String get otpRequired => 'Enter the code';

  @override
  String get otpInvalidLength => 'The code has 6 digits';

  @override
  String get verifyButton => 'Verify';

  @override
  String get resendOtpButton => 'Resend code';

  @override
  String resendOtpCooldown(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get otpResent => 'We sent you a new code';

  @override
  String get registrationSuccess =>
      'Account created. Verify your email to continue.';

  @override
  String get errorInvalidCredentials => 'Incorrect email or password';

  @override
  String get errorInvalidOtp => 'Invalid or expired code';

  @override
  String get errorRateLimited => 'Too many attempts. Try again later.';

  @override
  String get errorEmailTaken => 'That email is already registered';

  @override
  String get errorSessionExpired => 'Your session expired. Sign in again.';

  @override
  String get errorNetwork => 'Connection error. Check your internet.';

  @override
  String get errorUnknown => 'Something went wrong. Try again.';

  @override
  String get vendorProfileOpen => 'Open vendor profile';

  @override
  String get vendorProfileTitle => 'Vendor profile';

  @override
  String get vendorProfilePersonalSection => 'Personal information';

  @override
  String get vendorProfileBusinessSection => 'Business information';

  @override
  String get vendorProfileAttachmentsSection => 'Attachments';

  @override
  String get vendorProfileStatusLabel => 'Status';

  @override
  String get vendorProfileBusinessEmpty => 'Complete your business profile';

  @override
  String get vendorProfileChangeAvatar => 'Change avatar';

  @override
  String get vendorProfileChooseGallery => 'Choose from gallery';

  @override
  String get vendorProfileChooseCamera => 'Take a photo';

  @override
  String get vendorProfileSaveButton => 'Save changes';

  @override
  String get vendorProfileLogoutButton => 'Sign out';

  @override
  String get vendorProfileSaved => 'Profile updated';

  @override
  String get vendorProfileNoChanges => 'No changes to save';

  @override
  String get vendorProfileAvatarSaved => 'Avatar updated';

  @override
  String get vendorProfileAttachmentSaved => 'Attachment uploaded';

  @override
  String get vendorProfileAttachmentDeleted => 'Attachment deleted';

  @override
  String get vendorProfileAddAttachment => 'Add';

  @override
  String get vendorProfileNoAttachments =>
      'No attachments yet. Add images that help companies validate your profile.';

  @override
  String get vendorProfileDeleteAttachmentTitle => 'Delete attachment?';

  @override
  String get vendorProfileDeleteAttachmentMessage =>
      'This removes the file from your profile.';

  @override
  String get vendorProfileDeleteButton => 'Delete';

  @override
  String get vendorProfileErrorTaxIdConflict =>
      'That Tax ID is already registered.';

  @override
  String get vendorProfileErrorForbidden =>
      'You cannot update this profile right now.';

  @override
  String get vendorProfileErrorInvalidFile => 'Choose a valid image file.';

  @override
  String get vendorLinksTitle => 'Activate your vendor profile';

  @override
  String get vendorLinksCompaniesTab => 'Companies';

  @override
  String get vendorLinksInvitesTab => 'Invites';

  @override
  String get vendorLinksDirectoryTitle => 'Request access';

  @override
  String get vendorLinksDirectorySubtitle =>
      'Find active Yosbal companies and ask to work with them.';

  @override
  String get vendorLinksInvitesTitle => 'Pending invitations';

  @override
  String get vendorLinksInvitesSubtitle =>
      'Accept invitations from companies that already invited you.';

  @override
  String get vendorLinksSearchLabel => 'Search companies';

  @override
  String get vendorLinksRequestAccessButton => 'Request access';

  @override
  String vendorLinksRequestDialogTitle(String companyName) {
    return 'Request access to $companyName';
  }

  @override
  String get vendorLinksRequestMessageLabel => 'Message (optional)';

  @override
  String get vendorLinksSendRequestButton => 'Send request';

  @override
  String get vendorLinksCancelButton => 'Cancel';

  @override
  String get vendorLinksRequestSent =>
      'Request sent. The company will review it.';

  @override
  String get vendorLinksInviteAccepted =>
      'Invitation accepted. Your vendor profile is active.';

  @override
  String get vendorLinksInviteCancelled => 'Invitation cancelled.';

  @override
  String get vendorLinksNoCompaniesTitle => 'No companies found';

  @override
  String get vendorLinksNoCompaniesMessage =>
      'Try a different search or come back later.';

  @override
  String get vendorLinksNoInvitesTitle => 'No pending invites';

  @override
  String get vendorLinksNoInvitesMessage =>
      'When a company invites you, it will appear here.';

  @override
  String get vendorLinksInvitePendingLabel => 'Invitation pending';

  @override
  String get vendorLinksAcceptButton => 'Accept';

  @override
  String get vendorLinksRejectButton => 'Reject';

  @override
  String get vendorLinksEnterButton => 'Enter';

  @override
  String get vendorLinksActiveRequired =>
      'You need an active company link to enter.';

  @override
  String get vendorLinksBlockedTitle => 'Link a company first';

  @override
  String get vendorLinksBlockedHint =>
      'Request access above or check the Invites tab.';

  @override
  String vendorLinksPendingRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You have $count pending requests',
      one: 'You have 1 pending request',
    );
    return '$_temp0';
  }

  @override
  String get vendorLinksReadyMessage =>
      'Your vendor profile is active. You can enter now.';

  @override
  String get vendorLinksVerifying => 'Checking your link…';

  @override
  String get vendorLinksVerifyError =>
      'We couldn\'t verify your link. Check your connection.';

  @override
  String get vendorLinksRetryButton => 'Try again';

  @override
  String get vendorLinksCompanyFallback => 'Yosbal company';

  @override
  String get vendorLinksStatusNone => 'No link';

  @override
  String get vendorLinksStatusPending => 'Pending';

  @override
  String get vendorLinksStatusActive => 'Linked';

  @override
  String get vendorLinksStatusSuspended => 'Suspended';

  @override
  String get vendorLinksStatusRejected => 'Rejected';

  @override
  String get vendorLinksStatusCancelled => 'Cancelled';

  @override
  String get vendorLinksStatusUnknown => 'Unknown';

  @override
  String get vendorLinksErrorUnauthorized =>
      'Your session expired. Sign in again.';

  @override
  String get vendorLinksErrorConflict =>
      'There is already an active or pending request.';

  @override
  String get vendorLinksErrorForbidden =>
      'You cannot perform this action right now.';

  @override
  String get vendorSelectCompanyTitle => 'Choose a company';

  @override
  String get vendorSelectCompanySubtitle =>
      'Select the company you want to work with now. Your dashboard will show only that company\'s projects and tasks.';

  @override
  String get vendorSelectCompanyActiveLabel => 'Active connection';

  @override
  String get vendorSelectCompanyEmptyTitle => 'No active companies';

  @override
  String get vendorSelectCompanyEmptyMessage =>
      'Accept an invitation or request access before entering your dashboard.';

  @override
  String get dashboardNoProjects =>
      'You have no assigned contracts with this company yet.';

  @override
  String get dashboardErrorForbidden =>
      'You do not have access to this company, or the company is not available.';

  @override
  String get dashboardErrorNotFound =>
      'Your vendor profile is not registered in this company yet.';

  @override
  String get dashboardErrorUnknown =>
      'We could not load your dashboard. Try again.';

  @override
  String get dashboardLoadingMoreContracts => 'Loading more contracts…';

  @override
  String get projectStatusDraft => 'Draft';

  @override
  String get projectStatusPendingApproval => 'Pending approval';

  @override
  String get projectStatusActive => 'Active';

  @override
  String get projectStatusInProgress => 'In progress';

  @override
  String get projectStatusOnHold => 'On hold';

  @override
  String get projectStatusCompleted => 'Completed';

  @override
  String get projectStatusPending => 'Pending';

  @override
  String get projectStatusCancelled => 'Cancelled';

  @override
  String get projectStatusUnknown => 'Unknown';

  @override
  String get contractStatusActionAccept => 'Accept';

  @override
  String get contractStatusActionReject => 'Reject';

  @override
  String get contractStatusActionStart => 'Start';

  @override
  String get contractStatusActionComplete => 'Complete';

  @override
  String get contractStatusCancel => 'Cancel';

  @override
  String get contractStatusConfirmAcceptTitle => 'Accept contract?';

  @override
  String get contractStatusConfirmRejectTitle => 'Reject contract?';

  @override
  String get contractStatusConfirmStartTitle => 'Start work?';

  @override
  String get contractStatusConfirmCompleteTitle => 'Mark as completed?';

  @override
  String get contractStatusDecisionTitle => 'Accept or reject?';

  @override
  String contractStatusConfirmMessage(String name) {
    return 'This will update \"$name\".';
  }

  @override
  String get contractStatusSuccessAccepted => 'Contract accepted.';

  @override
  String get contractStatusSuccessRejected => 'Contract rejected.';

  @override
  String get contractStatusSuccessStarted => 'Work started.';

  @override
  String get contractStatusSuccessCompleted => 'Contract completed.';

  @override
  String get contractStatusErrorInvalidTransition =>
      'That status change is not allowed.';

  @override
  String get contractStatusErrorUnknown =>
      'We could not update the contract. Try again.';

  @override
  String get contractStatusSwipeHintBoth =>
      'Swipe left to accept · right to reject';

  @override
  String get contractStatusSwipeHintForward => 'Swipe left to update status';

  @override
  String get contractStatusDraftHint =>
      'Waiting for the company to send it for approval';

  @override
  String get contractDetailTitle => 'Contract detail';

  @override
  String get contractDetailCustomer => 'Customer';

  @override
  String get contractDetailClients => 'Clients and locations';

  @override
  String get contractDetailClientsHint =>
      'Select a client or location to see its pending services.';

  @override
  String get contractDetailPendingServices => 'Pending services';

  @override
  String get contractDetailOtherServices => 'Other services';

  @override
  String get contractDetailNoPendingServices =>
      'There are no pending services at this location.';

  @override
  String get contractDetailSiteNotFound =>
      'We could not find that location in the contract.';

  @override
  String contractDetailSitePendingCount(int pending, int total) {
    return '$pending pending of $total';
  }

  @override
  String get contractDetailServices => 'Services';

  @override
  String get contractDetailTotal => 'Total';

  @override
  String get contractDetailDates => 'Dates';

  @override
  String get contractDetailOpenPdf => 'Open PDF';

  @override
  String get contractDetailOpenMap => 'View on map';

  @override
  String get contractDetailNoAddress => 'No address available';

  @override
  String get contractDetailNoDetails => 'This contract has no services yet.';

  @override
  String get contractDetailServiceFallback => 'Service';

  @override
  String get contractDetailServiceStatusPending => 'Pending';

  @override
  String get contractDetailServiceStatusInProgress => 'In progress';

  @override
  String get contractDetailServiceStatusDelivered => 'Delivered';

  @override
  String get contractDetailServiceStatusCancelled => 'Cancelled';

  @override
  String get contractDetailServiceActionStart => 'Start';

  @override
  String get contractDetailServiceActionDeliver => 'Deliver';

  @override
  String get contractDetailServiceActionReject => 'Reject';

  @override
  String get contractDetailServiceStatusUpdated => 'Service status updated.';

  @override
  String get contractDetailServiceStatusSection => 'Service status';

  @override
  String get contractDetailServiceStatusLockedHint =>
      'Accept the contract to change each service\'s status.';

  @override
  String get contractDetailPriceLockedHint =>
      'Prices can\'t be edited while the contract is in this state.';

  @override
  String get contractDetailEditPriceButton => 'Edit unit price';

  @override
  String get contractDetailEditPrice => 'Edit final price';

  @override
  String get contractDetailUnitPrice => 'Unit price';

  @override
  String get contractDetailQuantity => 'Quantity';

  @override
  String get contractDetailSubtotal => 'Subtotal';

  @override
  String get contractDetailSavePrice => 'Save price';

  @override
  String get contractDetailPriceUpdated => 'Price updated.';

  @override
  String get contractDetailErrorInvalidPrice => 'Enter a valid price.';

  @override
  String get contractDetailEvidenceTitle => 'Photo evidence';

  @override
  String get contractDetailBefore => 'Before';

  @override
  String get contractDetailAfter => 'After';

  @override
  String get contractDetailNoEvidence => 'No photos yet.';

  @override
  String get contractDetailAddPhoto => 'Add photo';

  @override
  String get contractDetailTakePhoto => 'Take a photo';

  @override
  String get contractDetailGallery => 'Choose from gallery';

  @override
  String get contractDetailImageLimit =>
      'Each evidence section supports up to 50 photos.';

  @override
  String get contractDetailCommentsLabel => 'Service comments';

  @override
  String get contractDetailSaveEvidence => 'Save evidence';

  @override
  String get contractDetailEvidenceSaved => 'Evidence updated.';

  @override
  String get contractDetailEvidenceLockedHint =>
      'You can\'t modify evidence or extras while the contract is in this state.';

  @override
  String get contractDetailExtrasTitle => 'Extra services';

  @override
  String get contractDetailAddExtra => 'Add extra service';

  @override
  String get contractDetailEditExtra => 'Edit extra';

  @override
  String get contractDetailDeleteExtra => 'Delete';

  @override
  String get contractDetailSaveExtra => 'Save extra';

  @override
  String get contractDetailNoExtras => 'No extra services yet.';

  @override
  String get contractDetailExtraFallback => 'Extra service';

  @override
  String get contractDetailExtraServiceLabel => 'Extra service';

  @override
  String get contractDetailExtraSearchLabel => 'Search extra service';

  @override
  String get contractDetailExtraSearchEmpty => 'No extras match your search.';

  @override
  String get contractDetailExtraDescriptionLabel => 'Short description';

  @override
  String get contractDetailExtraPriceLabel => 'Price';

  @override
  String get contractDetailExtraPriceHint =>
      'The extra price is informational and does not change the contract total.';

  @override
  String get contractDetailExtraCatalogEmpty =>
      'This company has no active extra services.';

  @override
  String get contractDetailExtraCatalogError =>
      'We could not load the extra services catalog.';

  @override
  String get contractDetailExtraLimit =>
      'Each service supports up to 20 extras.';

  @override
  String get contractDetailExtraLimitReached => 'Extra limit reached';

  @override
  String get contractDetailExtraAdded => 'Extra service added.';

  @override
  String get contractDetailExtraUpdated => 'Extra service updated.';

  @override
  String get contractDetailExtraDeleted => 'Extra service deleted.';

  @override
  String get contractDetailExtraDeleteTitle => 'Delete extra service?';

  @override
  String contractDetailUploadProgress(int uploaded, int total) {
    return 'Uploading $uploaded of $total';
  }

  @override
  String get scheduleSectionPending => 'Pending';

  @override
  String get scheduleSectionActive => 'Active';

  @override
  String get scheduleSectionCompleted => 'Completed';

  @override
  String get scheduleSectionRejected => 'Rejected';

  @override
  String get scheduleFilterAll => 'All';

  @override
  String get scheduleFilterPending => 'Pending approval';

  @override
  String get scheduleUnscheduled => 'Unscheduled';

  @override
  String get scheduleDayTasksTitle => 'Day\'s tasks';

  @override
  String get scheduleUnscheduledTitle => 'Unscheduled contracts';

  @override
  String get scheduleNoUnscheduled => 'No unscheduled contracts.';

  @override
  String get scheduleNoTasksForDay => 'No tasks scheduled for this day.';

  @override
  String get scheduleNoPendingForDay =>
      'No contracts pending approval for this day.';

  @override
  String scheduleTaskCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
      zero: 'No tasks',
    );
    return '$_temp0';
  }

  @override
  String get homeAssignedContracts => 'Assigned contracts';

  @override
  String homeContractsTotal(int count) {
    return '$count total';
  }

  @override
  String homeGreeting(String name) {
    return 'Hi, $name';
  }

  @override
  String homeSummary(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Your operation at a glance · $dateString';
  }

  @override
  String get homeActiveProjects => 'Active contracts';

  @override
  String homeDeltaThisMonth(int count) {
    return '+$count this month';
  }

  @override
  String get homePendingContracts => 'Pending contracts';

  @override
  String homeRejectedCount(int count) {
    return '$count rejected';
  }

  @override
  String get homeTasksToday => 'Tasks today';

  @override
  String homeCriticalCount(int count) {
    return '$count critical';
  }

  @override
  String get homeProgressLabel => 'PROGRESS';

  @override
  String get homeCompleted => 'Completed';

  @override
  String get homeInProgress => 'Active';

  @override
  String get homePending => 'Pending';

  @override
  String get homeMyProjects => 'My contracts';

  @override
  String get homeStageShell => 'Shell work';

  @override
  String get homeStageStructure => 'Structure';

  @override
  String get homeStageFinishes => 'Finishes';

  @override
  String get navHome => 'Home';

  @override
  String get navPanel => 'Panel';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navSettings => 'Settings';

  @override
  String get navSchedule => 'Schedule';

  @override
  String get navMessages => 'Messages';

  @override
  String get navAiChat => 'AI Chat';

  @override
  String get scheduleHeaderTitle => 'Schedule';

  @override
  String get scheduleHeaderSubtitle => 'Your contracts by status';

  @override
  String get scheduleSectionToday => 'Today';

  @override
  String get scheduleSectionUpcoming => 'Upcoming';

  @override
  String get scheduleStatusConfirmed => 'Confirmed';

  @override
  String get scheduleStatusPending => 'Pending';

  @override
  String get messagingHeaderTitle => 'Messages';

  @override
  String get messagingHeaderSubtitle => 'Chat with your clients and team';

  @override
  String get aiChatConversationsTitle => 'AI Maintenance Chat';

  @override
  String get aiChatConversationsSubtitle =>
      'Ask for help with paint, repairs, cleaning, resurfacing, electrical safety, and field decisions.';

  @override
  String get aiChatNewConversation => 'New chat';

  @override
  String get aiChatUntitledConversation => 'New conversation';

  @override
  String get aiChatEmptyTitle => 'Start your first AI chat';

  @override
  String get aiChatEmptyMessage =>
      'Use the assistant for maintenance steps, material estimates, safety checks, or troubleshooting in the field.';

  @override
  String get aiChatDeleteConversationTitle => 'Delete conversation?';

  @override
  String get aiChatDeleteConversationMessage =>
      'This removes the conversation and its messages.';

  @override
  String get aiChatConversationDeleted => 'Conversation deleted.';

  @override
  String aiChatMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
      zero: 'No messages yet',
    );
    return '$_temp0';
  }

  @override
  String get aiChatSafetyDisclaimer =>
      'AI recommendations are for guidance only. Major electrical, plumbing, HVAC, lead/asbestos, or hazardous work requires a licensed professional.';

  @override
  String get aiChatRetryMessage => 'Retry';

  @override
  String get aiChatTyping => 'Writing…';

  @override
  String get aiChatInputHint => 'Ask about a maintenance task…';

  @override
  String get aiChatSendMessage => 'Send message';

  @override
  String get aiChatErrorInvalid => 'Check your message and try again.';

  @override
  String get aiChatErrorForbidden =>
      'Your vendor account cannot use the assistant right now.';

  @override
  String get aiChatErrorNotFound => 'We could not find that conversation.';

  @override
  String get aiChatErrorRateLimited =>
      'You reached today’s AI message limit. Try again tomorrow.';

  @override
  String get aiChatErrorUnavailable =>
      'The AI assistant is not available right now.';

  @override
  String get aiChatWelcomeTitle => 'How can I help on this job?';

  @override
  String get aiChatWelcomeMessage =>
      'Describe the problem, surface, material, or safety concern. The assistant will answer with practical steps.';

  @override
  String get aiChatPromptPaint =>
      'What paint should I use for a humid bathroom?';

  @override
  String get aiChatPromptMold =>
      'How do I prepare a wall with mold before painting?';

  @override
  String get aiChatPromptResurfacing =>
      'Guide me through resurfacing a fiberglass bathtub.';

  @override
  String get aiChatAttachImage => 'Attach image';

  @override
  String get aiChatChooseGallery => 'Choose from gallery';

  @override
  String get aiChatChooseCamera => 'Take a photo';

  @override
  String get aiChatRemoveImage => 'Remove image';

  @override
  String get aiChatImageLimit => 'You can attach up to 3 images per message.';

  @override
  String get aiChatImageTooLarge =>
      'That image is too large. Choose an image under 10 MB.';

  @override
  String get aiChatImageUnsupported => 'Use a JPEG, PNG, GIF, or WebP image.';

  @override
  String get aiChatHoldToTalk => 'Hold to talk';

  @override
  String get aiChatReleaseToStop => 'Release to stop';

  @override
  String get aiChatStartDictation => 'Start dictation';

  @override
  String get aiChatStopDictation => 'Stop dictation';

  @override
  String get aiChatListening => 'Listening';

  @override
  String get aiChatMicPermissionDenied =>
      'Microphone permission is required to dictate a message.';

  @override
  String get aiChatSpeechUnavailable =>
      'Speech recognition is not available on this device.';

  @override
  String get feedbackOk => 'Got it';

  @override
  String get feedbackSuccessTitle => 'Success';

  @override
  String get feedbackErrorTitle => 'Something went wrong';

  @override
  String get feedbackWarningTitle => 'Attention';

  @override
  String get feedbackInfoTitle => 'Notice';

  @override
  String get chatSearchConversationsHint => 'Search conversations';

  @override
  String get chatEmptyConversationsTitle => 'No conversations yet';

  @override
  String get chatEmptyConversationsHint =>
      'Start a chat with someone on your team using the + button.';

  @override
  String get chatNoResults => 'No conversations match your search.';

  @override
  String get chatNoCompanyTitle => 'Select a company';

  @override
  String get chatNoCompanyHint =>
      'Pick a company you\'re linked to before starting a chat.';

  @override
  String get chatNewChat => 'New chat';

  @override
  String get chatSearchUsersHint => 'Search by name or email';

  @override
  String get chatNoUsersFound => 'No users found';

  @override
  String get chatOnline => 'Online';

  @override
  String get chatTyping => 'typing…';

  @override
  String get chatMessageHint => 'Message';

  @override
  String get chatToday => 'Today';

  @override
  String get chatYesterday => 'Yesterday';

  @override
  String get chatPhotoLabel => 'Photo';

  @override
  String get chatSendFailed => 'Couldn\'t send the message.';

  @override
  String get chatRetry => 'Retry';

  @override
  String get chatDiscard => 'Discard';

  @override
  String get chatReconnecting => 'Reconnecting…';

  @override
  String get chatUnavailable => 'Chat isn\'t available for this account.';

  @override
  String get chatErrorLoading => 'Couldn\'t load the chat.';

  @override
  String get chatConversationNotFound => 'This conversation is not available.';

  @override
  String get chatStartOfConversation => 'Say hi to start the conversation.';

  @override
  String get navPayroll => 'Payroll';

  @override
  String get payrollHeaderTitle => 'Payroll & Payments';

  @override
  String get payrollHeaderSubtitle => 'Track your earnings and payments';

  @override
  String get payrollStatTotalPaid => 'Total Paid';

  @override
  String get payrollStatPending => 'Pending';

  @override
  String get payrollStatNext => 'Next Payment';

  @override
  String get payrollFilterAll => 'All';

  @override
  String get payrollFilterPaid => 'Paid';

  @override
  String get payrollFilterPending => 'Pending';

  @override
  String get payrollFilterOverdue => 'Overdue';

  @override
  String get payrollEmptyState => 'No payments found';

  @override
  String get payrollDetailTitle => 'Payment Detail';

  @override
  String get payrollDetailAmount => 'Amount';

  @override
  String get payrollDetailStatus => 'Status';

  @override
  String get payrollDetailDate => 'Date';

  @override
  String get payrollDetailDueDate => 'Due Date';

  @override
  String get payrollDetailPaymentDate => 'Payment Date';

  @override
  String get payrollDetailReference => 'Reference';

  @override
  String get payrollDetailContract => 'Contract / Project';

  @override
  String get payrollDetailInvoiceAction => 'Download Receipt';
}
