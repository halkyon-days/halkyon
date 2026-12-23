import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:halkyone_base_server/src/auth/email.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/operator/operators.dart';
import 'package:halkyone_base_server/src/push/web_push_crypto.dart';
import 'package:halkyone_base_server/src/register/accounts_mode.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// The `instance` command of every server's image (ADR 0057, D3, D4): what
// an operator does on the host, through Compose, never over the network.
// Each server's `bin/instance.dart` hands it its pod; the logic is here,
// once.

/// What `instance` says where it is called wrongly.
const instanceUsage = '''
Usage:
  instance secrets                     a new .env's secrets for this app
  instance operator <address>          names the account an operator,
                                       approving it should it wait
  instance operator --remove <address> takes the role back (never the last)
  instance operators                   lists the operators
  instance waiting                     lists the accounts waiting, with
                                       the four words their screen shows
  instance approve <address>           approves the account waiting''';

/// Builds the app's pod from [args] (Serverpod's own: `--mode` and the
/// rest) with its configuration through [override], as its `run` does,
/// without starting it.
typedef QuietPodBuilder = Serverpod Function(
  List<String> args,
  ServerpodConfig Function(ServerpodConfig) override,
);

/// Runs `instance` with [args], the secrets' variables named with
/// [prefix] (`HALKYON`), the database reached through [buildPod]'s pod,
/// quiet ([quietConfig]); what it says to [out], what it refuses to [err].
/// Returns the exit code: 0 done, 1 refused, 64 called wrongly (sysexits'
/// EX_USAGE).
Future<int> runInstanceCommand(
  List<String> args, {
  required String prefix,
  required QuietPodBuilder buildPod,
  StringSink? out,
  StringSink? err,
}) async {
  final said = out ?? stdout;
  final refused = err ?? stderr;
  final Future<List<String>> Function(Session)? onDatabase;
  switch (args) {
    case ['secrets']:
      newSecrets(prefix).forEach(said.writeln);
      return 0;
    case ['operator', final address] when !address.startsWith('-'):
      onDatabase = (session) async => [
        await nameOperatorByAddress(session, address),
      ];
    case ['operator', '--remove', final address]:
      onDatabase = (session) async => [
        await takeBackOperatorByAddress(session, address),
      ];
    case ['operators']:
      onDatabase = operatorLines;
    case ['waiting']:
      onDatabase = waitingLines;
    case ['approve', final address] when !address.startsWith('-'):
      onDatabase = (session) async => [
        await approveByAddress(session, address),
      ];
    default:
      refused.writeln(instanceUsage);
      return 64;
  }
  // Serverpod's lines of its start and stop, on stdout, would mix with what
  // the command says; it reads whether to print them once, as the program
  // starts, so the command runs itself once more with them silenced.
  if (Platform.environment[_silence] != '1') {
    final script = Platform.script.toFilePath();
    final again = await Process.start(
      Platform.resolvedExecutable,
      [
        ...Platform.executableArguments,
        // Run from source (`dart run`); compiled, the executable is the
        // program.
        if (script.endsWith('.dart')) script,
        ...args,
      ],
      environment: {_silence: '1'},
      mode: ProcessStartMode.inheritStdio,
    );
    return await again.exitCode;
  }
  final pod = buildPod([
    '--mode',
    Platform.environment['runmode'] ?? 'production',
  ], quietConfig);
  await pod.start(runInGuardedZone: false);
  try {
    final session = await pod.createSession(enableLogging: false);
    try {
      (await onDatabase(session)).forEach(said.writeln);
      return 0;
    } on InstanceCommandRefused catch (refusal) {
      refused.writeln(refusal.message);
      return 1;
    } finally {
      await session.close();
    }
  } finally {
    await pod.shutdown(exitProcess: false);
  }
}

const _silence = 'SERVERPOD_SILENCE_LIFECYCLE_MESSAGES';

/// [configured] serving nothing reachable (ADR 0057, D4): its API server on
/// a port the system picks (Serverpod opens its database in `start` alone,
/// with an API server), no web or insights server, no scheduled calls, no
/// migrations and no maintenance; its database and mode as they are.
ServerpodConfig quietConfig(ServerpodConfig configured) => ServerpodConfig(
  apiServer: ServerConfig(
    port: 0,
    publicScheme: configured.apiServer.publicScheme,
    publicHost: configured.apiServer.publicHost,
    publicPort: configured.apiServer.publicPort,
  ),
  runMode: configured.runMode,
  serverId: configured.serverId,
  loggingMode: configured.loggingMode,
  database: configured.database,
  redis: configured.redis,
  serviceSecret: configured.serviceSecret,
  futureCallExecutionEnabled: false,
  validateHeaders: configured.validateHeaders,
);

/// A new .env's secrets for the app whose variables start with [prefix]
/// (ADR 0057, D3), one `NAME=value` line each: 32 random bytes in hex for
/// the database's password, the peppers and ADR 0017's keys, and a new
/// VAPID key in base64url (ADR 0054). Never print them again for an
/// instance that runs: each is to be kept as it is.
List<String> newSecrets(String prefix) {
  final random = Random.secure();
  String hex() => [
    for (var i = 0; i < 32; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
  final vapid = base64Url.encode(newVapidKeys().private).replaceAll('=', '');
  return [
    for (final name in const [
      'POSTGRES_PASSWORD',
      'SESSION_KEY_HASH_PEPPER',
      'EMAIL_SIGN_IN_PEPPER',
      'TOTP_KEY',
      'RECOVERY_CODE_KEY',
      'SIGN_IN_DECOY_KEY',
    ])
      '${prefix}_$name=${hex()}',
    '${prefix}_PUSH_VAPID_PRIVATE_KEY=$vapid',
  ];
}

/// Why `instance` changed nothing, said as the operator reads it.
final class InstanceCommandRefused implements Exception {
  const InstanceCommandRefused(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Names the account with the address [typed] an operator, approving it
/// should it wait (ADR 0057, D4); what to say of it.
Future<String> nameOperatorByAddress(Session session, String typed) async {
  final (address, account) = await _accountOf(session, typed);
  if (await _operates(session, account)) {
    return '$address is operator already.';
  }
  try {
    return await nameOperatorAccount(session, account)
        ? '$address: approved and named operator.'
        : '$address: named operator.';
  } on OperatorRefusedException catch (refusal) {
    throw InstanceCommandRefused(switch (refusal.reason) {
      OperatorRefusal.isAgent =>
        '$address is an agent, which operates nothing.',
      _ => '$address: ${refusal.reason.name}.',
    });
  }
}

/// Takes the operator's role back from the account with the address
/// [typed] (ADR 0057, D4), never from the last; what to say of it.
Future<String> takeBackOperatorByAddress(Session session, String typed) async {
  final (address, account) = await _accountOf(session, typed);
  try {
    await takeBackOperator(session, account);
  } on OperatorRefusedException catch (refusal) {
    throw InstanceCommandRefused(switch (refusal.reason) {
      OperatorRefusal.lastOperator =>
        '$address is the last operator: name another first.',
      OperatorRefusal.notFound => '$address is no operator.',
      _ => '$address: ${refusal.reason.name}.',
    });
  }
  return '$address is no operator any more.';
}

/// The instance's operators, one line each: the handle and the account, by
/// handle (addresses are kept as keyed hashes alone, so none is shown).
Future<List<String>> operatorLines(Session session) async {
  _ownAccounts(session);
  final operators = await operatorAccounts(session);
  if (operators.isEmpty) {
    return const ['No operator yet.'];
  }
  return [
    for (final operator in operators)
      '${_handleOf(operator)}  ${operator.account}',
  ];
}

/// The accounts waiting for an operator, new or suspended, the longest
/// waiting first, one line each: the handle, the four words its wait
/// screen shows (compared with the person before approving, Halkyon's ADR
/// 0021, D33) and the account (22 Nov 2026: an operator who couldn't sign
/// in could approve nobody).
Future<List<String>> waitingLines(Session session) async {
  _ownAccounts(session);
  final waiting = <AccountOverview>[];
  while (true) {
    final page = await waitingAccounts(session, offset: waiting.length);
    waiting.addAll(page);
    if (page.length < maxAccountsFound) {
      break;
    }
  }
  if (waiting.isEmpty) {
    return const ['Nobody is waiting.'];
  }
  return [
    for (final account in waiting)
      [
        _handleOf(account),
        (account.words ?? const []).join(' '),
        '${account.account}',
        if (account.suspended) '(suspended)',
      ].join('  '),
  ];
}

/// Approves the account with the address [typed], new or suspended, as the
/// operator's screen does; what to say of it. Refused for an account that
/// doesn't wait.
Future<String> approveByAddress(Session session, String typed) async {
  final (address, account) = await _accountOf(session, typed);
  try {
    await approveAccount(session, account);
  } on OperatorRefusedException catch (refusal) {
    throw InstanceCommandRefused(switch (refusal.reason) {
      OperatorRefusal.notFound => '$address is not waiting.',
      _ => '$address: ${refusal.reason.name}.',
    });
  }
  return '$address: approved.';
}

/// The address [typed] means and the account it is the way in of; refused
/// for what is no address, a server that keeps no addresses and an address
/// nobody has.
Future<(String, UuidValue)> _accountOf(Session session, String typed) async {
  _ownAccounts(session);
  final address = normalizedAddress(typed);
  if (address == null) {
    throw InstanceCommandRefused('${typed.trim()} is no address.');
  }
  if ((session.serverpod.getPassword('emailSignInPepper') ?? '').isEmpty) {
    throw const InstanceCommandRefused(
      'This server keeps no addresses (no emailSignInPepper), so it finds '
      'nobody by one.',
    );
  }
  final hash = addressHash(session.serverpod, address);
  // SELECT "authUserId" FROM "email_identity" WHERE "addressHash" = $1
  final identity = await EmailIdentity.db.findFirstRow(
    session,
    where: (t) => t.addressHash.equals(hash),
  );
  if (identity == null) {
    throw InstanceCommandRefused('No account has the address $address.');
  }
  return (address, identity.authUserId);
}

/// Refuses on a member of a register (ADR 0016), whose accounts and
/// operators are the register's.
void _ownAccounts(Session session) {
  if (HalkyonBase.of(session.serverpod).accounts is MemberOfRegister) {
    throw const InstanceCommandRefused(
      "This server's accounts are its register's (ACCOUNT_REGISTER_URL): "
      "run this on the register's server.",
    );
  }
}

String _handleOf(AccountOverview operator) => switch (operator.handle) {
  final handle? => '@$handle',
  null => '(no handle)',
};

Future<bool> _operates(Session session, UuidValue account) async =>
    (await AuthServices.instance.authUsers.get(
      session,
      authUserId: account,
    )).scopeNames.contains(instanceOperator.name);
