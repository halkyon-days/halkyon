import 'package:halkyone_base_server/src/auth/email.dart';
import 'package:serverpod/serverpod.dart';

/// The shortest key of the instance taken for password sign-in: shorter, it
/// could be guessed itself.
const passwordKeyMinLength = 32;

/// The instance's own keys password sign-in needs (ADR 0017), from its
/// passwords, each kept outside the database: `totpKey` seals the
/// authenticators' secrets, `recoveryCodeKey` keys the recovery codes'
/// hashes, and `decoyKey` makes the answers for addresses nobody has, so they
/// look like an account's.
typedef PasswordKeys = ({
  String totpKey,
  String recoveryCodeKey,
  String decoyKey,
});

/// The passwords' names of the keys, as `SERVERPOD_PASSWORD_<name>` and in
/// a deploy's `.env` (`TOTP_KEY`, `RECOVERY_CODE_KEY`, `SIGN_IN_DECOY_KEY`).
const _totpKey = 'totpKey';
const _recoveryCodeKey = 'recoveryCodeKey';
const _decoyKey = 'signInDecoyKey';

/// [pod]'s keys for password sign-in; null while any of them is missing (no
/// password sign-in here: an operator who hasn't set them up yet keeps every
/// other way in). Throws a [StateError] for a key set but shorter than
/// [passwordKeyMinLength] ([passwordKeysFrom]).
PasswordKeys? passwordKeysOf(Serverpod pod) => switch (_keysOf[pod]) {
  (:final keys) => keys,
  null => passwordKeysFrom(pod.getPassword),
};

/// Throws a [StateError] where one of [pod]'s keys for password sign-in is
/// set but too short: hosts call it as they start (`addInstanceRoutes`), so
/// a weak key stops the server rather than protecting nothing.
void checkPasswordKeys(Serverpod pod) => passwordKeysOf(pod);

/// The keys for password sign-in that [password] (a pod's passwords, by
/// name) holds; null while any of them is missing, empty counting as unset
/// (Compose passes unset variables on as empty strings). Throws a
/// [StateError] for a key set but shorter than [passwordKeyMinLength].
PasswordKeys? passwordKeysFrom(String? Function(String name) password) {
  final totp = _keyFrom(password, _totpKey);
  final recovery = _keyFrom(password, _recoveryCodeKey);
  final decoy = _keyFrom(password, _decoyKey);
  if (totp == null || recovery == null || decoy == null) {
    return null;
  }
  return (totpKey: totp, recoveryCodeKey: recovery, decoyKey: decoy);
}

/// The key [password] holds under [name]; null for none, empty counting as
/// unset. Throws a [StateError] for one shorter than
/// [passwordKeyMinLength].
String? _keyFrom(String? Function(String name) password, String name) {
  final value = password(name) ?? '';
  if (value.isEmpty) {
    return null;
  }
  if (value.length < passwordKeyMinLength) {
    throw StateError(
      'The password $name is ${value.length} characters long: it must be '
      'at least $passwordKeyMinLength (e.g. `openssl rand -hex 32`).',
    );
  }
  return value;
}

/// Whether people sign in with a password and TOTP on [pod]: it holds the
/// register's keys, and email sign-in's pepper and mailer, since the
/// addresses' hashes are made with the one and codes and notices of resets
/// go out through the other ([emailSignInAvailable]). The only way into an
/// account since SimpleLogin's went (ADR 0055, D6), so no setting chooses
/// it: without these, the instance offers no way in at all.
bool passwordSignInAvailable(Serverpod pod) =>
    passwordKeysOf(pod) != null && emailSignInAvailable(pod);

/// Puts [keys] in place of [pod]'s passwords' keys, null meaning none
/// whatever the passwords hold: tests do, so a test run's passwords (CI's
/// throwaway keys, or none) change nothing.
void usePasswordKeys(Serverpod pod, PasswordKeys? keys) =>
    _keysOf[pod] = (keys: keys);

final _keysOf = Expando<({PasswordKeys? keys})>('Password keys');
