import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/auth/halkyon_base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

import '../test_tools/serverpod_test_tools.dart';

/// Sets the server up as it runs (lib/server.dart): halkyone_base as Learn
/// configures it (ADR 0014), so deleting a person deletes Learn's data of
/// theirs too, and authentication. On the pod [sessionBuilder]'s sessions
/// run on, not on `Serverpod.instance`: that is the pod made last, and a test
/// file with several `withServerpod` groups has a pod each.
void useHalkyonBase(TestSessionBuilder sessionBuilder) {
  final pod = sessionBuilder.build().serverpod;
  HalkyonBase.configure(pod, halkyonBase());
  AuthServices.set(
    tokenManagerBuilders: tokenManagerBuilders,
  );
}

/// Signs [person] in on a new device and returns the new session's id.
Future<UuidValue> signInNewDevice(
  Session session,
  UuidValue person, {
  Set<Scope> scopes = const {},
}) async {
  Future<Set<UuidValue>> sessionIds() async => {
    for (final serverSideSession in await ServerSideSession.db.find(
      session,
      where: (t) => t.authUserId.equals(person),
    ))
      serverSideSession.id!,
  };

  final before = await sessionIds();
  await AuthServices.instance.tokenManager.createToken(
    session,
    authUserId: person,
    method: 'test',
    scopes: scopes,
  );
  return (await sessionIds()).difference(before).single;
}
