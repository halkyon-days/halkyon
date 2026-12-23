import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/profile/handle_checks.dart';
import 'package:halkyone_base_server/src/profile/profile_rules.dart';
import 'package:serverpod/serverpod.dart';

// An account's first handle (ADR 0020, D5): every account has one, given as
// it is made (a password's sign-up) or, for one of before without, with its
// first password (D28).

/// Why [handle] can't be a new account's, nor the first of an account
/// without one, as saving a profile would refuse it; null where it can. A
/// handle at all is counted as an answer about it, for [asker] and from
/// [network] (`countHandleCheck`), apart from [transaction].
Future<ProfileRefusal?> refusalOfNewHandle(
  Session session,
  String handle, {
  required String asker,
  required String network,
  Transaction? transaction,
}) async {
  if (profileRefusal(handle: handle, displayName: '', bio: '', links: const [])
      case final reason?) {
    return reason;
  }
  await countHandleCheck(session, asker: asker, network: network);
  // SELECT count(*) FROM "public_profile" WHERE "handleKey" = $1
  final taken = await PublicProfile.db.count(
    session,
    where: (t) => t.handleKey.equals(handle.toLowerCase()),
    transaction: transaction,
  );
  return taken > 0 ? ProfileRefusal.handleTaken : null;
}

/// [person]'s first profile, with [handle] alone (checked before:
/// [refusalOfNewHandle]), made [now]: private until they go public.
Future<void> insertFirstProfile(
  Session session,
  UuidValue person,
  String handle, {
  required DateTime now,
  required Transaction transaction,
}) async {
  // INSERT INTO "public_profile" (…) VALUES (…)
  await PublicProfile.db.insertRow(
    session,
    PublicProfile(
      authUserId: person,
      handle: handle,
      handleKey: handle.toLowerCase(),
      displayName: '',
      bio: '',
      links: const [],
      verifiedLinks: const [],
      updatedAt: now,
    ),
    transaction: transaction,
  );
}

/// Whether [person] has a handle: a profile, private or public.
Future<bool> hasHandle(
  Session session,
  UuidValue person, {
  Transaction? transaction,
}) async =>
    // SELECT count(*) FROM "public_profile" WHERE "authUserId" = $1
    await PublicProfile.db.count(
      session,
      where: (t) => t.authUserId.equals(person),
      transaction: transaction,
    ) >
    0;
