import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_keys/halkyone_keys.dart' show newPasswordMinLength;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// [at] as a day and a time in the app's language, in local time.
String passwordMoment(BuildContext context, DateTime at) => DateFormat.yMMMMd(
  Localizations.localeOf(context).toLanguageTag(),
).add_jm().format(at.toLocal());

/// [failed] in the app's words.
String passwordProblemText(BuildContext context, PasswordFailed failed) {
  final l10n = HalkyonAppLocalizations.of(context);
  return switch (failed.problem) {
    PasswordProblem.wrongCredentials => l10n.passwordWrongCredentials,
    PasswordProblem.tooManyAttempts => l10n.passwordTooManyAttempts,
    PasswordProblem.setupIncomplete => l10n.passwordSetupIncomplete,
    PasswordProblem.notDue => switch (failed.takesEffectAt) {
      final at? => l10n.passwordNotDue(passwordMoment(context, at)),
      null => l10n.passwordNotDueYet,
    },
    PasswordProblem.codesWait => switch (failed.takesEffectAt) {
      final at? => l10n.passwordCodesWait(passwordMoment(context, at)),
      null => l10n.passwordTooManyAttempts,
    },
    PasswordProblem.sessionEnded => l10n.passwordSessionEnded,
    PasswordProblem.signedInBefore => l10n.passwordSignedInBefore,
    PasswordProblem.noReset => l10n.passwordNoReset,
    PasswordProblem.passwordExists => l10n.passwordExists,
    PasswordProblem.addressTaken => l10n.passwordAddressTaken,
    PasswordProblem.addressUnknown => l10n.passwordAddressUnknown,
    PasswordProblem.noPassword => l10n.passwordNoPassword,
    PasswordProblem.wrongCode => l10n.passwordWrongCode,
    PasswordProblem.lastAuthenticator => l10n.passwordLastAuthenticator,
    PasswordProblem.tooManyAuthenticators => l10n.passwordTooManyAuthenticators,
    PasswordProblem.unknownAuthenticator => l10n.passwordUnknownAuthenticator,
    PasswordProblem.invalidSetup => l10n.passwordInvalidSetup,
    PasswordProblem.challengeExpired => l10n.passwordChallengeExpired,
    PasswordProblem.unavailable => l10n.passwordUnavailable,
    PasswordProblem.notAnAddress => l10n.passwordNotAnAddress,
    PasswordProblem.tooManyCodes => l10n.passwordTooManyCodes,
    PasswordProblem.wrongMailCode => l10n.passwordWrongMailCode,
    PasswordProblem.tooManyMailTries => l10n.passwordTooManyMailTries,
    PasswordProblem.mailCodeExpired => l10n.passwordMailCodeExpired,
    PasswordProblem.mailFailed => l10n.passwordMailFailed,
    PasswordProblem.otherAddressLinked => l10n.passwordOtherAddressLinked,
    PasswordProblem.handleInvalid => l10n.handleInvalid,
    PasswordProblem.handleReserved => l10n.handleReserved,
    PasswordProblem.handleTaken => l10n.handleTaken,
    PasswordProblem.tooManyHandleChecks => l10n.handleTooManyChecks,
    PasswordProblem.notAPhrase => l10n.passwordNotAPhrase,
    PasswordProblem.phraseDoesNotFit => l10n.passwordPhraseDoesNotFit,
    PasswordProblem.passwordUnusable => l10n.passwordUnusable,
    PasswordProblem.passwordTooShort => l10n.passwordTooShort(
      newPasswordMinLength,
    ),
    PasswordProblem.instanceUnproven => l10n.passwordInstanceUnproven,
    PasswordProblem.unsafeCosts => l10n.passwordUnsafeCosts,
    PasswordProblem.keysMissing => l10n.passwordKeysMissing,
    PasswordProblem.signUpsClosed => l10n.signUpsClosed,
    PasswordProblem.tooManyWaiting => l10n.signUpsTooManyWaiting,
    PasswordProblem.passkeyCancelled => l10n.passwordPasskeyCancelled,
    PasswordProblem.passkeyNone => l10n.passwordPasskeyNone,
    PasswordProblem.passkeyNoPrf => l10n.keyAccountPasskeyNoPrf,
    PasswordProblem.passkeysUnsupported => l10n.keyAccountPasskeyUnsupported,
    PasswordProblem.passkeyRefused => l10n.passwordPasskeyRefused,
    PasswordProblem.passkeyExists => l10n.passwordPasskeyExists,
    PasswordProblem.tooManyPasskeys => l10n.passwordTooManyPasskeys,
    PasswordProblem.unknownPasskey => l10n.passwordUnknownPasskey,
    PasswordProblem.failed => l10n.passwordFailed,
  };
}

/// The language codes by mail and notices are worded in: the app's, where
/// the instance speaks it, else English.
String mailLanguageOf(BuildContext context) =>
    switch (Localizations.localeOf(context).languageCode) {
      'de' => 'de',
      _ => 'en',
    };
