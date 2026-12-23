import 'package:halkyone_base_server/src/auth/account.dart';
import 'package:halkyone_base_server/src/auth/scopes.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:halkyone_base_server/src/register/accounts_mode.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// On a member of the instance (ADR 0016): deletes the people here whose
/// account the register no longer knows, as its pruning does daily, and
/// returns how many. The register tells its members when an account goes;
/// this catches what it couldn't tell. Only identified people are asked
/// about, [batch] at a time: anonymous ones are this service's alone.
///
/// Everyone is asked about before anyone is deleted, and nobody is while the
/// register knows none of them: a register misnamed (`ACCOUNT_REGISTER_URL`)
/// or emptied would otherwise take everyone's data here. A register out of
/// reach fails the call, deleting nobody. Nothing happens on the register
/// itself.
Future<int> forgetPeopleTheRegisterForgot(
  Session session, {
  int batch = 500,
}) async {
  final pod = session.serverpod;
  if (HalkyonBase.maybeOf(pod)?.accounts is! MemberOfRegister) {
    return 0;
  }
  final register = AccountRegister.of(pod);
  final forgotten = <UuidValue>{};
  var known = 0;
  UuidValue? after;
  while (true) {
    // SELECT … FROM "serverpod_auth_core_user" WHERE "id" > $1
    //   ORDER BY "id" LIMIT $2
    final people = await AuthUser.db.find(
      session,
      where: after == null ? null : (t) => t.id > after,
      orderBy: (t) => t.id,
      limit: batch,
    );
    if (people.isEmpty) {
      break;
    }
    after = people.last.id;
    final identifiedHere = {
      for (final person in people)
        if (person.scopeNames.contains(identified.name)) person.id!,
    };
    if (identifiedHere.isEmpty) {
      continue;
    }
    final knownHere = await register.knownAccounts(session, identifiedHere);
    known += knownHere.length;
    forgotten.addAll(identifiedHere.difference(knownHere));
  }
  if (forgotten.isEmpty) {
    return 0;
  }
  if (known == 0) {
    session.log(
      'The register knows none of the ${forgotten.length} accounts asked '
      'about: nobody deleted (is ACCOUNT_REGISTER_URL right?).',
      level: LogLevel.warning,
    );
    return 0;
  }
  for (final person in forgotten) {
    await deletePerson(session, person);
    await session.messages.authenticationRevoked(
      person.uuid,
      RevokedAuthenticationUser(),
    );
  }
  return forgotten.length;
}
