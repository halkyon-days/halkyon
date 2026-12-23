import 'dart:io';

import 'package:serverpod/serverpod.dart';

/// Whether people may make agents on [pod]'s instance (Halkyon's ADR 0044,
/// D45): unless its operator switched them off (`AGENTS=off`). The
/// register's alone counts: a member asks the register. Throws a
/// [StateError] for a value it doesn't know ([agentsOfferedFrom]).
bool agentsOfferedOn(Serverpod pod) => switch (_offeredOf[pod]) {
  (:final offered?) => offered,
  _ => agentsOfferedFrom(Platform.environment['AGENTS']),
};

/// Whether [value] (`AGENTS`), whatever its case, offers agents: `on`, or
/// none (unset or empty, as Compose passes an unset variable); `off`
/// refuses them. Throws a [StateError] for anything else.
bool agentsOfferedFrom(String? value) =>
    switch ((value ?? '').trim().toLowerCase()) {
      '' || 'on' => true,
      'off' => false,
      _ => throw StateError('AGENTS is "$value": it is on or off.'),
    };

/// Puts [offered] in place of the operator's `AGENTS` on [pod], null
/// meaning what the environment says: tests do.
void useAgents(Serverpod pod, bool? offered) =>
    _offeredOf[pod] = (offered: offered);

final _offeredOf = Expando<({bool? offered})>('Agents offered');
