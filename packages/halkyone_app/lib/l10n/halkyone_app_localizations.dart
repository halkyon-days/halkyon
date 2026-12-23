import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'halkyone_app_localizations_de.dart';
import 'halkyone_app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of HalkyonAppLocalizations
/// returned by `HalkyonAppLocalizations.of(context)`.
///
/// Applications need to include `HalkyonAppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/halkyone_app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: HalkyonAppLocalizations.localizationsDelegates,
///   supportedLocales: HalkyonAppLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the HalkyonAppLocalizations.supportedLocales
/// property.
abstract class HalkyonAppLocalizations {
  HalkyonAppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static HalkyonAppLocalizations of(BuildContext context) {
    return Localizations.of<HalkyonAppLocalizations>(
      context,
      HalkyonAppLocalizations,
    )!;
  }

  static const LocalizationsDelegate<HalkyonAppLocalizations> delegate =
      _HalkyonAppLocalizationsDelegate();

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
    Locale('de'),
    Locale('en'),
    Locale('en', 'GB'),
    Locale('en', 'US'),
  ];

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// Screen readers hear it for the wordmark on the first start.
  ///
  /// In en, this message translates to:
  /// **'Welcome to {app}'**
  String instanceWelcome(String app);

  /// No description provided for @instanceBuiltInTagline.
  ///
  /// In en, this message translates to:
  /// **'Comes with the app'**
  String get instanceBuiltInTagline;

  /// No description provided for @instanceAnother.
  ///
  /// In en, this message translates to:
  /// **'Another instance'**
  String get instanceAnother;

  /// No description provided for @instanceAnotherTagline.
  ///
  /// In en, this message translates to:
  /// **'Enter its address'**
  String get instanceAnotherTagline;

  /// No description provided for @instanceAddress.
  ///
  /// In en, this message translates to:
  /// **'Instance address'**
  String get instanceAddress;

  /// No description provided for @instanceAddressInvalid.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t an address.'**
  String get instanceAddressInvalid;

  /// No description provided for @instanceAddressInsecure.
  ///
  /// In en, this message translates to:
  /// **'{app} reaches instances over HTTPS only, so that nobody on the way reads or changes what it sends. Ask for the instance\'s HTTPS address.'**
  String instanceAddressInsecure(String app);

  /// No description provided for @instanceInsecure.
  ///
  /// In en, this message translates to:
  /// **'{name} is reached over plain HTTP, where anyone on the way could read and change what {app} sends, so {app} no longer opens it. Its account stays on {name} and on this device. Use another instance, or remove it from this device.'**
  String instanceInsecure(String name, String app);

  /// No description provided for @instanceInsecureUseAnother.
  ///
  /// In en, this message translates to:
  /// **'Use another instance'**
  String get instanceInsecureUseAnother;

  /// No description provided for @instanceInsecureRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from this device'**
  String get instanceInsecureRemove;

  /// No description provided for @instanceAddressRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the address of an instance.'**
  String get instanceAddressRequired;

  /// The browser didn't grant the reading companion the instance chosen.
  ///
  /// In en, this message translates to:
  /// **'{app} can use {name} once you allow it to reach it.'**
  String instanceAccessRefused(String app, String name);

  /// No description provided for @instanceContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get instanceContinue;

  /// No description provided for @instanceUnreachable.
  ///
  /// In en, this message translates to:
  /// **'No instance of {app} answers at {name}.'**
  String instanceUnreachable(String app, String name);

  /// No description provided for @instanceUseBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Use {name}'**
  String instanceUseBuiltIn(String name);

  /// Holds an app older than its instance works with
  ///
  /// In en, this message translates to:
  /// **'This version of {app} is too old for {instance}. Update it to go on: nothing on this device is lost.'**
  String appTooOld(String app, String instance);

  /// Asks the instance again whether it works with this build
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get appTooOldCheckAgain;

  /// No description provided for @instanceOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the app on {name}.'**
  String instanceOpenFailed(String name);

  /// No description provided for @instanceDataAndBackupsIn.
  ///
  /// In en, this message translates to:
  /// **'Data and backups: {place}'**
  String instanceDataAndBackupsIn(String place);

  /// No description provided for @instanceDataIn.
  ///
  /// In en, this message translates to:
  /// **'Data: {place}'**
  String instanceDataIn(String place);

  /// No description provided for @instanceBackupsIn.
  ///
  /// In en, this message translates to:
  /// **'Backups: {place}'**
  String instanceBackupsIn(String place);

  /// No description provided for @instanceNoBackups.
  ///
  /// In en, this message translates to:
  /// **'No backups'**
  String get instanceNoBackups;

  /// No description provided for @instanceEuropeanUnion.
  ///
  /// In en, this message translates to:
  /// **'European Union'**
  String get instanceEuropeanUnion;

  /// A country of the European Union, where an instance keeps data: Germany (EU).
  ///
  /// In en, this message translates to:
  /// **'{country} (EU)'**
  String instanceCountryInEu(String country);

  /// A state or region with its country, where an instance keeps data: California, United States.
  ///
  /// In en, this message translates to:
  /// **'{subdivision}, {country}'**
  String instanceSubdivisionOf(String subdivision, String country);

  /// No description provided for @accountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accountsTitle;

  /// No description provided for @accountAdd.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get accountAdd;

  /// No description provided for @accountAddSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the instance for the account to add.'**
  String get accountAddSubtitle;

  /// No description provided for @accountSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get accountSignedIn;

  /// No description provided for @accountRemoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove account'**
  String get accountRemoveTooltip;

  /// No description provided for @accountRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove account?'**
  String get accountRemoveTitle;

  /// No description provided for @accountRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'Removes the account on {name} from this device, with all the device holds of it. What it synced stays on {name}: sign in there again to have it.'**
  String accountRemoveMessage(String name);

  /// No description provided for @accountRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get accountRemoveConfirm;

  /// No description provided for @accountSignedInOn.
  ///
  /// In en, this message translates to:
  /// **'Signed in on {instance}'**
  String accountSignedInOn(String instance);

  /// No description provided for @accountSwitch.
  ///
  /// In en, this message translates to:
  /// **'Switch account'**
  String get accountSwitch;

  /// No description provided for @accountSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// No description provided for @accountDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDelete;

  /// No description provided for @accountDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get accountDeleteTitle;

  /// No description provided for @accountSignOutFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign out on this device. Try again.'**
  String get accountSignOutFailed;

  /// The box on the browser's sign-in screens and the switch in Settings (ADR 0046, D14)
  ///
  /// In en, this message translates to:
  /// **'Keep me signed in'**
  String get keepSignedIn;

  /// Below Keep me signed in: how long the session is kept
  ///
  /// In en, this message translates to:
  /// **'In this browser, until you sign out'**
  String get keepSignedInDetail;

  /// No description provided for @keepSignedInFailed.
  ///
  /// In en, this message translates to:
  /// **'This browser couldn\'t keep you signed in.'**
  String get keepSignedInFailed;

  /// No description provided for @accountDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete your account: the instance wasn\'t reached. Try again.'**
  String get accountDeleteFailed;

  /// About names the project every app is part of (Halkyon Days' ADR 0045, D1). Halkyon Days is a name: never translated.
  ///
  /// In en, this message translates to:
  /// **'Part of Halkyon Days'**
  String get aboutPartOf;

  /// No description provided for @aboutSourceCode.
  ///
  /// In en, this message translates to:
  /// **'The source of what this instance runs:'**
  String get aboutSourceCode;

  /// No description provided for @aboutSourceUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach this instance to ask where its source is.'**
  String get aboutSourceUnreachable;

  /// About, in the browser: the SHA-256 of the running web build's list of files, which the release's notes publish, to compare them (Halkyon's ADR 0046, D2).
  ///
  /// In en, this message translates to:
  /// **'This build\'s hash, as its release publishes it:'**
  String get aboutBuildHash;

  /// About: copies what went wrong lately in the app (kept on the device alone), with its name, version and platform, for the person to send when asked.
  ///
  /// In en, this message translates to:
  /// **'Copy diagnostics'**
  String get aboutCopyDiagnostics;

  /// About: the copy button once it copied the diagnostics.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get aboutCopied;

  /// No description provided for @sessionUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the server.'**
  String get sessionUnreachable;

  /// No description provided for @personDataFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this device\'s data.'**
  String get personDataFailed;

  /// No description provided for @startSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get startSignedOut;

  /// No description provided for @startOn.
  ///
  /// In en, this message translates to:
  /// **'Start on {instance}:'**
  String startOn(String instance);

  /// No description provided for @startOtherInstance.
  ///
  /// In en, this message translates to:
  /// **'Use another instance'**
  String get startOtherInstance;

  /// On the start screen, where the instance offers no password sign-in, the only way in (ADR 0020, D4; Halkyon's ADR 0055): nobody can make an account there.
  ///
  /// In en, this message translates to:
  /// **'{instance} offers no way to create an account.'**
  String startNoWay(String instance);

  /// On the start screen, where new accounts wait for the operator's approval (Halkyon's ADR 0021, D19).
  ///
  /// In en, this message translates to:
  /// **'New accounts on {instance} wait until its operator approves them.'**
  String startSignUpsApproved(String instance);

  /// On the start screen, where the operator takes no new accounts (D19); Create an account is gone.
  ///
  /// In en, this message translates to:
  /// **'{instance} takes no new accounts: sign in with yours.'**
  String startSignUpsClosed(String instance);

  /// No description provided for @syncTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncTitle;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncStateSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncStateSyncing;

  /// No description provided for @syncStateSynced.
  ///
  /// In en, this message translates to:
  /// **'Everything synced'**
  String get syncStateSynced;

  /// No description provided for @syncStateFailing.
  ///
  /// In en, this message translates to:
  /// **'Sync is failing'**
  String get syncStateFailing;

  /// No description provided for @syncStateNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get syncStateNotYet;

  /// No description provided for @syncStateMismatch.
  ///
  /// In en, this message translates to:
  /// **'This app can\'t sync with {server}'**
  String syncStateMismatch(String server);

  /// No description provided for @syncMismatchDetail.
  ///
  /// In en, this message translates to:
  /// **'Update the app. If it is up to date, the server needs an update. What you do meanwhile stays on this device and syncs afterwards.'**
  String get syncMismatchDetail;

  /// No description provided for @syncLastCompleted.
  ///
  /// In en, this message translates to:
  /// **'Last completed at {time}'**
  String syncLastCompleted(String time);

  /// No description provided for @syncLastFailed.
  ///
  /// In en, this message translates to:
  /// **'Last attempt failed at {time}'**
  String syncLastFailed(String time);

  /// No description provided for @syncNoRunYet.
  ///
  /// In en, this message translates to:
  /// **'No sync has completed since the app started'**
  String get syncNoRunYet;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waits to sync} other{{count} changes wait to sync}}'**
  String syncPending(int count);

  /// No description provided for @syncTroubleLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync needs attention'**
  String get syncTroubleLabel;

  /// No description provided for @syncMismatchBanner.
  ///
  /// In en, this message translates to:
  /// **'This app can\'t sync with {server} any more. Update it to keep syncing.'**
  String syncMismatchBanner(String server);

  /// No description provided for @syncMismatchMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get syncMismatchMore;

  /// No description provided for @startSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get startSignIn;

  /// No description provided for @startCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get startCreateAccount;

  /// On the wait screen of a new account (D31), under its handle.
  ///
  /// In en, this message translates to:
  /// **'Your account waits until the operator of {instance} approves it.'**
  String waitWaiting(String instance);

  /// On the wait screen of a suspended account (D31).
  ///
  /// In en, this message translates to:
  /// **'The operator of {instance} has suspended your account. Only they can lift it.'**
  String waitSuspended(String instance);

  /// On the wait screen once the account is approved (D31), above Sign in.
  ///
  /// In en, this message translates to:
  /// **'The operator of {instance} has approved your account. Sign in once more, as you did before.'**
  String waitApproved(String instance);

  /// On the wait screen once the instance knows the wait no more: refused, past its 14 days, or its pass past its 30 (D31).
  ///
  /// In en, this message translates to:
  /// **'This sign-up has ended: the operator of {instance} refused it, or it waited too long.'**
  String waitEnded(String instance);

  /// The button of an ended wait: the start screen.
  ///
  /// In en, this message translates to:
  /// **'Back to the start'**
  String get waitBack;

  /// Above the four words the operator reads out for the person to match (D33).
  ///
  /// In en, this message translates to:
  /// **'Matching code'**
  String get waitMatchingCode;

  /// Under the matching code (D33): the operator reads, the person confirms, so nobody posing as the operator learns the words.
  ///
  /// In en, this message translates to:
  /// **'When the operator of {instance} reads you four words, check that they are these. Never read them out yourself: Halkyon never asks anyone to.'**
  String waitMatchingNote(String instance);

  /// Asks the instance at once where the wait stands; it asks every 30 seconds by itself.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get waitCheckNow;

  /// On the wait screen, when asking where the wait stands failed.
  ///
  /// In en, this message translates to:
  /// **'{instance} couldn\'t be reached. It\'s asked again every 30 seconds.'**
  String waitUnreachable(String instance);

  /// On the wait screen of a new account: deletes it with its pass (D31).
  ///
  /// In en, this message translates to:
  /// **'Delete this account'**
  String get waitDelete;

  /// The question before a waiting account is deleted.
  ///
  /// In en, this message translates to:
  /// **'Delete this account?'**
  String get waitDeleteTitle;

  /// Under that question.
  ///
  /// In en, this message translates to:
  /// **'It goes with everything it has, and nobody can sign in to it again.'**
  String get waitDeleteMessage;

  /// On the wait screen, when deleting the account failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the account. Try again.'**
  String get waitDeleteFailed;

  /// No description provided for @passwordAddress.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get passwordAddress;

  /// No description provided for @passwordPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordPassword;

  /// No description provided for @passwordNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get passwordNewPassword;

  /// No description provided for @passwordCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get passwordCurrent;

  /// No description provided for @passwordRepeat.
  ///
  /// In en, this message translates to:
  /// **'New password again'**
  String get passwordRepeat;

  /// No description provided for @passwordsDiffer.
  ///
  /// In en, this message translates to:
  /// **'The two passwords differ.'**
  String get passwordsDiffer;

  /// No description provided for @passwordShow.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get passwordShow;

  /// No description provided for @passwordHide.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get passwordHide;

  /// No description provided for @passwordContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get passwordContinue;

  /// No description provided for @passwordBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get passwordBack;

  /// No description provided for @passwordDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get passwordDone;

  /// No description provided for @passwordSave.
  ///
  /// In en, this message translates to:
  /// **'Save as a file'**
  String get passwordSave;

  /// No description provided for @passwordQrCode.
  ///
  /// In en, this message translates to:
  /// **'QR code for your authenticator app'**
  String get passwordQrCode;

  /// No description provided for @passwordMailCode.
  ///
  /// In en, this message translates to:
  /// **'Code from the email'**
  String get passwordMailCode;

  /// No description provided for @passwordMailCodeSent.
  ///
  /// In en, this message translates to:
  /// **'We emailed a code to {address}. It\'s valid for 15 minutes.'**
  String passwordMailCodeSent(String address);

  /// No description provided for @passwordHandleIntro.
  ///
  /// In en, this message translates to:
  /// **'A code is on its way to {address}. Meanwhile, choose your handle: others find you by it. It stays private until you publish something or fill in your profile, and can change until your first publish.'**
  String passwordHandleIntro(String address);

  /// No description provided for @passwordResendCode.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get passwordResendCode;

  /// No description provided for @passwordTotpCode.
  ///
  /// In en, this message translates to:
  /// **'Code from your authenticator app'**
  String get passwordTotpCode;

  /// No description provided for @passwordRecoveryCode.
  ///
  /// In en, this message translates to:
  /// **'Recovery code'**
  String get passwordRecoveryCode;

  /// No description provided for @passwordUseRecoveryCode.
  ///
  /// In en, this message translates to:
  /// **'Use a recovery code instead'**
  String get passwordUseRecoveryCode;

  /// No description provided for @passwordUseTotpCode.
  ///
  /// In en, this message translates to:
  /// **'Use your authenticator app instead'**
  String get passwordUseTotpCode;

  /// No description provided for @passwordUnlocking.
  ///
  /// In en, this message translates to:
  /// **'Unlocking your password on this device…'**
  String get passwordUnlocking;

  /// No description provided for @passwordMakingKeys.
  ///
  /// In en, this message translates to:
  /// **'Making your keys on this device…'**
  String get passwordMakingKeys;

  /// No description provided for @passwordSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get passwordSignInTitle;

  /// No description provided for @passwordSignInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get passwordSignInAction;

  /// No description provided for @passwordSignInIntro.
  ///
  /// In en, this message translates to:
  /// **'With the email address and password of your account on {instance}.'**
  String passwordSignInIntro(String instance);

  /// No description provided for @passwordSecondFactorIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter the code your authenticator app shows for {instance}.'**
  String passwordSecondFactorIntro(String instance);

  /// No description provided for @passwordRecoveryCodeIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter one of the recovery codes you kept. Each signs in once.'**
  String get passwordRecoveryCodeIntro;

  /// No description provided for @passwordForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get passwordForgot;

  /// No description provided for @passwordOtherPassword.
  ///
  /// In en, this message translates to:
  /// **'Change the address or password'**
  String get passwordOtherPassword;

  /// No description provided for @passwordLostAuthenticator.
  ///
  /// In en, this message translates to:
  /// **'Lost your authenticator?'**
  String get passwordLostAuthenticator;

  /// On the sign-in's code step: for an account whose authenticator was never set up, which signs in with a code by email instead.
  ///
  /// In en, this message translates to:
  /// **'No authenticator yet?'**
  String get passwordNoAuthenticatorYet;

  /// No description provided for @passwordLostAuthenticatorTitle.
  ///
  /// In en, this message translates to:
  /// **'Lost authenticator'**
  String get passwordLostAuthenticatorTitle;

  /// No description provided for @passwordLostAuthenticatorIntro.
  ///
  /// In en, this message translates to:
  /// **'With a recovery code you sign in as usual. Without one, ask to reset your authenticators: it takes effect 72 hours later, and signing in with a code before then stops it.'**
  String get passwordLostAuthenticatorIntro;

  /// No description provided for @passwordResetWithMail.
  ///
  /// In en, this message translates to:
  /// **'Reset with a code by email'**
  String get passwordResetWithMail;

  /// No description provided for @passwordResetWithMailHint.
  ///
  /// In en, this message translates to:
  /// **'We email a code to {address}.'**
  String passwordResetWithMailHint(String address);

  /// No description provided for @passwordResetWithPhrase.
  ///
  /// In en, this message translates to:
  /// **'Reset with your recovery phrase'**
  String get passwordResetWithPhrase;

  /// No description provided for @passwordResetWithPhraseHint.
  ///
  /// In en, this message translates to:
  /// **'The 24 words you wrote down.'**
  String get passwordResetWithPhraseHint;

  /// No description provided for @passwordSignInWithoutCode.
  ///
  /// In en, this message translates to:
  /// **'Sign in without a code'**
  String get passwordSignInWithoutCode;

  /// No description provided for @passwordSignInWithoutCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Once a reset you asked for has taken effect.'**
  String get passwordSignInWithoutCodeHint;

  /// No description provided for @passwordResetAction.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get passwordResetAction;

  /// No description provided for @passwordAuthenticatorResetAt.
  ///
  /// In en, this message translates to:
  /// **'Your authenticators are reset on {date}. We emailed you: if it wasn\'t you, sign in with a code before then to stop it. After that, sign in with your password alone and set up a new authenticator.'**
  String passwordAuthenticatorResetAt(String date);

  /// No description provided for @passwordUnfinishedIntro.
  ///
  /// In en, this message translates to:
  /// **'Your account was never finished. We emailed a code to {address}: with it, you sign in and set up an authenticator.'**
  String passwordUnfinishedIntro(String address);

  /// No description provided for @passwordPhraseField.
  ///
  /// In en, this message translates to:
  /// **'Recovery phrase'**
  String get passwordPhraseField;

  /// No description provided for @passwordPhraseFieldHint.
  ///
  /// In en, this message translates to:
  /// **'The 24 words, with spaces between them'**
  String get passwordPhraseFieldHint;

  /// No description provided for @passwordPhraseFieldIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter your recovery phrase: it proves the account is yours.'**
  String get passwordPhraseFieldIntro;

  /// No description provided for @passwordAuthenticatorTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up an authenticator'**
  String get passwordAuthenticatorTitle;

  /// No description provided for @passwordAuthenticatorIntro.
  ///
  /// In en, this message translates to:
  /// **'Every sign-in takes a code from an authenticator app, such as Aegis, 2FAS or Proton Authenticator. Scan this code with it, or type in the key.'**
  String get passwordAuthenticatorIntro;

  /// No description provided for @passwordAuthenticatorKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get passwordAuthenticatorKey;

  /// After the authenticator's key was copied during its setup; the app empties the clipboard 60 seconds later.
  ///
  /// In en, this message translates to:
  /// **'Key copied. It\'s taken off the clipboard again in a minute.'**
  String get passwordAuthenticatorKeyCopied;

  /// No description provided for @passwordAuthenticatorOpen.
  ///
  /// In en, this message translates to:
  /// **'Open in your authenticator app'**
  String get passwordAuthenticatorOpen;

  /// No description provided for @passwordAuthenticatorNoApp.
  ///
  /// In en, this message translates to:
  /// **'No app on this device opens it. Scan the code or type in the key.'**
  String get passwordAuthenticatorNoApp;

  /// No description provided for @passwordAuthenticatorCodeIntro.
  ///
  /// In en, this message translates to:
  /// **'Then enter the code it shows.'**
  String get passwordAuthenticatorCodeIntro;

  /// No description provided for @passwordAuthenticatorOwnerIntro.
  ///
  /// In en, this message translates to:
  /// **'To add it, confirm it is you: your password and a code from an authenticator you added before.'**
  String get passwordAuthenticatorOwnerIntro;

  /// No description provided for @passwordExistingCode.
  ///
  /// In en, this message translates to:
  /// **'Code from an authenticator you added before'**
  String get passwordExistingCode;

  /// No description provided for @passwordRecoveryCodesTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery codes'**
  String get passwordRecoveryCodesTitle;

  /// No description provided for @passwordRecoveryCodesIntro.
  ///
  /// In en, this message translates to:
  /// **'Each signs in once in place of a code from your authenticator, should you lose it. Keep them where only you find them: they\'re shown only now.'**
  String get passwordRecoveryCodesIntro;

  /// No description provided for @passwordCodesKept.
  ///
  /// In en, this message translates to:
  /// **'I\'ve kept them'**
  String get passwordCodesKept;

  /// No description provided for @passwordPhraseTitle.
  ///
  /// In en, this message translates to:
  /// **'Your recovery phrase'**
  String get passwordPhraseTitle;

  /// No description provided for @passwordPhraseIntro.
  ///
  /// In en, this message translates to:
  /// **'These 24 words open your account\'s keys should you forget your password: without them, what\'s encrypted is lost. Write them down in order, and keep them where only you find them. They\'re shown only now.'**
  String get passwordPhraseIntro;

  /// No description provided for @passwordPhraseWrittenDown.
  ///
  /// In en, this message translates to:
  /// **'I\'ve written it down'**
  String get passwordPhraseWrittenDown;

  /// No description provided for @passwordPhraseCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your recovery phrase'**
  String get passwordPhraseCheckTitle;

  /// No description provided for @passwordPhraseCheckIntro.
  ///
  /// In en, this message translates to:
  /// **'Type the words asked for, from what you wrote down.'**
  String get passwordPhraseCheckIntro;

  /// No description provided for @passwordPhraseWord.
  ///
  /// In en, this message translates to:
  /// **'Word {number}'**
  String passwordPhraseWord(int number);

  /// No description provided for @passwordPhraseWrong.
  ///
  /// In en, this message translates to:
  /// **'These aren\'t the words. Look again at what you wrote down.'**
  String get passwordPhraseWrong;

  /// No description provided for @passwordPhraseNotAWord.
  ///
  /// In en, this message translates to:
  /// **'Not a word a recovery phrase is made of'**
  String get passwordPhraseNotAWord;

  /// No description provided for @passwordPhraseShowAgain.
  ///
  /// In en, this message translates to:
  /// **'Show the phrase again'**
  String get passwordPhraseShowAgain;

  /// No description provided for @passwordCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get passwordCreateTitle;

  /// No description provided for @passwordCreateIntro.
  ///
  /// In en, this message translates to:
  /// **'On {instance}, with your email address, a password, and an authenticator app for the code every sign-in takes.'**
  String passwordCreateIntro(String instance);

  /// No description provided for @passwordSetUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up a password'**
  String get passwordSetUpTitle;

  /// No description provided for @passwordSetUpIntro.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your email address, a password and an authenticator app, on this device and others. Everything you have stays.'**
  String get passwordSetUpIntro;

  /// No description provided for @passwordChooseIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose a password. It never leaves this device: the instance can\'t read it, and can\'t reset it without what it protects being lost.'**
  String get passwordChooseIntro;

  /// No description provided for @passwordFinishResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Finish the reset'**
  String get passwordFinishResetTitle;

  /// No description provided for @passwordFinishResetIntro.
  ///
  /// In en, this message translates to:
  /// **'72 hours after you asked to reset your account, finish it here with a new code by email.'**
  String get passwordFinishResetIntro;

  /// No description provided for @passwordFinishResetHavePhrase.
  ///
  /// In en, this message translates to:
  /// **'I have my recovery phrase'**
  String get passwordFinishResetHavePhrase;

  /// No description provided for @passwordFinishResetKeepsKeys.
  ///
  /// In en, this message translates to:
  /// **'Your account keeps its keys: nothing encrypted is lost.'**
  String get passwordFinishResetKeepsKeys;

  /// No description provided for @passwordFinishResetNewKeys.
  ///
  /// In en, this message translates to:
  /// **'Without your recovery phrase, your account gets new keys: what was encrypted with the old ones is lost.'**
  String get passwordFinishResetNewKeys;

  /// No description provided for @passwordRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Get back into your account'**
  String get passwordRecoveryTitle;

  /// No description provided for @passwordRecoveryWithPhrase.
  ///
  /// In en, this message translates to:
  /// **'I have my recovery phrase'**
  String get passwordRecoveryWithPhrase;

  /// No description provided for @passwordRecoveryWithPhraseHint.
  ///
  /// In en, this message translates to:
  /// **'Set a new password at once. Everything stays.'**
  String get passwordRecoveryWithPhraseHint;

  /// No description provided for @passwordRecoveryWithPhraseIntro.
  ///
  /// In en, this message translates to:
  /// **'Your recovery phrase opens your account\'s keys, which your new password then protects. A code from your authenticator, or a recovery code, confirms it.'**
  String get passwordRecoveryWithPhraseIntro;

  /// No description provided for @passwordRecoveryNoCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Lost your authenticator as well? Reset your account 72 hours later with your recovery phrase: it keeps everything.'**
  String get passwordRecoveryNoCodeHint;

  /// No description provided for @passwordRecoveryWithoutPhrase.
  ///
  /// In en, this message translates to:
  /// **'Reset my account'**
  String get passwordRecoveryWithoutPhrase;

  /// No description provided for @passwordRecoveryWithoutPhraseHint.
  ///
  /// In en, this message translates to:
  /// **'Takes effect 72 hours later. Without your recovery phrase, what\'s encrypted is lost.'**
  String get passwordRecoveryWithoutPhraseHint;

  /// No description provided for @passwordRecoveryStartIntro.
  ///
  /// In en, this message translates to:
  /// **'We email a code to your address. Your account can then be reset 72 hours later; signing in with your password before then stops it.'**
  String get passwordRecoveryStartIntro;

  /// No description provided for @passwordRecoveryFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish a reset'**
  String get passwordRecoveryFinish;

  /// No description provided for @passwordRecoveryFinishHint.
  ///
  /// In en, this message translates to:
  /// **'72 hours after you asked for it.'**
  String get passwordRecoveryFinishHint;

  /// No description provided for @passwordResetStarted.
  ///
  /// In en, this message translates to:
  /// **'Your account can be reset from {date}. We emailed you: if it wasn\'t you, sign in with your password before then to stop it.'**
  String passwordResetStarted(String date);

  /// No description provided for @passwordSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Password and authenticator'**
  String get passwordSectionTitle;

  /// No description provided for @passwordSectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read how your account signs in.'**
  String get passwordSectionFailed;

  /// No description provided for @passwordSectionSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up a password'**
  String get passwordSectionSetUp;

  /// No description provided for @passwordSectionSetUpHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your email address, a password and an authenticator app.'**
  String get passwordSectionSetUpHint;

  /// No description provided for @passwordSectionUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Finish setting up: add an authenticator'**
  String get passwordSectionUnfinished;

  /// No description provided for @passwordSectionUnfinishedHint.
  ///
  /// In en, this message translates to:
  /// **'Your password signs in once an authenticator is set up.'**
  String get passwordSectionUnfinishedHint;

  /// No description provided for @passwordSectionChange.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get passwordSectionChange;

  /// No description provided for @passwordSectionKeysMissing.
  ///
  /// In en, this message translates to:
  /// **'Sign in on this device with your password to change it.'**
  String get passwordSectionKeysMissing;

  /// No description provided for @passwordSectionNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Not set up yet'**
  String get passwordSectionNotConfirmed;

  /// No description provided for @passwordSectionRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String passwordSectionRemove(String name);

  /// No description provided for @passwordSectionRemoveIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter your password and a code from one of your authenticators to confirm.'**
  String get passwordSectionRemoveIntro;

  /// No description provided for @passwordSectionRemoveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get passwordSectionRemoveAction;

  /// No description provided for @passwordSectionAddAuthenticator.
  ///
  /// In en, this message translates to:
  /// **'Add an authenticator'**
  String get passwordSectionAddAuthenticator;

  /// No description provided for @passwordSectionRecoveryCodes.
  ///
  /// In en, this message translates to:
  /// **'New recovery codes'**
  String get passwordSectionRecoveryCodes;

  /// No description provided for @passwordSectionRecoveryCodesHint.
  ///
  /// In en, this message translates to:
  /// **'The old ones stop working.'**
  String get passwordSectionRecoveryCodesHint;

  /// No description provided for @passwordSectionNewPhrase.
  ///
  /// In en, this message translates to:
  /// **'New recovery phrase'**
  String get passwordSectionNewPhrase;

  /// No description provided for @passwordSectionPhraseHint.
  ///
  /// In en, this message translates to:
  /// **'Your old phrase stops working.'**
  String get passwordSectionPhraseHint;

  /// No description provided for @passwordChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get passwordChangeTitle;

  /// No description provided for @passwordChangeIntro.
  ///
  /// In en, this message translates to:
  /// **'Your other devices are signed out. Your keys stay: nothing is lost.'**
  String get passwordChangeIntro;

  /// No description provided for @passwordChangeAction.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get passwordChangeAction;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Your other devices are signed out.'**
  String get passwordChanged;

  /// No description provided for @passwordNewCodesIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter your password and a code from your authenticator app. Your old recovery codes stop working.'**
  String get passwordNewCodesIntro;

  /// No description provided for @passwordNewPhraseIntro.
  ///
  /// In en, this message translates to:
  /// **'Your new recovery phrase. Write the 24 words down in order: once you confirm it, your old phrase opens nothing any more.'**
  String get passwordNewPhraseIntro;

  /// No description provided for @passwordPhraseKept.
  ///
  /// In en, this message translates to:
  /// **'New recovery phrase set. The old one no longer works.'**
  String get passwordPhraseKept;

  /// No description provided for @passwordWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'The address, the password or the code isn\'t right.'**
  String get passwordWrongCredentials;

  /// No description provided for @passwordTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in an hour.'**
  String get passwordTooManyAttempts;

  /// No description provided for @passwordSetupIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Your account was never finished: set up an authenticator.'**
  String get passwordSetupIncomplete;

  /// No description provided for @passwordNotDue.
  ///
  /// In en, this message translates to:
  /// **'This takes effect on {date}.'**
  String passwordNotDue(String date);

  /// No description provided for @passwordNotDueYet.
  ///
  /// In en, this message translates to:
  /// **'This hasn\'t taken effect yet.'**
  String get passwordNotDueYet;

  /// No description provided for @passwordNoReset.
  ///
  /// In en, this message translates to:
  /// **'No reset waits for this address.'**
  String get passwordNoReset;

  /// No description provided for @passwordExists.
  ///
  /// In en, this message translates to:
  /// **'This address\'s account has a password already. Sign in with it, or get back in if you\'ve forgotten it.'**
  String get passwordExists;

  /// No description provided for @passwordAddressTaken.
  ///
  /// In en, this message translates to:
  /// **'This address belongs to another account.'**
  String get passwordAddressTaken;

  /// No description provided for @passwordNoPassword.
  ///
  /// In en, this message translates to:
  /// **'This account has no password.'**
  String get passwordNoPassword;

  /// No description provided for @passwordWrongCode.
  ///
  /// In en, this message translates to:
  /// **'This code isn\'t right. Enter the one your app shows now.'**
  String get passwordWrongCode;

  /// No description provided for @passwordLastAuthenticator.
  ///
  /// In en, this message translates to:
  /// **'Your last authenticator can\'t go: every sign-in needs one.'**
  String get passwordLastAuthenticator;

  /// No description provided for @passwordTooManyAuthenticators.
  ///
  /// In en, this message translates to:
  /// **'Your account has as many authenticators as it may. Remove one first.'**
  String get passwordTooManyAuthenticators;

  /// No description provided for @passwordUnknownAuthenticator.
  ///
  /// In en, this message translates to:
  /// **'This authenticator is gone.'**
  String get passwordUnknownAuthenticator;

  /// No description provided for @passwordInvalidSetup.
  ///
  /// In en, this message translates to:
  /// **'The instance didn\'t accept what this device made. Update the app, or try again.'**
  String get passwordInvalidSetup;

  /// No description provided for @passwordChallengeExpired.
  ///
  /// In en, this message translates to:
  /// **'That took too long. Try again.'**
  String get passwordChallengeExpired;

  /// No description provided for @passwordUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This instance offers no password sign-in.'**
  String get passwordUnavailable;

  /// No description provided for @passwordNotAnAddress.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t an email address.'**
  String get passwordNotAnAddress;

  /// No description provided for @passwordTooManyCodes.
  ///
  /// In en, this message translates to:
  /// **'Too many codes asked for. Try again in an hour.'**
  String get passwordTooManyCodes;

  /// No description provided for @passwordWrongMailCode.
  ///
  /// In en, this message translates to:
  /// **'This code isn\'t right.'**
  String get passwordWrongMailCode;

  /// No description provided for @passwordTooManyMailTries.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes. Ask for a new one.'**
  String get passwordTooManyMailTries;

  /// No description provided for @passwordMailCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'This code is no longer valid. Ask for a new one.'**
  String get passwordMailCodeExpired;

  /// No description provided for @passwordMailFailed.
  ///
  /// In en, this message translates to:
  /// **'The instance couldn\'t send the email. Try again later.'**
  String get passwordMailFailed;

  /// No description provided for @passwordOtherAddressLinked.
  ///
  /// In en, this message translates to:
  /// **'Your account has another email address.'**
  String get passwordOtherAddressLinked;

  /// No description provided for @passwordNotAPhrase.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t a recovery phrase: check every word and their number.'**
  String get passwordNotAPhrase;

  /// No description provided for @passwordPhraseDoesNotFit.
  ///
  /// In en, this message translates to:
  /// **'The address or the recovery phrase isn\'t right.'**
  String get passwordPhraseDoesNotFit;

  /// No description provided for @passwordUnusable.
  ///
  /// In en, this message translates to:
  /// **'This password can\'t be used: it\'s empty, or holds characters that aren\'t text.'**
  String get passwordUnusable;

  /// No description provided for @passwordInstanceUnproven.
  ///
  /// In en, this message translates to:
  /// **'The instance couldn\'t prove it knows your password, so this device trusts nothing it says. Try again; if it happens again, the instance isn\'t the one it claims to be.'**
  String get passwordInstanceUnproven;

  /// No description provided for @passwordKeysMissing.
  ///
  /// In en, this message translates to:
  /// **'Your account\'s keys aren\'t on this device. Sign out and in again with your password here.'**
  String get passwordKeysMissing;

  /// A sign-up refused: the operator takes no new accounts (D19).
  ///
  /// In en, this message translates to:
  /// **'This instance takes no new accounts.'**
  String get signUpsClosed;

  /// A sign-up refused: ten new accounts wait for the operator's approval already (D19).
  ///
  /// In en, this message translates to:
  /// **'Too many new accounts already wait for approval. Try again later.'**
  String get signUpsTooManyWaiting;

  /// No description provided for @passwordUnsafeCosts.
  ///
  /// In en, this message translates to:
  /// **'The instance asked for your password to be checked in a way no account uses, so nothing was sent. If it happens again, the instance isn\'t the one it claims to be.'**
  String get passwordUnsafeCosts;

  /// No description provided for @passwordFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the instance. Check the connection and try again.'**
  String get passwordFailed;

  /// No description provided for @passwordMinLength.
  ///
  /// In en, this message translates to:
  /// **'At least {count} characters'**
  String passwordMinLength(int count);

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'A new password needs at least {count} characters: should the instance\'s database ever leak, a short one is guessed first.'**
  String passwordTooShort(int count);

  /// No description provided for @passwordCodesWait.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes in a row: no code is taken until {date}. If they weren\'t yours, someone knows your password: change it then.'**
  String passwordCodesWait(String date);

  /// No description provided for @passwordDeleteIntro.
  ///
  /// In en, this message translates to:
  /// **'Your account goes with everything in it, in every service of this instance. To confirm, type your password and a code from your authenticator app.'**
  String get passwordDeleteIntro;

  /// No description provided for @passwordSessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes in a row from this device: it was signed out. Sign in again with your password and a code.'**
  String get passwordSessionEnded;

  /// No description provided for @passwordAddressUnknown.
  ///
  /// In en, this message translates to:
  /// **'Enter your account\'s email address: the code goes there.'**
  String get passwordAddressUnknown;

  /// No description provided for @passwordDeleteIntroByMail.
  ///
  /// In en, this message translates to:
  /// **'Your account goes with everything in it, in every service of this instance. None of its authenticators works now, so a code by mail confirms it: type your password, then the code we email to your address.'**
  String get passwordDeleteIntroByMail;

  /// No description provided for @passwordDeleteSendCode.
  ///
  /// In en, this message translates to:
  /// **'Email me a code'**
  String get passwordDeleteSendCode;

  /// No description provided for @passwordAuthenticatorPasswordIntro.
  ///
  /// In en, this message translates to:
  /// **'To add it, confirm it is you with your password.'**
  String get passwordAuthenticatorPasswordIntro;

  /// No description provided for @passwordWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Someone tried your password'**
  String get passwordWarningTitle;

  /// No description provided for @passwordWarningBody.
  ///
  /// In en, this message translates to:
  /// **'On {date}, a device signed in to your account sent a wrong password or code ten times in a row, and was signed out. If that wasn\'t you, someone else may have that device or its session: change your password.'**
  String passwordWarningBody(String date);

  /// No description provided for @passwordWarningDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get passwordWarningDismiss;

  /// No description provided for @passwordWarningLater.
  ///
  /// In en, this message translates to:
  /// **'Remind me later'**
  String get passwordWarningLater;

  /// No description provided for @passwordResetsTitle.
  ///
  /// In en, this message translates to:
  /// **'A reset is waiting'**
  String get passwordResetsTitle;

  /// No description provided for @passwordResetsAuthenticator.
  ///
  /// In en, this message translates to:
  /// **'Your authenticators will be removed on {date}: someone asked with your password. If that wasn\'t you, call it off and change your password.'**
  String passwordResetsAuthenticator(String date);

  /// No description provided for @passwordResetsAccount.
  ///
  /// In en, this message translates to:
  /// **'Your account will get a new password and new keys on {date}, and what is encrypted under the old ones will be lost: someone asked with a code by mail. If that wasn\'t you, call it off.'**
  String passwordResetsAccount(String date);

  /// No description provided for @passwordResetsCallOff.
  ///
  /// In en, this message translates to:
  /// **'Call it off'**
  String get passwordResetsCallOff;

  /// No description provided for @passwordCallOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Call off the reset'**
  String get passwordCallOffTitle;

  /// No description provided for @passwordCallOffIntro.
  ///
  /// In en, this message translates to:
  /// **'Your password and a code call off every reset waiting.'**
  String get passwordCallOffIntro;

  /// No description provided for @passwordSignedInBefore.
  ///
  /// In en, this message translates to:
  /// **'Only a device signed in since then can dismiss this warning: sign in again on this one, or change your password.'**
  String get passwordSignedInBefore;

  /// No description provided for @handleLabel.
  ///
  /// In en, this message translates to:
  /// **'Handle'**
  String get handleLabel;

  /// No description provided for @handleFree.
  ///
  /// In en, this message translates to:
  /// **'@{handle} is free'**
  String handleFree(String handle);

  /// No description provided for @handleChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get handleChecking;

  /// No description provided for @handleInvalid.
  ///
  /// In en, this message translates to:
  /// **'A handle is 1 to 30 letters (a to z), digits or underscores.'**
  String get handleInvalid;

  /// No description provided for @handleReserved.
  ///
  /// In en, this message translates to:
  /// **'This handle is kept for the instance.'**
  String get handleReserved;

  /// No description provided for @handleTaken.
  ///
  /// In en, this message translates to:
  /// **'Someone else has this handle.'**
  String get handleTaken;

  /// No description provided for @handleTooManyChecks.
  ///
  /// In en, this message translates to:
  /// **'Too many handles were tried. Try again in an hour.'**
  String get handleTooManyChecks;

  /// The card and screen for whoever operates the instance (ADR 0021, D34).
  ///
  /// In en, this message translates to:
  /// **'This instance'**
  String get operatorTitle;

  /// The tile leading to the operator's screen.
  ///
  /// In en, this message translates to:
  /// **'Accounts and operators'**
  String get operatorAccounts;

  /// How many accounts wait for the operator; also the badge's label.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nobody waits for approval} =1{1 account waits for approval} other{{count} accounts wait for approval}}'**
  String operatorWaitingCount(int count);

  /// The card of accounts that wait for approval, new or suspended.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get operatorWaitingTitle;

  /// How many operate the instance, in the overview's row.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 operator} other{{count} operators}}'**
  String operatorOperatorsCount(int count);

  /// The overview's row leading to every account, and that screen's title.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get operatorAccountsTitle;

  /// How many accounts the instance has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 account} other{{count} accounts}}'**
  String operatorAccountsCount(int count);

  /// The waiting card, empty.
  ///
  /// In en, this message translates to:
  /// **'Nobody waits.'**
  String get operatorNobodyWaits;

  /// An account without a handle, where its handle would be.
  ///
  /// In en, this message translates to:
  /// **'No handle yet'**
  String get operatorNoHandle;

  /// A new account that waits, and since when.
  ///
  /// In en, this message translates to:
  /// **'New, waiting since {date}'**
  String operatorNewSince(String date);

  /// A suspended account, and since when.
  ///
  /// In en, this message translates to:
  /// **'Suspended since {date}'**
  String operatorSuspendedSince(String date);

  /// Before approving: the words prove it is their account that waits (D33).
  ///
  /// In en, this message translates to:
  /// **'Read them these four words, and approve only once they confirm these are on their screen.'**
  String get operatorApproveNote;

  /// Approves a waiting account.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get operatorApprove;

  /// Refuses a new account: deleted.
  ///
  /// In en, this message translates to:
  /// **'Refuse'**
  String get operatorRefuse;

  /// The question before refusing.
  ///
  /// In en, this message translates to:
  /// **'Refuse this account?'**
  String get operatorRefuseTitle;

  /// What refusing does.
  ///
  /// In en, this message translates to:
  /// **'It is deleted with everything it has. They can sign up again.'**
  String get operatorRefuseMessage;

  /// The card of who operates the instance.
  ///
  /// In en, this message translates to:
  /// **'Operators'**
  String get operatorOperatorsTitle;

  /// Takes back the operator's role.
  ///
  /// In en, this message translates to:
  /// **'Take back'**
  String get operatorTakeBack;

  /// The question before taking the role back.
  ///
  /// In en, this message translates to:
  /// **'Take back the role?'**
  String get operatorTakeBackTitle;

  /// What taking the role back does.
  ///
  /// In en, this message translates to:
  /// **'They keep their account, but no longer approve, refuse or suspend accounts here.'**
  String get operatorTakeBackMessage;

  /// Names an account an operator, by its handle.
  ///
  /// In en, this message translates to:
  /// **'Name an operator'**
  String get operatorAppoint;

  /// What an operator may do.
  ///
  /// In en, this message translates to:
  /// **'They approve, refuse and suspend accounts here, and name operators, as you do.'**
  String get operatorAppointMessage;

  /// Confirms naming an operator.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get operatorAppointConfirm;

  /// The field for an account's handle.
  ///
  /// In en, this message translates to:
  /// **'Handle'**
  String get operatorHandle;

  /// Below a field suggesting handles as they are typed.
  ///
  /// In en, this message translates to:
  /// **'Only handles there are here are suggested.'**
  String get operatorHandleSuggested;

  /// A search that found nothing.
  ///
  /// In en, this message translates to:
  /// **'No account\'s handle starts like this.'**
  String get operatorFoundNone;

  /// When an account was made.
  ///
  /// In en, this message translates to:
  /// **'Since {date}'**
  String operatorMadeOn(String date);

  /// A tag: the account operates the instance.
  ///
  /// In en, this message translates to:
  /// **'Operator'**
  String get operatorIsOperator;

  /// A tag: the account waits for approval.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get operatorIsWaiting;

  /// A tag: the account is suspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get operatorIsSuspended;

  /// Suspends an account.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get operatorSuspend;

  /// The question before suspending.
  ///
  /// In en, this message translates to:
  /// **'Suspend this account?'**
  String get operatorSuspendTitle;

  /// What suspending does.
  ///
  /// In en, this message translates to:
  /// **'They are signed out everywhere and can\'t sign in until you approve them again. Nothing they have is deleted.'**
  String get operatorSuspendMessage;

  /// Names a found account an operator.
  ///
  /// In en, this message translates to:
  /// **'Name as operator'**
  String get operatorMakeOperator;

  /// Refused: no such account, or it doesn't wait.
  ///
  /// In en, this message translates to:
  /// **'That account isn\'t there any more, or doesn\'t wait.'**
  String get operatorNotFound;

  /// Refused: suspending an operator.
  ///
  /// In en, this message translates to:
  /// **'An operator can\'t be suspended. Take back their role first.'**
  String get operatorIsOperatorProblem;

  /// Refused: taking back the last operator's role.
  ///
  /// In en, this message translates to:
  /// **'The instance needs at least one operator.'**
  String get operatorLastOperator;

  /// Refused: the person doesn't operate the instance.
  ///
  /// In en, this message translates to:
  /// **'Only the instance\'s operators can do this.'**
  String get operatorNotAllowed;

  /// Any other failure.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work. Try again.'**
  String get operatorFailed;

  /// The assistant asked for is no longer in deploy/assistants.env.
  ///
  /// In en, this message translates to:
  /// **'That assistant isn\'t set up here any more.'**
  String get operatorAssistantNotSet;

  /// A limit below 0 was refused.
  ///
  /// In en, this message translates to:
  /// **'A limit can\'t be below zero.'**
  String get operatorInvalidLimit;

  /// The operator's card of the assistants granted (Halkyon's ADR 0021).
  ///
  /// In en, this message translates to:
  /// **'Assistants'**
  String get assistantGrantsTitle;

  /// No assistant is granted to anyone.
  ///
  /// In en, this message translates to:
  /// **'Nobody has an assistant yet.'**
  String get assistantGrantsNone;

  /// How many assistants are set up, in the overview's row.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None set up} =1{1 assistant} other{{count} assistants}}'**
  String assistantSetCount(int count);

  /// How many people have an assistant, after how many are set up.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{nobody granted} =1{1 person} other{{count} people}}'**
  String assistantPeopleCount(int count);

  /// The card of the assistants set up in deploy/assistants.env.
  ///
  /// In en, this message translates to:
  /// **'Set up here'**
  String get assistantSetUpTitle;

  /// The card, and the sheet section, of the people granted assistants.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get assistantPeopleTitle;

  /// No person granted one matches the start of a handle typed.
  ///
  /// In en, this message translates to:
  /// **'Nobody with an assistant has a handle starting like this.'**
  String get assistantGranteesFoundNone;

  /// An assistant set up without prices, which a budget counts in tokens alone.
  ///
  /// In en, this message translates to:
  /// **'No prices: counts its tokens only'**
  String get assistantUnpriced;

  /// How much a model thinks before it answers, as a word in a sentence.
  ///
  /// In en, this message translates to:
  /// **'{effort, select, low{low} medium{medium} high{high} xhigh{extra high} max{max} other{{effort}}}'**
  String assistantEffort(String effort);

  /// How much a model thinks before it answers, as a name standing alone, as in a menu.
  ///
  /// In en, this message translates to:
  /// **'{effort, select, low{Low} medium{Medium} high{High} xhigh{Extra high} max{Max} other{{effort}}}'**
  String assistantEffortName(String effort);

  /// An assistant's effort unless asked otherwise, and the highest a question may ask.
  ///
  /// In en, this message translates to:
  /// **'Effort {effort}, up to {max}'**
  String assistantEffortSetUp(String effort, String max);

  /// An assistant's effort, the only one it takes.
  ///
  /// In en, this message translates to:
  /// **'Effort {effort}'**
  String assistantEffortFixed(String effort);

  /// An assistant granted that is no longer set up.
  ///
  /// In en, this message translates to:
  /// **'{name} (no longer set up)'**
  String assistantNameUnset(String name);

  /// How many of a person's assistants they haven't agreed to yet.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 not agreed to yet} other{{count} not agreed to yet}}'**
  String assistantNotAgreedCount(int count);

  /// Opens the sheet granting an assistant to an account.
  ///
  /// In en, this message translates to:
  /// **'Grant assistants'**
  String get assistantGrant;

  /// The grant sheet's button.
  ///
  /// In en, this message translates to:
  /// **'Grant'**
  String get assistantGrantSave;

  /// The sheet changing a person's assistants and budget, and a person's menu item.
  ///
  /// In en, this message translates to:
  /// **'Change assistants'**
  String get assistantGrantChange;

  /// Under the limit fields: the instance counts by UTC days and months (D42).
  ///
  /// In en, this message translates to:
  /// **'Empty for none. Days and months are UTC\'s.'**
  String get assistantGrantLimitHelper;

  /// The sheet's section of a person's budget.
  ///
  /// In en, this message translates to:
  /// **'Budget, for all of them together'**
  String get assistantGrantBudget;

  /// A budget field.
  ///
  /// In en, this message translates to:
  /// **'Money a day'**
  String get assistantGrantMoneyDaily;

  /// A budget field.
  ///
  /// In en, this message translates to:
  /// **'Money a month'**
  String get assistantGrantMoneyMonthly;

  /// A budget field.
  ///
  /// In en, this message translates to:
  /// **'Tokens a day'**
  String get assistantGrantTokensDaily;

  /// A budget field.
  ///
  /// In en, this message translates to:
  /// **'Tokens a month'**
  String get assistantGrantTokensMonthly;

  /// Below the budget fields.
  ///
  /// In en, this message translates to:
  /// **'Money counts the assistants with prices, tokens count every one. Whichever runs out first stops them.'**
  String get assistantGrantMoneyNote;

  /// Before the people whose budget a grant replaces, each with theirs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Granting replaces the budget this person has:} other{Granting replaces the budgets these people have:}}'**
  String assistantGrantReplaces(int count);

  /// Changing a person's assistants drops those no longer set up.
  ///
  /// In en, this message translates to:
  /// **'Saving takes back what is no longer set up: {names}.'**
  String assistantGrantUnsetDropped(String names);

  /// A limit typed that is no amount or number of tokens.
  ///
  /// In en, this message translates to:
  /// **'Not a number this takes'**
  String get assistantGrantLimitInvalid;

  /// After a limit in tokens, for an assistant without prices.
  ///
  /// In en, this message translates to:
  /// **'tokens'**
  String get assistantGrantTokens;

  /// In the grant sheet: consent (D40) and what the operator sees (D3).
  ///
  /// In en, this message translates to:
  /// **'They agree once to what goes where before they ask one. Assistants they have already stay. You see how much they use, never what they ask.'**
  String get assistantGrantNote;

  /// A daily limit.
  ///
  /// In en, this message translates to:
  /// **'{amount} a day'**
  String assistantPerDay(String amount);

  /// A monthly limit.
  ///
  /// In en, this message translates to:
  /// **'{amount} a month'**
  String assistantPerMonth(String amount);

  /// A grant without limits.
  ///
  /// In en, this message translates to:
  /// **'No limits'**
  String get assistantNoLimits;

  /// A grant's menu item.
  ///
  /// In en, this message translates to:
  /// **'Take back'**
  String get assistantRevoke;

  /// Asks before taking every assistant back from a person.
  ///
  /// In en, this message translates to:
  /// **'Take back every assistant?'**
  String get assistantRevokeAllTitle;

  /// Under the question taking a grant back.
  ///
  /// In en, this message translates to:
  /// **'They can no longer ask any of them, and their budget goes. What they used stays counted.'**
  String get assistantRevokeMessage;

  /// Opens everyone's figures (D3).
  ///
  /// In en, this message translates to:
  /// **'Use by month'**
  String get assistantUseByMonth;

  /// The title of the figures' screen and sheet.
  ///
  /// In en, this message translates to:
  /// **'Use of assistants'**
  String get assistantUseTitle;

  /// A month without use.
  ///
  /// In en, this message translates to:
  /// **'Nothing used in this month.'**
  String get assistantUseNone;

  /// Under the figures: what is counted and for how long (D41, D42).
  ///
  /// In en, this message translates to:
  /// **'Counted per UTC day, kept for this month and the two before. Never what was asked.'**
  String get assistantUseKept;

  /// How many requests were counted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 request} other{{count} requests}}'**
  String assistantRequests(int count);

  /// How many tokens were counted, the number formatted.
  ///
  /// In en, this message translates to:
  /// **'{amount} tokens'**
  String assistantTokens(String amount);

  /// Settings' card of the assistants a person may ask (Halkyon's ADR 0021, point 9).
  ///
  /// In en, this message translates to:
  /// **'Assistants'**
  String get assistantsTitle;

  /// Which model answers, and the host that receives what is asked.
  ///
  /// In en, this message translates to:
  /// **'{model} at {host}'**
  String assistantModelAt(String model, String host);

  /// What is left of a day's limit.
  ///
  /// In en, this message translates to:
  /// **'{left} of {limit} left today'**
  String assistantLeftToday(String left, String limit);

  /// What is left of a month's limit.
  ///
  /// In en, this message translates to:
  /// **'{left} of {limit} left this month'**
  String assistantLeftThisMonth(String left, String limit);

  /// The person's budget for all their assistants.
  ///
  /// In en, this message translates to:
  /// **'Your budget, for all of them'**
  String get assistantYourBudget;

  /// Opens the consent sheet of an assistant not agreed to yet.
  ///
  /// In en, this message translates to:
  /// **'Read and agree'**
  String get assistantAgree;

  /// Opens the person's own figures.
  ///
  /// In en, this message translates to:
  /// **'Your use'**
  String get assistantYourUse;

  /// Opens the instance's privacy page (D39).
  ///
  /// In en, this message translates to:
  /// **'What goes where on {instance}'**
  String assistantPrivacyPage(String instance);

  /// Above a person's own assistants (point 10).
  ///
  /// In en, this message translates to:
  /// **'With your own key'**
  String get assistantOwnTitle;

  /// Tooltip of the bars beside a model's name: how strong it is beside the others (D71).
  ///
  /// In en, this message translates to:
  /// **'Stronger: for harder questions, and costlier to answer'**
  String get assistantStrengthHint;

  /// What a screen reader says of the bars beside a model's name, 1 to 3.
  ///
  /// In en, this message translates to:
  /// **'Strength {strength} of 3'**
  String assistantStrength(int strength);

  /// Opens the sheet adding an assistant with a personal key.
  ///
  /// In en, this message translates to:
  /// **'Add an assistant with your own key'**
  String get assistantOwnAdd;

  /// What a personal key means (D5, D6).
  ///
  /// In en, this message translates to:
  /// **'The app asks your provider directly: this instance sees neither your key nor your questions, and counts nothing. The key is kept in your settings, encrypted on your devices.'**
  String get assistantOwnNote;

  /// The personal key sheet's title.
  ///
  /// In en, this message translates to:
  /// **'Your own key'**
  String get assistantOwnEdit;

  /// The name the person gives their assistant.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get assistantOwnName;

  /// Above the choice of protocol.
  ///
  /// In en, this message translates to:
  /// **'API'**
  String get assistantOwnProtocol;

  /// The provider's address field.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get assistantOwnBaseUrl;

  /// Under the address field: which services take which address.
  ///
  /// In en, this message translates to:
  /// **'Empty for the provider\'s own. Mistral, OpenRouter or a model of your own: its address with /v1.'**
  String get assistantOwnBaseUrlHelper;

  /// An address the app refuses: keys and questions would travel in the clear.
  ///
  /// In en, this message translates to:
  /// **'Only https, or http on your own network'**
  String get assistantOwnBaseUrlInvalid;

  /// The model's name at the provider.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get assistantOwnModel;

  /// The API key field.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get assistantOwnKey;

  /// Under the key field.
  ///
  /// In en, this message translates to:
  /// **'Empty for a model of your own that takes none.'**
  String get assistantOwnKeyHelper;

  /// Whether the model reads images (D12).
  ///
  /// In en, this message translates to:
  /// **'Reads images'**
  String get assistantOwnImages;

  /// The personal key sheet's button.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get assistantOwnSave;

  /// Removes an assistant with a personal key.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get assistantOwnRemove;

  /// Asks before removing an assistant with a personal key.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String assistantOwnRemoveTitle(String name);

  /// Under the question removing a personal key.
  ///
  /// In en, this message translates to:
  /// **'Its key goes from your settings on every device.'**
  String get assistantOwnRemoveMessage;

  /// A personal key refused, as the settings wouldn't be sealed.
  ///
  /// In en, this message translates to:
  /// **'The key wasn\'t kept: this device can\'t encrypt your settings yet. Open your account\'s keys here first.'**
  String get assistantOwnRefused;

  /// Below the person's own assistants, where the operator doesn't allow them (ADR 0021, D6).
  ///
  /// In en, this message translates to:
  /// **'Whoever runs {instance} doesn\'t allow own keys here, so the app doesn\'t ask these.'**
  String assistantOwnNotAllowed(String instance);

  /// The consent sheet's title (D40).
  ///
  /// In en, this message translates to:
  /// **'Before you ask {name}'**
  String assistantConsentTitle(String name);

  /// Who answers (D27).
  ///
  /// In en, this message translates to:
  /// **'It answers with the model {model} at {host}.'**
  String assistantConsentModel(String model, String host);

  /// An agreement is to what goes where, so it covers every assistant of the provider (Halkyon's ADR 0021, D66).
  ///
  /// In en, this message translates to:
  /// **'It holds for every assistant at {host}.'**
  String assistantConsentProvider(String host);

  /// What goes to the provider (D27).
  ///
  /// In en, this message translates to:
  /// **'Only what you send goes there: your question, what you pick of what it is about, and what it looks up where you let it. The provider\'s own terms apply to it.'**
  String get assistantConsentWhatGoes;

  /// For an assistant that reads images (D12).
  ///
  /// In en, this message translates to:
  /// **'It reads the images you add.'**
  String get assistantConsentImages;

  /// The instance sees it in passing and keeps nothing (D27).
  ///
  /// In en, this message translates to:
  /// **'It passes through {instance} on its way, which keeps none of it.'**
  String assistantConsentInstance(String instance);

  /// The operator's figures (D3).
  ///
  /// In en, this message translates to:
  /// **'Whoever runs {instance} sees how much you use it (requests, tokens, cost), never what you ask.'**
  String assistantConsentOperator(String instance);

  /// Conversations are sealed on the devices (D13).
  ///
  /// In en, this message translates to:
  /// **'Your conversations are kept encrypted: only your devices can read them.'**
  String get assistantConsentConversations;

  /// The consent sheet's button.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get assistantConsentAgree;

  /// An assistant agreed to, and when.
  ///
  /// In en, this message translates to:
  /// **'You agreed on {date}.'**
  String assistantConsentAgreedOn(String date);

  /// notGranted.
  ///
  /// In en, this message translates to:
  /// **'This assistant isn\'t granted to you any more.'**
  String get assistantProblemNotGranted;

  /// notAgreed.
  ///
  /// In en, this message translates to:
  /// **'Agree to what goes where first.'**
  String get assistantProblemNotAgreed;

  /// A question asked an effort its assistant does not take.
  ///
  /// In en, this message translates to:
  /// **'It doesn\'t think at this effort.'**
  String get assistantProblemInvalidEffort;

  /// limitReached, with when it resets.
  ///
  /// In en, this message translates to:
  /// **'Its limit is reached until {time}.'**
  String assistantProblemLimitReached(String time);

  /// Refused: a limit is reached, the instance not saying until when.
  ///
  /// In en, this message translates to:
  /// **'Its limit is reached for now.'**
  String get assistantProblemLimitReachedNow;

  /// imagesNotRead.
  ///
  /// In en, this message translates to:
  /// **'It reads no images.'**
  String get assistantProblemImagesNotRead;

  /// malformed.
  ///
  /// In en, this message translates to:
  /// **'This question can\'t be sent.'**
  String get assistantProblemMalformed;

  /// tooLarge.
  ///
  /// In en, this message translates to:
  /// **'This question is too long, or holds too many or too large images.'**
  String get assistantProblemTooLarge;

  /// tooManyAtOnce.
  ///
  /// In en, this message translates to:
  /// **'Wait for the answers on their way first.'**
  String get assistantProblemTooManyAtOnce;

  /// providerKey.
  ///
  /// In en, this message translates to:
  /// **'The provider refused the key.'**
  String get assistantProblemProviderKey;

  /// providerBusy.
  ///
  /// In en, this message translates to:
  /// **'The provider is busy. Try again in a moment.'**
  String get assistantProblemProviderBusy;

  /// providerRefused.
  ///
  /// In en, this message translates to:
  /// **'The provider refused this question.'**
  String get assistantProblemProviderRefused;

  /// providerFailed.
  ///
  /// In en, this message translates to:
  /// **'The provider failed. Try again.'**
  String get assistantProblemProviderFailed;

  /// notAllowed.
  ///
  /// In en, this message translates to:
  /// **'Only people it is granted to can do this.'**
  String get assistantProblemNotAllowed;

  /// failed.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work. Try again.'**
  String get assistantProblemFailed;

  /// The sheet listing what changed in the app after an update, and its entry in Settings.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get whatsNewTitle;

  /// Above a release's changes in What's new.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String whatsNewVersion(String version);

  /// No description provided for @profileIdentified.
  ///
  /// In en, this message translates to:
  /// **'Your progress is kept with your account.'**
  String get profileIdentified;

  /// No description provided for @profileProblemAvatarInvalid.
  ///
  /// In en, this message translates to:
  /// **'This picture can\'t be used: choose a PNG, JPEG, WebP or GIF image.'**
  String get profileProblemAvatarInvalid;

  /// No description provided for @profileProblemBioTooLong.
  ///
  /// In en, this message translates to:
  /// **'At most 500 characters.'**
  String get profileProblemBioTooLong;

  /// No description provided for @profileProblemDisplayNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'At most 30 characters.'**
  String get profileProblemDisplayNameTooLong;

  /// No description provided for @profileProblemHandleInvalid.
  ///
  /// In en, this message translates to:
  /// **'A handle is 1 to 30 letters (a to z), digits or underscores.'**
  String get profileProblemHandleInvalid;

  /// No description provided for @profileProblemHandleReserved.
  ///
  /// In en, this message translates to:
  /// **'This handle is kept for the instance.'**
  String get profileProblemHandleReserved;

  /// No description provided for @profileProblemHandleTaken.
  ///
  /// In en, this message translates to:
  /// **'Someone else has this handle.'**
  String get profileProblemHandleTaken;

  /// No description provided for @profileProblemLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'Links start with https:// or http://.'**
  String get profileProblemLinkInvalid;

  /// No description provided for @profileProblemPublished.
  ///
  /// In en, this message translates to:
  /// **'You have published: your handle can\'t change, nor your profile go.'**
  String get profileProblemPublished;

  /// No description provided for @profileProblemTooManyHandleChecks.
  ///
  /// In en, this message translates to:
  /// **'Too many handles were tried. Try again in an hour.'**
  String get profileProblemTooManyHandleChecks;

  /// No description provided for @profileProblemTooManyLinkChecks.
  ///
  /// In en, this message translates to:
  /// **'The links were checked too often. Try again in an hour.'**
  String get profileProblemTooManyLinkChecks;

  /// No description provided for @profileProblemTooManyLinks.
  ///
  /// In en, this message translates to:
  /// **'At most 4 links.'**
  String get profileProblemTooManyLinks;

  /// No description provided for @profileSheetNotFound.
  ///
  /// In en, this message translates to:
  /// **'Nobody on this instance has this handle.'**
  String get profileSheetNotFound;

  /// No description provided for @profileSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileSheetTitle;

  /// No description provided for @profileSheetUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The profile couldn’t be loaded. Check your connection.'**
  String get profileSheetUnreachable;

  /// No description provided for @profileSignInWays.
  ///
  /// In en, this message translates to:
  /// **'Ways to sign in'**
  String get profileSignInWays;

  /// No description provided for @profileTabProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTabProfile;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileWayEmail.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get profileWayEmail;

  /// No description provided for @profileWayLinked.
  ///
  /// In en, this message translates to:
  /// **'Signs you in'**
  String get profileWayLinked;

  /// No description provided for @publicProfileAddLink.
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get publicProfileAddLink;

  /// No description provided for @publicProfileAddress.
  ///
  /// In en, this message translates to:
  /// **'Others find you as @{address}'**
  String publicProfileAddress(String address);

  /// No description provided for @publicProfileAddressPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private until you fill in your profile or publish something; then others find you as @{address}.'**
  String publicProfileAddressPrivate(String address);

  /// No description provided for @publicProfileBio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get publicProfileBio;

  /// No description provided for @publicProfileCheckLinks.
  ///
  /// In en, this message translates to:
  /// **'Check links'**
  String get publicProfileCheckLinks;

  /// No description provided for @publicProfileChoosePicture.
  ///
  /// In en, this message translates to:
  /// **'Choose picture'**
  String get publicProfileChoosePicture;

  /// No description provided for @publicProfileDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get publicProfileDisplayName;

  /// No description provided for @publicProfileDisplayNameHint.
  ///
  /// In en, this message translates to:
  /// **'The name shown beside your handle'**
  String get publicProfileDisplayNameHint;

  /// No description provided for @publicProfileFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the instance. Try again.'**
  String get publicProfileFailed;

  /// No description provided for @publicProfileHandle.
  ///
  /// In en, this message translates to:
  /// **'Handle'**
  String get publicProfileHandle;

  /// No description provided for @publicProfileHandleChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Change your handle'**
  String get publicProfileHandleChangeTitle;

  /// No description provided for @publicProfileHandleChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get publicProfileHandleChecking;

  /// No description provided for @publicProfileHandleChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a handle'**
  String get publicProfileHandleChoose;

  /// No description provided for @publicProfileHandleChooseTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your handle'**
  String get publicProfileHandleChooseTitle;

  /// No description provided for @publicProfileHandleConfirmChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get publicProfileHandleConfirmChange;

  /// No description provided for @publicProfileHandleConfirmChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get publicProfileHandleConfirmChoose;

  /// No description provided for @publicProfileHandleDialogText.
  ///
  /// In en, this message translates to:
  /// **'Others find you by your handle. You can change it until you first publish a studyset.'**
  String get publicProfileHandleDialogText;

  /// No description provided for @publicProfileHandleFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose your handle first: your profile is made with it, and saves as you write from then on.'**
  String get publicProfileHandleFirst;

  /// No description provided for @publicProfileHandleFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed since you published: others refer to it.'**
  String get publicProfileHandleFixed;

  /// No description provided for @publicProfileHandleFree.
  ///
  /// In en, this message translates to:
  /// **'@{handle} is free'**
  String publicProfileHandleFree(String handle);

  /// No description provided for @publicProfileHandleHint.
  ///
  /// In en, this message translates to:
  /// **'Letters, digits and underscores, up to 30'**
  String get publicProfileHandleHint;

  /// No description provided for @publicProfileHandleYours.
  ///
  /// In en, this message translates to:
  /// **'This is your handle'**
  String get publicProfileHandleYours;

  /// No description provided for @publicProfileIntro.
  ///
  /// In en, this message translates to:
  /// **'How others see you once you publish: the handle they find you by, your name, a few words and links. It saves as you write, once you have chosen your handle.'**
  String get publicProfileIntro;

  /// No description provided for @publicProfileLinkHint.
  ///
  /// In en, this message translates to:
  /// **'https://…'**
  String get publicProfileLinkHint;

  /// No description provided for @publicProfileLinkVerified.
  ///
  /// In en, this message translates to:
  /// **'Links back to your profile'**
  String get publicProfileLinkVerified;

  /// No description provided for @publicProfileLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get publicProfileLinks;

  /// No description provided for @publicProfileLinksChecked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Checked: {verified} of 1 link links back to your profile.} other{Checked: {verified} of {count} links link back to your profile.}}'**
  String publicProfileLinksChecked(int count, int verified);

  /// No description provided for @publicProfileLinksHint.
  ///
  /// In en, this message translates to:
  /// **'Your site or other accounts, up to 4.'**
  String get publicProfileLinksHint;

  /// No description provided for @publicProfilePage.
  ///
  /// In en, this message translates to:
  /// **'Your profile page: {url}'**
  String publicProfilePage(String url);

  /// No description provided for @publicProfilePageCopied.
  ///
  /// In en, this message translates to:
  /// **'Address copied.'**
  String get publicProfilePageCopied;

  /// No description provided for @publicProfilePageCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy the address'**
  String get publicProfilePageCopy;

  /// No description provided for @publicProfilePicture.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get publicProfilePicture;

  /// No description provided for @publicProfilePictureLater.
  ///
  /// In en, this message translates to:
  /// **'Choose your handle to add a picture.'**
  String get publicProfilePictureLater;

  /// No description provided for @publicProfilePictureType.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get publicProfilePictureType;

  /// No description provided for @publicProfileRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove profile'**
  String get publicProfileRemove;

  /// No description provided for @publicProfileRemoveLink.
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get publicProfileRemoveLink;

  /// No description provided for @publicProfileRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'Your display name, bio, links and picture are removed. Your handle stays yours and private until you fill in your profile again or publish something.'**
  String get publicProfileRemoveMessage;

  /// No description provided for @publicProfileRemovePicture.
  ///
  /// In en, this message translates to:
  /// **'Remove picture'**
  String get publicProfileRemovePicture;

  /// No description provided for @publicProfileRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove your public profile?'**
  String get publicProfileRemoveTitle;

  /// No description provided for @publicProfileRemoved.
  ///
  /// In en, this message translates to:
  /// **'Profile removed.'**
  String get publicProfileRemoved;

  /// No description provided for @publicProfileRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get publicProfileRetry;

  /// No description provided for @publicProfileSavedNow.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get publicProfileSavedNow;

  /// No description provided for @publicProfileSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get publicProfileSaving;

  /// No description provided for @publicProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Public profile'**
  String get publicProfileTitle;

  /// No description provided for @publicProfileUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Your public profile can\'t be reached right now.'**
  String get publicProfileUnreachable;

  /// No description provided for @publicProfileVerifyHint.
  ///
  /// In en, this message translates to:
  /// **'A link gets a checkmark once its page links back to your profile page with rel=\"me\", as Mastodon checks links.'**
  String get publicProfileVerifyHint;

  /// No description provided for @profileAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get profileAccount;

  /// No description provided for @profileSheetLinkVerified.
  ///
  /// In en, this message translates to:
  /// **'Links back to this profile'**
  String get profileSheetLinkVerified;

  /// Shown when the microphone is tapped on a device without any speech recognition app (as GrapheneOS without Google's services), with a hint how to get one.
  ///
  /// In en, this message translates to:
  /// **'This device has no speech recognition installed. Install one, such as FUTO Voice Input or Google\'s speech services, then try again.'**
  String get speechNoRecognizer;

  /// No description provided for @lookAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get lookAppearance;

  /// No description provided for @lookAppearanceDevice.
  ///
  /// In en, this message translates to:
  /// **'Device theme'**
  String get lookAppearanceDevice;

  /// No description provided for @lookAppearanceLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lookAppearanceLight;

  /// No description provided for @lookAppearanceDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get lookAppearanceDark;

  /// No description provided for @lookLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get lookLanguage;

  /// No description provided for @lookLanguageDevice.
  ///
  /// In en, this message translates to:
  /// **'Device language'**
  String get lookLanguageDevice;

  /// The Look card's choice of the typeface cards and notes are read in (Halkyon's ADR 0060).
  ///
  /// In en, this message translates to:
  /// **'Reading typeface'**
  String get lookReadingTypeface;

  /// The apps' own typeface in the choice, named by {name}.
  ///
  /// In en, this message translates to:
  /// **'{name} (standard)'**
  String lookReadingTypefaceStandard(String name);

  /// No description provided for @lookWiderSpacing.
  ///
  /// In en, this message translates to:
  /// **'Wider spacing'**
  String get lookWiderSpacing;

  /// No description provided for @lookWiderSpacingDetail.
  ///
  /// In en, this message translates to:
  /// **'More room between letters, words and lines in cards and notes.'**
  String get lookWiderSpacingDetail;

  /// The Sync card's state while sync waits for the person's answer or Wi-Fi (Halkyon's ADR 0042).
  ///
  /// In en, this message translates to:
  /// **'Held back on mobile data'**
  String get syncStateHeldBack;

  /// Settings › Sync, in a browser that didn't agree to keep the site's storage (Halkyon's ADR 0046, D5).
  ///
  /// In en, this message translates to:
  /// **'This browser may clear what is kept here when it runs short of room, changes that haven\'t synced yet with it.'**
  String get syncStorageMayBeCleared;

  /// Button under syncStorageMayBeCleared: asks the browser again to keep the storage.
  ///
  /// In en, this message translates to:
  /// **'Keep data'**
  String get syncKeepStorage;

  /// The Sync card's line while rows sync on mobile data and files wait (ADR 0042).
  ///
  /// In en, this message translates to:
  /// **'Files wait for Wi-Fi'**
  String get syncFilesHeld;

  /// The Sync card's switch on Android: whether a UnifiedPush distributor wakes the closed app to sync (ADR 0054, D6).
  ///
  /// In en, this message translates to:
  /// **'Sync while the app is closed'**
  String get pushWhileClosed;

  /// Under pushWhileClosed: the distributor app that wakes this one, by its name (ntfy, NextPush).
  ///
  /// In en, this message translates to:
  /// **'Through {distributor}'**
  String pushThrough(String distributor);

  /// Under pushWhileClosed, the label of the choice between the several distributor apps installed.
  ///
  /// In en, this message translates to:
  /// **'Through'**
  String get pushDistributor;

  /// Under pushWhileClosed where no distributor app is installed (ADR 0054, D9).
  ///
  /// In en, this message translates to:
  /// **'Needs a UnifiedPush app such as ntfy, from F-Droid.'**
  String get pushNoDistributor;

  /// Button under pushNoDistributor: opens ntfy's page on F-Droid.
  ///
  /// In en, this message translates to:
  /// **'Get ntfy'**
  String get pushGetNtfy;

  /// On the Sync card where the instance has no VAPID key and so pushes to no device.
  ///
  /// In en, this message translates to:
  /// **'{server} doesn\'t wake apps.'**
  String pushNotOffered(String server);

  /// The Sync card's setting: what the device syncs on a metered network unasked (ADR 0042, D5).
  ///
  /// In en, this message translates to:
  /// **'On mobile data'**
  String get mobileDataTitle;

  /// A choice of mobileDataTitle: sync waits until the person answers the banner.
  ///
  /// In en, this message translates to:
  /// **'Ask first'**
  String get mobileDataAsk;

  /// A choice of mobileDataTitle: rows sync, files wait for Wi-Fi.
  ///
  /// In en, this message translates to:
  /// **'Sync without files'**
  String get mobileDataWithoutFiles;

  /// A choice of mobileDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync everything'**
  String get mobileDataEverything;

  /// The banner above every tab while sync is held back on mobile data (ADR 0042, D3); count is the changes made here not synced yet.
  ///
  /// In en, this message translates to:
  /// **'On mobile data · {count, plural, =0{sync paused} =1{1 change waiting} other{{count} changes waiting}}'**
  String mobileDataBanner(int count);

  /// The banner's action syncing the rows alone, files waiting for Wi-Fi.
  ///
  /// In en, this message translates to:
  /// **'Without files'**
  String get mobileDataBannerWithoutFiles;

  /// The banner's action hiding it until another change waits.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get mobileDataBannerNotNow;

  /// No description provided for @agentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Agents'**
  String get agentsTitle;

  /// No description provided for @agentsIntro.
  ///
  /// In en, this message translates to:
  /// **'An agent is an account of yours for a program, such as an AI assistant. It signs in with a token, sees only what you invite it to, as a Viewer, and suggests changes rather than making them.'**
  String get agentsIntro;

  /// No description provided for @agentsNone.
  ///
  /// In en, this message translates to:
  /// **'No agents yet.'**
  String get agentsNone;

  /// No description provided for @agentsMake.
  ///
  /// In en, this message translates to:
  /// **'Make an agent'**
  String get agentsMake;

  /// No description provided for @agentsName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get agentsName;

  /// No description provided for @agentsMakeAction.
  ///
  /// In en, this message translates to:
  /// **'Make'**
  String get agentsMakeAction;

  /// No description provided for @agentsTokenTitle.
  ///
  /// In en, this message translates to:
  /// **'Token for @{handle}'**
  String agentsTokenTitle(String handle);

  /// No description provided for @agentsTokenBody.
  ///
  /// In en, this message translates to:
  /// **'Give this token to the program the agent is for. It\'s shown only now: if it\'s lost, make a new one. Unused for 90 days, it lapses.'**
  String get agentsTokenBody;

  /// No description provided for @agentsTokenCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy token'**
  String get agentsTokenCopy;

  /// No description provided for @agentsTokenCopied.
  ///
  /// In en, this message translates to:
  /// **'Token copied'**
  String get agentsTokenCopied;

  /// No description provided for @agentsDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get agentsDone;

  /// No description provided for @agentsLastUsed.
  ///
  /// In en, this message translates to:
  /// **'@{handle} · signed in {date}'**
  String agentsLastUsed(String handle, String date);

  /// No description provided for @agentsNeverUsed.
  ///
  /// In en, this message translates to:
  /// **'@{handle} · never signed in'**
  String agentsNeverUsed(String handle);

  /// No description provided for @agentsNoToken.
  ///
  /// In en, this message translates to:
  /// **'@{handle} · no token'**
  String agentsNoToken(String handle);

  /// No description provided for @agentsNewToken.
  ///
  /// In en, this message translates to:
  /// **'New token'**
  String get agentsNewToken;

  /// No description provided for @agentsRevoke.
  ///
  /// In en, this message translates to:
  /// **'Take back token'**
  String get agentsRevoke;

  /// No description provided for @agentsRevokeTitle.
  ///
  /// In en, this message translates to:
  /// **'Take back @{handle}\'s token?'**
  String agentsRevokeTitle(String handle);

  /// No description provided for @agentsRevokeMessage.
  ///
  /// In en, this message translates to:
  /// **'It signs in no more, and its sessions end, until you give it a new token.'**
  String get agentsRevokeMessage;

  /// No description provided for @agentsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get agentsDelete;

  /// No description provided for @agentsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete @{handle}?'**
  String agentsDeleteTitle(String handle);

  /// No description provided for @agentsDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Its account goes, and with it its memberships.'**
  String get agentsDeleteMessage;

  /// No description provided for @agentsActions.
  ///
  /// In en, this message translates to:
  /// **'Options for @{handle}'**
  String agentsActions(String handle);

  /// No description provided for @agentProblemAgentsOff.
  ///
  /// In en, this message translates to:
  /// **'This instance doesn\'t allow agents.'**
  String get agentProblemAgentsOff;

  /// No description provided for @agentProblemTooMany.
  ///
  /// In en, this message translates to:
  /// **'You have as many agents as you may ({count}).'**
  String agentProblemTooMany(int count);

  /// No description provided for @agentProblemNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'This name is too long.'**
  String get agentProblemNameTooLong;

  /// No description provided for @agentProblemNotFound.
  ///
  /// In en, this message translates to:
  /// **'This agent is gone.'**
  String get agentProblemNotFound;

  /// No description provided for @agentProblemFailed.
  ///
  /// In en, this message translates to:
  /// **'The instance couldn\'t be reached. Try again.'**
  String get agentProblemFailed;

  /// No description provided for @agentOf.
  ///
  /// In en, this message translates to:
  /// **'Agent of @{owner}'**
  String agentOf(String owner);

  /// Naming an agent an operator, or granting it an assistant, refused
  ///
  /// In en, this message translates to:
  /// **'An agent can\'t be an operator or be granted assistants.'**
  String get operatorIsAgent;

  /// The members of a shared studyset couldn't be read or changed
  ///
  /// In en, this message translates to:
  /// **'Your instance couldn\'t be reached.'**
  String get shareMembersUnreachable;

  /// Button inviting someone to a shared studyset
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get shareInvite;

  /// Title of the invite dialog
  ///
  /// In en, this message translates to:
  /// **'Invite someone'**
  String get shareInviteTitle;

  /// Label of an email address field when joining by an invitation mailed
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get shareInviteAddress;

  /// Field of the invite dialog: a handle, or an address noticed as one
  ///
  /// In en, this message translates to:
  /// **'Handle or email address'**
  String get shareInviteWho;

  /// Below the invite dialog's field while it holds a handle
  ///
  /// In en, this message translates to:
  /// **'Their @handle on your instance, or an email address to mail them a link.'**
  String get shareInviteHandleHint;

  /// A member's role in a shared studyset
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get shareRoleOwner;

  /// A member's role in a shared studyset
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get shareRoleEditor;

  /// A member's role in a shared studyset
  ///
  /// In en, this message translates to:
  /// **'Viewer'**
  String get shareRoleViewer;

  /// Marks the person's own row among the members
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get shareYou;

  /// Marks a member who hasn't accepted yet
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get shareInvited;

  /// Marks a member whose keys changed since this device saw them
  ///
  /// In en, this message translates to:
  /// **'keys changed'**
  String get shareKeysChanged;

  /// Marks a member whose safety code the person compared
  ///
  /// In en, this message translates to:
  /// **'Safety code compared'**
  String get shareCompared;

  /// Tooltip of a member's menu
  ///
  /// In en, this message translates to:
  /// **'Member options'**
  String get shareMemberOptions;

  /// Gives a member the Editor role
  ///
  /// In en, this message translates to:
  /// **'Make editor'**
  String get shareMakeEditor;

  /// Gives a member the Viewer role
  ///
  /// In en, this message translates to:
  /// **'Make viewer'**
  String get shareMakeViewer;

  /// Hands the shared studyset on to a member
  ///
  /// In en, this message translates to:
  /// **'Make owner'**
  String get shareMakeOwner;

  /// Asks before handing a shared studyset on
  ///
  /// In en, this message translates to:
  /// **'Make {name} its owner?'**
  String shareMakeOwnerTitle(String name);

  /// What handing a shared studyset on does
  ///
  /// In en, this message translates to:
  /// **'They decide who it is shared with from then on. You stay an editor.'**
  String get shareMakeOwnerBody;

  /// Removes a member from a shared studyset
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get shareRemove;

  /// Asks before removing a member
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String shareRemoveTitle(String name);

  /// What removing a member does
  ///
  /// In en, this message translates to:
  /// **'They no longer see it or anything written in it from now on.'**
  String get shareRemoveBody;

  /// Leaves a shared studyset
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get shareLeave;

  /// Asks before leaving a shared studyset
  ///
  /// In en, this message translates to:
  /// **'Leave {title}?'**
  String shareLeaveTitle(String title);

  /// Asks the owner who takes a shared studyset on as they leave
  ///
  /// In en, this message translates to:
  /// **'Who owns it after you?'**
  String get shareLeaveNextOwner;

  /// Deletes a shared studyset with everything in it, for every member
  ///
  /// In en, this message translates to:
  /// **'Delete for everyone'**
  String get shareDeleteForEveryone;

  /// Asks before deleting a shared studyset
  ///
  /// In en, this message translates to:
  /// **'Delete {title} for everyone?'**
  String shareDeleteTitle(String title);

  /// An invitation was refused
  ///
  /// In en, this message translates to:
  /// **'Nobody on your instance has that handle.'**
  String get shareRefusedNoHandle;

  /// An invitation was refused
  ///
  /// In en, this message translates to:
  /// **'They are a member or invited already.'**
  String get shareRefusedAlreadyMember;

  /// Leaving was refused
  ///
  /// In en, this message translates to:
  /// **'You\'re its only member: delete it instead.'**
  String get shareRefusedLastMember;

  /// A change to a shared studyset was refused
  ///
  /// In en, this message translates to:
  /// **'Only its owner can do that.'**
  String get shareRefusedNotAllowed;

  /// Title of the safety code sheet
  ///
  /// In en, this message translates to:
  /// **'Safety code with {name}'**
  String safetyCodeTitle(String name);

  /// How to use a safety code
  ///
  /// In en, this message translates to:
  /// **'Compare this with the code {name} sees for you, in person or on a call. If they match, nobody stands between you, not even your instance.'**
  String safetyCodeHowTo(String name);

  /// Warns that a member's keys changed
  ///
  /// In en, this message translates to:
  /// **'{name}\'s keys changed since this device last saw them. That happens after a new password without the recovery phrase, or if someone stands between you. Compare the code before trusting them.'**
  String safetyCodeChanged(String name);

  /// Marks a safety code compared
  ///
  /// In en, this message translates to:
  /// **'Mark as compared'**
  String get safetyCodeMarkCompared;

  /// Trusts a member's changed keys after comparing
  ///
  /// In en, this message translates to:
  /// **'Trust the new keys'**
  String get safetyCodeTrustNew;

  /// Below the address field of the invite dialog
  ///
  /// In en, this message translates to:
  /// **'They get a link by mail. Only whoever reads that mailbox can join, and the instance keeps the address only as a fingerprint.'**
  String get shareInviteEmailHint;

  /// Snack bar once an invitation by email went out
  ///
  /// In en, this message translates to:
  /// **'Invitation mailed to {address}'**
  String shareInviteMailed(String address);

  /// A member row's name for an invitation mailed to an address, which members never see
  ///
  /// In en, this message translates to:
  /// **'Invited by email'**
  String get shareInvitedByEmail;

  /// Switch on the Share sheet letting people join by the studyset's link
  ///
  /// In en, this message translates to:
  /// **'Join by link'**
  String get shareLinkTitle;

  /// Below the switch for joining by link
  ///
  /// In en, this message translates to:
  /// **'Anyone with the link can join as a Viewer. Switching it off ends the link for good.'**
  String get shareLinkHint;

  /// Button copying the studyset's join link
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get shareLinkCopy;

  /// Snack bar once the join link is copied
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get shareLinkCopied;

  /// An invitation or code refused for an address that isn't one
  ///
  /// In en, this message translates to:
  /// **'That isn\'t an email address.'**
  String get shareRefusedNotAnAddress;

  /// An invitation or code refused as too many went out this hour
  ///
  /// In en, this message translates to:
  /// **'Too many mails to that address for now. Try again in an hour.'**
  String get shareRefusedTooManyMails;

  /// An invitation or code whose mail failed
  ///
  /// In en, this message translates to:
  /// **'The mail couldn\'t be sent. Try again later.'**
  String get shareRefusedMailFailed;

  /// An invitation by email refused as the person has no handle
  ///
  /// In en, this message translates to:
  /// **'An invitation by mail names you by your handle: choose one in your profile first.'**
  String get shareRefusedHandleNeeded;

  /// Field of the Join sheet taking a pasted link
  ///
  /// In en, this message translates to:
  /// **'Link or code'**
  String get joinLinkLabel;

  /// Button looking up a pasted join link
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get joinContinue;

  /// Who invites, where they have no public profile
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get joinSomeone;

  /// Above the address field of an invitation by email
  ///
  /// In en, this message translates to:
  /// **'This invitation went to an email address. Type it, and you\'ll get a code there that shows it\'s yours.'**
  String get joinEmailHint;

  /// Button mailing a code to accept an invitation
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get joinSendCode;

  /// Once a code to join was mailed
  ///
  /// In en, this message translates to:
  /// **'A code is on its way to {address}.'**
  String joinCodeSent(String address);

  /// Field taking the mailed code
  ///
  /// In en, this message translates to:
  /// **'Code from the mail'**
  String get joinCodeLabel;

  /// Button joining the shared studyset
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get joinAction;

  /// A join link to a studyset the person is in already
  ///
  /// In en, this message translates to:
  /// **'You\'re a member already.'**
  String get joinAlreadyMember;

  /// A join link that holds no more
  ///
  /// In en, this message translates to:
  /// **'This link holds no more: it was switched off, has lapsed or was used already.'**
  String get joinNotFound;

  /// A mailed code typed wrong
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t right.'**
  String get joinWrongCode;

  /// A mailed code used, tried too often or too old
  ///
  /// In en, this message translates to:
  /// **'This code is no longer valid. Send a new one.'**
  String get joinCodeExpired;

  /// A code proving another address than the one invited
  ///
  /// In en, this message translates to:
  /// **'This invitation went to another address.'**
  String get joinOtherAddress;

  /// Heading of the Inbox's invitations waiting for Join or Decline
  ///
  /// In en, this message translates to:
  /// **'Invitations'**
  String get inboxInvitations;

  /// Button declining an invitation to a shared studyset
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get inboxDecline;

  /// Heading of the Inbox's studysets shared with the person
  ///
  /// In en, this message translates to:
  /// **'Shared with you'**
  String get inboxShared;

  /// An Inbox entry of a studyset shared with the person
  ///
  /// In en, this message translates to:
  /// **'@{handle} shared {title} with you'**
  String inboxSharedBy(String handle, String title);

  /// An Inbox entry of a studyset shared by someone without a public profile
  ///
  /// In en, this message translates to:
  /// **'{title} was shared with you'**
  String inboxSharedNoHandle(String title);

  /// Button opening a studyset shared with the person
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get inboxSharedOpen;

  /// Handing a shared space on to an agent, refused
  ///
  /// In en, this message translates to:
  /// **'An agent can\'t own what it is invited to.'**
  String get shareRefusedAgentOwner;

  /// Marks a member that is an agent, a program acting for its owner
  ///
  /// In en, this message translates to:
  /// **'Agent'**
  String get shareAgent;

  /// No description provided for @joinWithLink.
  ///
  /// In en, this message translates to:
  /// **'Join with a link'**
  String get joinWithLink;

  /// After a long press on the person's handle in the Profile's header copied it
  ///
  /// In en, this message translates to:
  /// **'Handle copied'**
  String get profileHandleCopied;

  /// Names the person's picture shown large, for screen readers
  ///
  /// In en, this message translates to:
  /// **'Profile picture'**
  String get profilePictureShown;

  /// Title of the sheet explaining a handle, opened by a tap on it in the Profile's header, as Moshidon's
  ///
  /// In en, this message translates to:
  /// **'What\'s in a handle?'**
  String get handleSheetTitle;

  /// No description provided for @handleSheetYours.
  ///
  /// In en, this message translates to:
  /// **'Your handle'**
  String get handleSheetYours;

  /// No description provided for @handleSheetUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get handleSheetUsername;

  /// No description provided for @handleSheetUsernameText.
  ///
  /// In en, this message translates to:
  /// **'Yours alone on this instance. Someone on another instance may have the same name.'**
  String get handleSheetUsernameText;

  /// No description provided for @handleSheetInstance.
  ///
  /// In en, this message translates to:
  /// **'Instance'**
  String get handleSheetInstance;

  /// No description provided for @handleSheetInstanceText.
  ///
  /// In en, this message translates to:
  /// **'Where your account lives: the same account in every Halkyon app on it.'**
  String get handleSheetInstanceText;

  /// No description provided for @handleSheetClosing.
  ///
  /// In en, this message translates to:
  /// **'Because your handle says who you are and where you are, others can find you by it, to share with you or invite you.'**
  String get handleSheetClosing;

  /// No description provided for @handleSheetGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get handleSheetGotIt;

  /// The password manager gives no PRF (D9)
  ///
  /// In en, this message translates to:
  /// **'Your password manager can\'t unlock an account with a passkey. Proton Pass can, for one.'**
  String get keyAccountPasskeyNoPrf;

  /// No password manager answers for passkeys on the device
  ///
  /// In en, this message translates to:
  /// **'Set up a password manager for passkeys first, in your device\'s settings or in your browser.'**
  String get keyAccountPasskeyUnsupported;

  /// Adds a passkey, on the Passkeys sheet and a new account's step
  ///
  /// In en, this message translates to:
  /// **'Add a passkey'**
  String get passkeysAdd;

  /// A passkey whose password manager names none known
  ///
  /// In en, this message translates to:
  /// **'Passkey'**
  String get passkeysOther;

  /// When a passkey was added
  ///
  /// In en, this message translates to:
  /// **'Added {date}'**
  String passkeysAdded(String date);

  /// When a passkey was added and last signed in
  ///
  /// In en, this message translates to:
  /// **'Added {added}, last used {used}'**
  String passkeysUsed(String added, String used);

  /// Removes a passkey, after asking
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get passkeysRemove;

  /// On the password sign-in sheet, where passkeys work (ADR 0084, D15)
  ///
  /// In en, this message translates to:
  /// **'Sign in with a passkey'**
  String get passwordPasskeySignIn;

  /// The person closed the passkeys' sheet
  ///
  /// In en, this message translates to:
  /// **'No passkey was chosen.'**
  String get passwordPasskeyCancelled;

  /// Signing in found no passkey
  ///
  /// In en, this message translates to:
  /// **'Your password manager has no passkey for this instance.'**
  String get passwordPasskeyNone;

  /// The instance refused a passkey's answer
  ///
  /// In en, this message translates to:
  /// **'This passkey doesn\'t sign in here: it was removed, or the account was reset. Sign in with your password, then add a new one.'**
  String get passwordPasskeyRefused;

  /// Adding a passkey kept already
  ///
  /// In en, this message translates to:
  /// **'Your account has this passkey already.'**
  String get passwordPasskeyExists;

  /// Adding one passkey too many
  ///
  /// In en, this message translates to:
  /// **'This account has as many passkeys as it can. Remove one first.'**
  String get passwordTooManyPasskeys;

  /// Removing a passkey that is gone
  ///
  /// In en, this message translates to:
  /// **'This passkey was removed already.'**
  String get passwordUnknownPasskey;

  /// The sheet that adds a passkey
  ///
  /// In en, this message translates to:
  /// **'Add a passkey'**
  String get passwordPasskeyAddTitle;

  /// What a passkey does, before one is made
  ///
  /// In en, this message translates to:
  /// **'A passkey in your password manager signs you in with your fingerprint, face or PIN, without your password or a code. Your password and recovery phrase stay as they are.'**
  String get passwordPasskeyAddIntro;

  /// Opens the device's sheet to make a passkey
  ///
  /// In en, this message translates to:
  /// **'Create passkey'**
  String get passwordPasskeyMake;

  /// Asks for the owner's proof once a passkey is made
  ///
  /// In en, this message translates to:
  /// **'Your passkey is made. Confirm with your password and a code to add it to your account.'**
  String get passwordPasskeyConfirmIntro;

  /// What removing a passkey does
  ///
  /// In en, this message translates to:
  /// **'It no longer signs you in. Remove it from your password manager too.'**
  String get passwordPasskeyRemoveIntro;

  /// Asked before removing a passkey
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String passwordPasskeyRemoveTitle(String name);

  /// A passkey's host and when it was added or last used
  ///
  /// In en, this message translates to:
  /// **'{host} · {used}'**
  String passwordPasskeyOn(String host, String used);
}

class _HalkyonAppLocalizationsDelegate
    extends LocalizationsDelegate<HalkyonAppLocalizations> {
  const _HalkyonAppLocalizationsDelegate();

  @override
  Future<HalkyonAppLocalizations> load(Locale locale) {
    return SynchronousFuture<HalkyonAppLocalizations>(
      lookupHalkyonAppLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_HalkyonAppLocalizationsDelegate old) => false;
}

HalkyonAppLocalizations lookupHalkyonAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'en':
      {
        switch (locale.countryCode) {
          case 'GB':
            return HalkyonAppLocalizationsEnGb();
          case 'US':
            return HalkyonAppLocalizationsEnUs();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return HalkyonAppLocalizationsDe();
    case 'en':
      return HalkyonAppLocalizationsEn();
  }

  throw FlutterError(
    'HalkyonAppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
