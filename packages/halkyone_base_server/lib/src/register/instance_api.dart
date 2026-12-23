import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/src/auth/account.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/register/accounts_mode.dart';
import 'package:halkyone_base_server/src/register/deletion_notices.dart';
import 'package:halkyone_base_server/src/register/local_register.dart';
import 'package:halkyone_base_server/src/register/register_protocol.dart';
import 'package:halkyone_base_server/src/register/sessions_ended.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// The calls between an instance's services (ADR 0016), read into plain values
// so tests drive them without a web server; `instance_routes.dart` puts them
// on the web server. Every call carries the instance's shared secret: without
// it, or on a server without one, nothing is answered.

/// What a call between the instance's services is answered: an HTTP status
/// and a JSON body.
typedef InstanceAnswer = ({int status, Map<String, Object?> body});

const _unauthorized = (status: 401, body: <String, Object?>{'error': 'secret'});
const _notHere = (status: 404, body: <String, Object?>{'error': 'not here'});
const _unreadable = (status: 400, body: <String, Object?>{'error': 'request'});

/// Whether [authorization] (a request's header) carries the instance's
/// secret, which [pod] must have.
bool _carriesSecret(Serverpod pod, String? authorization) {
  final secret = instanceSecretOf(pod);
  if (secret == null || authorization == null) {
    return false;
  }
  const scheme = 'Bearer ';
  return authorization.startsWith(scheme) &&
      isInstanceSecret(authorization.substring(scheme.length), secret);
}

/// [body] as a JSON object; null for anything else.
Map<String, Object?>? _arguments(String body) {
  try {
    return switch (jsonDecode(body)) {
      final Map<String, Object?> arguments => arguments,
      _ => null,
    };
  } on FormatException {
    return null;
  }
}

/// The register answering a member's [operation] (`register_protocol.dart`),
/// asked with [body] (JSON) and [authorization] (the request's header). On
/// a server that is a member itself, nothing is answered.
Future<InstanceAnswer> answerMember(
  Session session,
  String operation,
  String body, {
  required String? authorization,
}) async {
  final pod = session.serverpod;
  if (!_carriesSecret(pod, authorization)) {
    return _unauthorized;
  }
  if (HalkyonBase.maybeOf(pod)?.accounts is MemberOfRegister) {
    return _notHere;
  }
  final arguments = _arguments(body);
  if (arguments == null) {
    return _unreadable;
  }
  try {
    final answer = await _answer(session, operation, _Arguments(arguments));
    return answer == null ? _notHere : (status: 200, body: answer);
  } on FormatException {
    return _unreadable;
  } on ProfileNotFoundException {
    return (status: 404, body: <String, Object?>{'notFound': 'profile'});
  } on Exception catch (error) {
    if (refusalJson(error) case final refusal?) {
      return (status: 409, body: <String, Object?>{'refusal': refusal});
    }
    rethrow;
  }
}

/// [operation]'s answer from this server's own register; null for an
/// operation it doesn't know.
Future<Map<String, Object?>?> _answer(
  Session session,
  String operation,
  _Arguments arguments,
) async {
  const register = LocalRegister();
  switch (operation) {
    case RegisterOperation.profileOf:
      final profile = await register.profileOf(session, arguments.id('person'));
      return {'profile': profile?.toJson()};
    case RegisterOperation.profilesOf:
      final profiles = await register.profilesOf(
        session,
        arguments.ids('people'),
      );
      return {
        'profiles': {
          for (final MapEntry(:key, :value) in profiles.entries)
            key.uuid: value.toJson(),
        },
      };
    case RegisterOperation.publicKeysOf:
      final keys = await register.publicKeysOf(
        session,
        arguments.ids('people'),
      );
      return {
        'keys': {
          for (final MapEntry(:key, :value) in keys.entries)
            key.uuid: {
              'encryption': base64Encode(
                Uint8List.sublistView(value.encryption),
              ),
              'signing': base64Encode(Uint8List.sublistView(value.signing)),
            },
        },
      };
    case RegisterOperation.profileByHandle:
      final profile = await register.profileByHandle(
        session,
        arguments.string('handle'),
      );
      return {'profile': profile?.toJson()};
    case RegisterOperation.personWithHandle:
      final person = await register.personWithHandle(
        session,
        arguments.string('handle'),
      );
      return {'person': person?.uuid};
    case RegisterOperation.saveProfile:
      final profile = await register.saveProfile(
        session,
        arguments.id('person'),
        handle: arguments.string('handle'),
        displayName: arguments.string('displayName'),
        bio: arguments.string('bio'),
        links: arguments.strings('links'),
        network: arguments.optionalString('network'),
      );
      return {'profile': profile.toJson()};
    case RegisterOperation.checkHandle:
      final refusal = await register.checkHandle(
        session,
        arguments.id('person'),
        arguments.string('handle'),
        network: arguments.string('network'),
      );
      return {'refusal': refusal?.name};
    case RegisterOperation.checkLinks:
      final profile = await register.checkLinks(
        session,
        arguments.id('person'),
      );
      return {'profile': profile.toJson()};
    case RegisterOperation.setAvatar:
      final Uint8List png;
      try {
        png = base64Decode(arguments.string('png'));
      } on FormatException {
        throw ProfileRefusedException(reason: ProfileRefusal.avatarInvalid);
      }
      final profile = await register.setAvatar(
        session,
        arguments.id('person'),
        ByteData.sublistView(png),
      );
      return {'profile': profile.toJson()};
    case RegisterOperation.removeAvatar:
      final profile = await register.removeAvatar(
        session,
        arguments.id('person'),
      );
      return {'profile': profile.toJson()};
    case RegisterOperation.removeProfile:
      final profile = await register.removeProfile(
        session,
        arguments.id('person'),
      );
      return {'profile': profile?.toJson()};
    case RegisterOperation.fixHandle:
      await register.fixHandle(session, arguments.id('person'));
      return const {};
    case RegisterOperation.emailSignInOffered:
      return {'offered': await register.emailSignInOffered(session)};
    case RegisterOperation.sendSignInCode:
      final request = await register.sendSignInCode(
        session,
        address: arguments.string('address'),
        language: arguments.string('language'),
        purpose: EmailCodePurpose.fromJson(arguments.string('purpose')),
        network: arguments.string('network'),
      );
      return {'request': request.uuid};
    case RegisterOperation.sendSpaceInvitation:
      return {
        'addressHash': await register.sendSpaceInvitation(
          session,
          address: arguments.string('address'),
          language: arguments.string('language'),
          inviter: arguments.string('inviter'),
          app: arguments.string('app'),
          link: Uri.parse(arguments.string('link')),
          lapsesAt: DateTime.parse(arguments.string('lapsesAt')),
          network: arguments.string('network'),
        ),
      };
    case RegisterOperation.proveAddressCode:
      return {
        'addressHash': await register.proveAddressCode(
          session,
          request: arguments.id('request'),
          code: arguments.string('code'),
          purpose: EmailCodePurpose.fromJson(arguments.string('purpose')),
        ),
      };
    case RegisterOperation.signInWaysOf:
      final ways = await register.signInWaysOf(
        session,
        arguments.id('person'),
      );
      return {'ways': ways.toJson()};
    case RegisterOperation.noteSessionEndedForProofs:
      await register.noteSessionEndedForProofs(session, arguments.id('person'));
      return const {};
    case RegisterOperation.dismissSessionEndedWarning:
      await register.dismissSessionEndedWarning(
        session,
        arguments.id('person'),
        // When the member's session asking was made (the full reading's L1).
        sessionMadeAt: arguments.optionalTime('sessionMadeAt'),
      );
      return const {};
    case RegisterOperation.deleteAccount:
      await register.deleteAccount(
        session,
        arguments.id('person'),
        proof: arguments.has('proof')
            ? arguments.model('proof', DeletionProof.fromJson)
            : null,
      );
      return const {};
    case RegisterOperation.knownAccounts:
      final known = await register.knownAccounts(
        session,
        arguments.ids('people'),
      );
      return {
        'known': [for (final person in known) person.uuid],
      };
    case RegisterOperation.passwordSignInOffered:
      return {'offered': await register.passwordSignInOffered(session)};
    case RegisterOperation.setPassword:
      await register.setPassword(
        session,
        person: arguments.id('person'),
        setup: arguments.model('setup', PasswordSetup.fromJson),
        request: arguments.optionalId('request'),
        code: arguments.optionalString('code'),
        handle: arguments.optionalString('handle'),
        network: arguments.string('network'),
        keepSession: arguments.optionalId('keepSession'),
      );
      return const {};
    case RegisterOperation.beginPasswordSignIn:
      final challenge = await register.beginPasswordSignIn(
        session,
        address: arguments.string('address'),
        network: arguments.string('network'),
      );
      return {'challenge': challenge.toJson()};
    case RegisterOperation.completePasswordSignIn:
      final proof = await register.completePasswordSignIn(
        session,
        challenge: arguments.id('challenge'),
        clientValue: arguments.bytes('clientValue'),
        clientProof: arguments.bytes('clientProof'),
        totpCode: arguments.optionalString('totpCode'),
        recoveryCode: arguments.optionalString('recoveryCode'),
        request: arguments.optionalId('request'),
        code: arguments.optionalString('code'),
        instanceUrl: arguments.string('instanceUrl'),
        address: arguments.string('address'),
        language: arguments.string('language'),
      );
      return {'proof': proof.toJson()};
    case RegisterOperation.checkSignUpHandle:
      final refusal = await register.checkSignUpHandle(
        session,
        request: arguments.id('request'),
        handle: arguments.string('handle'),
        network: arguments.string('network'),
      );
      return {'refusal': refusal?.name};
    case RegisterOperation.signUpWithCode:
      final account = await register.signUpWithCode(
        session,
        request: arguments.id('request'),
        code: arguments.string('code'),
        setup: arguments.model('setup', PasswordSetup.fromJson),
        handle: arguments.string('handle'),
        network: arguments.string('network'),
      );
      return {'account': account.uuid};
    case RegisterOperation.enrolAuthenticator:
      final enrolment = await register.enrolAuthenticator(
        session,
        person: arguments.id('person'),
        name: arguments.string('name'),
        label: arguments.string('label'),
      );
      return {'enrolment': enrolment.toJson()};
    case RegisterOperation.confirmAuthenticator:
      final codes = await register.confirmAuthenticator(
        session,
        person: arguments.id('person'),
        authenticator: arguments.id('authenticator'),
        code: arguments.string('code'),
        proof: arguments.has('proof')
            ? arguments.model('proof', OwnerProof.fromJson)
            : null,
      );
      return {'recoveryCodes': codes};
    case RegisterOperation.authenticatorsOf:
      final authenticators = await register.authenticatorsOf(
        session,
        arguments.id('person'),
      );
      return {
        'authenticators': [
          for (final authenticator in authenticators) authenticator.toJson(),
        ],
      };
    case RegisterOperation.removeAuthenticator:
      await register.removeAuthenticator(
        session,
        person: arguments.id('person'),
        authenticator: arguments.id('authenticator'),
        proof: arguments.has('proof')
            ? arguments.model('proof', OwnerProof.fromJson)
            : null,
      );
      return const {};
    case RegisterOperation.newRecoveryCodes:
      final codes = await register.newRecoveryCodes(
        session,
        person: arguments.id('person'),
        proof: arguments.model('proof', OwnerProof.fromJson),
      );
      return {'recoveryCodes': codes};
    case RegisterOperation.beginPasskeySignIn:
      final options = await register.beginPasskeySignIn(
        session,
        party: arguments.model('party', PasskeyRelyingParty.fromJson),
        network: arguments.string('network'),
      );
      return {'options': options.toJson()};
    case RegisterOperation.completePasskeySignIn:
      final proof = await register.completePasskeySignIn(
        session,
        party: arguments.model('party', PasskeyRelyingParty.fromJson),
        ceremony: arguments.id('ceremony'),
        response: arguments.string('response'),
      );
      return {'proof': proof.toJson()};
    case RegisterOperation.beginPasskey:
      final options = await register.beginPasskey(
        session,
        person: arguments.id('person'),
        party: arguments.model('party', PasskeyRelyingParty.fromJson),
      );
      return {'options': options.toJson()};
    case RegisterOperation.addPasskey:
      final passkey = await register.addPasskey(
        session,
        person: arguments.id('person'),
        party: arguments.model('party', PasskeyRelyingParty.fromJson),
        ceremony: arguments.id('ceremony'),
        response: arguments.string('response'),
        keys: arguments.model('keys', WrappedKeys.fromJson),
        proof: arguments.model('proof', OwnerProof.fromJson),
      );
      return {'passkey': passkey.toJson()};
    case RegisterOperation.passkeysOf:
      final passkeys = await register.passkeysOf(
        session,
        arguments.id('person'),
      );
      return {
        'passkeys': [for (final passkey in passkeys) passkey.toJson()],
      };
    case RegisterOperation.removePasskey:
      await register.removePasskey(
        session,
        person: arguments.id('person'),
        passkey: arguments.id('passkey'),
        proof: arguments.model('proof', OwnerProof.fromJson),
      );
      return const {};
    case RegisterOperation.resetAuthenticator:
      final pending = await register.resetAuthenticator(
        session,
        challenge: arguments.id('challenge'),
        clientValue: arguments.bytes('clientValue'),
        clientProof: arguments.bytes('clientProof'),
        address: arguments.string('address'),
        language: arguments.string('language'),
        request: arguments.optionalId('request'),
        code: arguments.optionalString('code'),
        keyChallenge: arguments.optionalId('keyChallenge'),
        signature: arguments.optionalBytes('signature'),
        instanceUrl: arguments.string('instanceUrl'),
      );
      return {'pending': pending.toJson()};
    case RegisterOperation.beginKeyProof:
      final challenge = await register.beginKeyProof(
        session,
        address: arguments.string('address'),
        network: arguments.string('network'),
      );
      return {'challenge': challenge.toJson()};
    case RegisterOperation.resetPasswordWithPhrase:
      final ended = await register.resetPasswordWithPhrase(
        session,
        challenge: arguments.id('challenge'),
        signature: arguments.bytes('signature'),
        password: arguments.model('password', NewPassword.fromJson),
        totpCode: arguments.optionalString('totpCode'),
        recoveryCode: arguments.optionalString('recoveryCode'),
        instanceUrl: arguments.string('instanceUrl'),
        address: arguments.string('address'),
        language: arguments.string('language'),
      );
      return _sessionsEnded(ended);
    case RegisterOperation.startAccountReset:
      final pending = await register.startAccountReset(
        session,
        address: arguments.string('address'),
        language: arguments.string('language'),
        request: arguments.id('request'),
        code: arguments.string('code'),
      );
      return {'pending': pending.toJson()};
    case RegisterOperation.completeAccountReset:
      final ended = await register.completeAccountReset(
        session,
        address: arguments.string('address'),
        request: arguments.id('request'),
        code: arguments.string('code'),
        setup: arguments.model('setup', PasswordSetup.fromJson),
      );
      return _sessionsEnded(ended);
    case RegisterOperation.beginPasswordChange:
      final challenge = await register.beginPasswordChange(
        session,
        person: arguments.id('person'),
      );
      return {'challenge': challenge.toJson()};
    case RegisterOperation.changePassword:
      await register.changePassword(
        session,
        person: arguments.id('person'),
        proof: arguments.model('proof', OwnerProof.fromJson),
        password: arguments.model('password', NewPassword.fromJson),
        keepSession: arguments.optionalId('keepSession'),
      );
      return const {};
    case RegisterOperation.callOffResets:
      await register.callOffResets(
        session,
        person: arguments.id('person'),
        proof: arguments.model('proof', OwnerProof.fromJson),
      );
      return const {};
    case RegisterOperation.signUpMode:
      return {'mode': (await register.signUpMode(session)).name};
    case RegisterOperation.waitOf:
      final waiting = await register.waitOf(session, arguments.id('account'));
      return {'waiting': waiting?.toJson()};
    case RegisterOperation.lookWhileWaiting:
      final state = await register.lookWhileWaiting(
        session,
        arguments.string('pass'),
      );
      return {'state': state.name};
    case RegisterOperation.deleteWaitingAccount:
      return {
        'deleted': await register.deleteWaitingAccount(
          session,
          arguments.string('pass'),
        ),
      };
    case RegisterOperation.forgetWaitingPass:
      await register.forgetWaitingPass(session, arguments.string('pass'));
      return const {};
    case RegisterOperation.accountWaitingFirstAuthenticator:
      final account = await register.accountWaitingFirstAuthenticator(
        session,
        arguments.string('pass'),
      );
      return {'account': account.uuid};
    case RegisterOperation.agentsOffered:
      return {'offered': await register.agentsOffered(session)};
    case RegisterOperation.createAgent:
      return {
        'made': (await register.createAgent(
          session,
          owner: arguments.id('owner'),
          name: arguments.string('name'),
          handle: arguments.string('handle'),
          network: arguments.string('network'),
        )).toJson(),
      };
    case RegisterOperation.agentsOf:
      return {
        'agents': [
          for (final agent in await register.agentsOf(
            session,
            arguments.id('owner'),
          ))
            agent.toJson(),
        ],
      };
    case RegisterOperation.newAgentToken:
      return {
        'made': (await register.newAgentToken(
          session,
          owner: arguments.id('owner'),
          agent: arguments.id('agent'),
        )).toJson(),
      };
    case RegisterOperation.revokeAgentToken:
      await register.revokeAgentToken(
        session,
        owner: arguments.id('owner'),
        agent: arguments.id('agent'),
      );
      return const {};
    case RegisterOperation.deleteAgent:
      await register.deleteAgent(
        session,
        owner: arguments.id('owner'),
        agent: arguments.id('agent'),
      );
      return const {};
    case RegisterOperation.agentWithToken:
      final agent = await register.agentWithToken(
        session,
        token: arguments.string('token'),
        network: arguments.string('network'),
      );
      return {'agent': agent.uuid};
    case RegisterOperation.setAgentKeys:
      await register.setAgentKeys(
        session,
        agent: arguments.id('agent'),
        encryption: arguments.bytes('encryption'),
        signing: arguments.bytes('signing'),
      );
      return const {};
    case RegisterOperation.agentOwners:
      final owners = await register.agentOwners(
        session,
        arguments.ids('people'),
      );
      return {
        'owners': {
          for (final MapEntry(:key, :value) in owners.entries)
            key.uuid: value.uuid,
        },
      };
    case RegisterOperation.setRecoveryKeys:
      await register.setRecoveryKeys(
        session,
        person: arguments.id('person'),
        proof: arguments.model('proof', OwnerProof.fromJson),
        recoveryKeys: arguments.model('recoveryKeys', WrappedKeys.fromJson),
        recoveryProofKey: arguments.bytes('recoveryProofKey'),
      );
      return const {};
  }
  return null;
}

/// [ended] as the register answers it.
Map<String, Object?> _sessionsEnded(AccountSessionsEnded ended) => {
  'account': ended.account.uuid,
  'endedBefore': ended.endedBefore.toUtc().toIso8601String(),
};

/// A member answering the register that [body]'s account is gone
/// ([accountGonePath]): that person's data here is deleted, here alone (the
/// register deleted the account), and the register told so. On the register
/// itself, nothing is answered.
Future<InstanceAnswer> answerRegister(
  Session session,
  String body, {
  required String? authorization,
}) async {
  final pod = session.serverpod;
  if (!_carriesSecret(pod, authorization)) {
    return _unauthorized;
  }
  if (HalkyonBase.maybeOf(pod)?.accounts is! MemberOfRegister) {
    return _notHere;
  }
  final arguments = _arguments(body);
  if (arguments == null) {
    return _unreadable;
  }
  final UuidValue account;
  try {
    account = _Arguments(arguments).id('account');
  } on FormatException {
    return _unreadable;
  }
  // SELECT … FROM "serverpod_auth_core_user" WHERE "id" = $1
  if (await AuthUser.db.findById(session, account) != null) {
    await deletePerson(session, account);
    await session.messages.authenticationRevoked(
      account.uuid,
      RevokedAuthenticationUser(),
    );
  }
  return (status: 200, body: const <String, Object?>{});
}

/// A member answering the register that [body]'s account's sessions ended
/// ([sessionsEndedPath], ADR 0017): those here created before the moment it
/// names end, but the one it keeps and the one made here for that moment
/// (`sessionMadeAfter`), and the register is told so. On the register
/// itself, nothing is answered.
Future<InstanceAnswer> answerSessionsEnded(
  Session session,
  String body, {
  required String? authorization,
}) async {
  final pod = session.serverpod;
  if (!_carriesSecret(pod, authorization)) {
    return _unauthorized;
  }
  if (HalkyonBase.maybeOf(pod)?.accounts is! MemberOfRegister) {
    return _notHere;
  }
  final arguments = _arguments(body);
  if (arguments == null) {
    return _unreadable;
  }
  final UuidValue account;
  final DateTime endedBefore;
  final DateTime? sentAt;
  final UuidValue? keepSession;
  try {
    final read = _Arguments(arguments);
    account = read.id('account');
    endedBefore = DateTime.parse(read.string('endedBefore')).toUtc();
    sentAt = read.optionalTime('sentAt');
    keepSession = read.optionalId('keepSession');
  } on FormatException {
    return _unreadable;
  }
  await endSessionsHere(
    session,
    account,
    endedBefore: _byThisClock(endedBefore, sentAt: sentAt),
    keepSessions: {
      ?keepSession,
      ?sessionMadeAfter(account, endedBefore),
    },
  );
  return (status: 200, body: const <String, Object?>{});
}

/// The register's moment [endedBefore] by this server's clock: as long
/// before now as it was before the register sent it ([sentAt], by the
/// register's clock), so the clocks' offset drops out (the reading of the
/// fixes' C1; one way's travel makes it a moment later, ending a session
/// made in that instant too). A moment sent before it was taken (a clock set
/// back) is taken as now; without [sentAt] (an older register), as sent.
DateTime _byThisClock(DateTime endedBefore, {required DateTime? sentAt}) {
  if (sentAt == null) {
    return endedBefore;
  }
  final age = sentAt.difference(endedBefore);
  return clock.now().toUtc().subtract(age.isNegative ? Duration.zero : age);
}

/// A request's arguments, each read as what it must be; a [FormatException]
/// for anything else.
extension type const _Arguments(Map<String, Object?> _map) {
  String string(String name) => switch (_map[name]) {
    final String value => value,
    _ => throw FormatException('$name is no string'),
  };

  List<String> strings(String name) => switch (_map[name]) {
    final List<Object?> values when values.every((value) => value is String) =>
      values.cast<String>(),
    _ => throw FormatException('$name is no list of strings'),
  };

  String? optionalString(String name) => switch (_map[name]) {
    null => null,
    final String value => value,
    _ => throw FormatException('$name is no string'),
  };

  UuidValue id(String name) => UuidValue.withValidation(string(name));

  UuidValue? optionalId(String name) => switch (optionalString(name)) {
    final value? => UuidValue.withValidation(value),
    null => null,
  };

  ByteData bytes(String name) => ByteData.sublistView(
    base64Decode(string(name)),
  );

  ByteData? optionalBytes(String name) =>
      optionalString(name) == null ? null : bytes(name);

  /// The moment [name] (ISO 8601) in UTC; null where it is missing.
  DateTime? optionalTime(String name) => switch (optionalString(name)) {
    final value? => DateTime.parse(value).toUtc(),
    null => null,
  };

  /// Whether the argument [name] holds anything (not null).
  bool has(String name) => _map[name] != null;

  /// The model [read] makes of the object [name]; a [FormatException] for
  /// what isn't one.
  T model<T>(String name, T Function(Map<String, dynamic> json) read) {
    final json = _map[name];
    if (json is! Map<String, Object?>) {
      throw FormatException('$name is no object');
    }
    try {
      return read(json);
    } on FormatException {
      rethrow;
    } on Object catch (error) {
      // A field missing or of another type throws a TypeError: the request
      // is unreadable all the same.
      throw FormatException('$name: ${error.runtimeType}');
    }
  }

  Set<UuidValue> ids(String name) => {
    for (final value in strings(name)) UuidValue.withValidation(value),
  };
}
