import 'dart:developer';

import 'package:halkyone_app/src/password/model/password_failed.dart';

/// [error] as the refusal a sheet shows: a [PasswordFailed] as it is,
/// anything else (an instance's malformed answer, libsodium's or the
/// keyring's own errors) as [PasswordProblem.failed], logged by its type
/// alone, so a sheet is never left busy and never closes on an error it
/// didn't expect (ADR 0017's full reading).
PasswordFailed asPasswordFailed(Object error) {
  if (error is PasswordFailed) {
    return error;
  }
  logUnexpected(error);
  return const PasswordFailed(PasswordProblem.failed);
}

/// Logs [error] by its type alone: what it says may hold a secret.
void logUnexpected(Object error) =>
    log('Failed unexpectedly: ${error.runtimeType}', name: 'Passwords');
