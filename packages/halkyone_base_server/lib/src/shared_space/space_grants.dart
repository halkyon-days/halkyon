import 'package:serverpod/serverpod.dart';

/// The host's sync engine, as the module's shared spaces keep it in step
/// (ADR 0044, D15): a host hands one over (`HalkyonBase.spaces`), made with
/// the engine's `OfflineSyncSpaces`, so the module itself knows no engine.
/// Every call runs inside the module's [Transaction], so the engine and the
/// module's tables change together or not at all.
abstract interface class SpaceGrants() {
  /// Creates a space with [owner] its only member, writing; returns its ID.
  Future<UuidValue> create(
    Session session, {
    required UuidValue owner,
    required Transaction transaction,
  });

  /// Makes [person] a member of [space], writing where [writes], else
  /// reading alone; changes their grant where they are one.
  Future<void> grant(
    Session session,
    UuidValue space,
    UuidValue person, {
    required bool writes,
    required Transaction transaction,
  });

  /// Ends [person]'s membership of [space]; nothing where they aren't one.
  Future<void> revoke(
    Session session,
    UuidValue space,
    UuidValue person, {
    required Transaction transaction,
  });

  /// Deletes [space] with everything in it.
  Future<void> delete(
    Session session,
    UuidValue space, {
    required Transaction transaction,
  });
}
