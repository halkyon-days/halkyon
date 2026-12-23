import 'dart:io';

import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// Who may make an account on [pod]'s instance, as its operator says
/// (`SIGN_UP`, Halkyon's ADR 0021, D19): open where unset. The
/// register's alone counts: a member asks the register. Throws a
/// [StateError] for a value it doesn't know ([signUpModeFrom]), which hosts
/// check as they start (`addInstanceRoutes`).
SignUpMode signUpModeOf(Serverpod pod) => switch (_modeOf[pod]) {
  (:final mode?) => mode,
  _ => signUpModeFrom(Platform.environment['SIGN_UP']),
};

/// The mode [value] (`SIGN_UP`) names, whatever its case: `open`,
/// `approval` or `closed`; open for none (unset or empty, as Compose passes
/// an unset variable). Throws a [StateError] for anything else.
SignUpMode signUpModeFrom(String? value) {
  final name = (value ?? '').trim().toLowerCase();
  if (name.isEmpty) {
    return SignUpMode.open;
  }
  return SignUpMode.values.asNameMap()[name] ??
      (throw StateError(
        'SIGN_UP is "$value": it is '
        '${SignUpMode.values.map((mode) => mode.name).join(', ')}.',
      ));
}

/// Puts [mode] in place of the operator's `SIGN_UP` on [pod], null meaning
/// what the environment says: tests do.
void useSignUpMode(Serverpod pod, SignUpMode? mode) =>
    _modeOf[pod] = (mode: mode);

final _modeOf = Expando<({SignUpMode? mode})>('Sign-up mode');
