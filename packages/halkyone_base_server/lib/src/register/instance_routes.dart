import 'dart:async';
import 'dart:convert';

import 'package:halkyone_base_server/src/admission/sign_up_config.dart';
import 'package:halkyone_base_server/src/common/network.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/password/password_config.dart';
import 'package:halkyone_base_server/src/register/accounts_mode.dart';
import 'package:halkyone_base_server/src/register/deletion_notices.dart';
import 'package:halkyone_base_server/src/register/instance_api.dart';
import 'package:halkyone_base_server/src/register/register_protocol.dart';
import 'package:serverpod/serverpod.dart';

/// Serves the calls between the instance's services (ADR 0016) on [pod]'s
/// web server, where it has one: the register's answers to its members
/// (`/halkyon-base/register/<operation>`) and a member's to the register
/// ([accountGonePath], [sessionsEndedPath]); each answers only in its mode, and only with the
/// instance's secret. Caddy never forwards them: the services reach each
/// other on the instance's own network. Throws as [checkInstanceSecret],
/// [checkPasswordKeys], [signUpModeOf] and [trustedProxies] do, so a server
/// set up so stops as it starts. Nothing reads `SIGN_IN_WAYS` or a
/// SimpleLogin setting any more (ADR 0055, D6), so an operator's old
/// `.env` naming them stops no server.
void addInstanceRoutes(Serverpod pod) {
  checkInstanceSecret(pod);
  // Here too, as every host calls this as it starts: a key for password
  // sign-in set but too short stops the server rather than serving with it
  // (ADR 0017).
  checkPasswordKeys(pod);
  // So too who may sign up, as the module doesn't know it (SIGN_UP,
  // Halkyon's ADR 0021).
  signUpModeOf(pod);
  // And proxies that are no addresses: counted by the proxy's address, every
  // visitor would share each per-network limit.
  trustedProxies();
  if (pod.config.webServer == null) {
    return;
  }
  pod.webServer
    ..addRoute(
      _InstanceRoute(
        (session, request, body) => answerMember(
          session,
          request.url.pathSegments.last,
          body,
          authorization: request.headers['authorization']?.join(', '),
        ),
      ),
      '$registerPath/*',
    )
    ..addRoute(
      _InstanceRoute(
        (session, request, body) => answerRegister(
          session,
          body,
          authorization: request.headers['authorization']?.join(', '),
        ),
      ),
      accountGonePath,
    )
    ..addRoute(
      _InstanceRoute(
        (session, request, body) => answerSessionsEnded(
          session,
          body,
          authorization: request.headers['authorization']?.join(', '),
        ),
      ),
      sessionsEndedPath,
    );
}

/// The fewest characters the instance's shared secret has: it sets
/// passwords and deletes accounts for anyone, as the password keys
/// (`passwordKeyMinLength`) protect what they protect.
const instanceSecretMinLength = 32;

/// Throws a [StateError] where [pod] would call the instance's other
/// services without the shared secret (`instanceSecret`): a member asks its
/// register everything, and a register with members tells them when an
/// account goes; and for a secret shorter than [instanceSecretMinLength].
void checkInstanceSecret(Serverpod pod) {
  final secret = instanceSecretOf(pod);
  if (secret != null) {
    if (secret.length < instanceSecretMinLength) {
      throw StateError(
        'INSTANCE_SECRET (instanceSecret in the passwords) is shorter than '
        '$instanceSecretMinLength characters: it lets a service act for any '
        'account of the instance. Generate one: openssl rand -hex 32',
      );
    }
    return;
  }
  switch (HalkyonBase.maybeOf(pod)?.accounts) {
    case MemberOfRegister():
      throw StateError(
        'A member of an instance (ACCOUNT_REGISTER_URL) needs its shared '
        'secret: set INSTANCE_SECRET (instanceSecret in the passwords).',
      );
    case HoldsRegister(:final members) when members.isNotEmpty:
      throw StateError(
        "A register with members (INSTANCE_MEMBERS) needs the instance's "
        'shared secret: set INSTANCE_SECRET (instanceSecret in the '
        'passwords).',
      );
    case HoldsRegister() || null:
      return;
  }
}

/// A Relic route around a handler of calls between services: the body read
/// (at most [_maxBody] bytes: an avatar is the largest), the answer written
/// back as JSON.
class _InstanceRoute(
  final FutureOr<InstanceAnswer> Function(
    Session session,
    Request request,
    String body,
  )
  _handle,
) extends Route {
  this : super(methods: {Method.post});

  static const _maxBody = 2 * 1024 * 1024;

  @override
  Future<Result> handleCall(Session session, Request request) async {
    String body;
    try {
      body = await request.readAsString(maxLength: _maxBody);
    } on Object {
      return Response(413);
    }
    final answer = await _handle(session, request, body);
    return Response(
      answer.status,
      body: Body.fromString(
        jsonEncode(answer.body),
        mimeType: MimeType.json,
      ),
    );
  }
}
