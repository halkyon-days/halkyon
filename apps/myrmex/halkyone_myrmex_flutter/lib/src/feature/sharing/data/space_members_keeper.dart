import 'dart:async';
import 'dart:developer';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart' show CoalescingRunner;

/// Keeps each shared space's members on the device (ADR 0052, D7): read
/// from the instance after every sync, so that an assignee shows by their
/// face and the person's own membership, which they complete and assign
/// tasks by, is known offline too; with each one's account, read from
/// the members' keys, which names a comment's writer (D8). A space out of
/// reach keeps what it had.
class SpaceMembersKeeper(
  /// Reads a space's members and keeps them.
  final Future<void> Function(String space) _read,
  final SpaceFaces _faces,

  /// The spaces whose members are kept.
  final Future<Set<String>> Function() _spaces,
) {
  /// The members of the shared spaces the person is a member of, by the
  /// sync engine's grants ([spaces]), from the module, with each one's
  /// account read from the members' [keys] where given.
  factory onModule(
    SharedSpaceGateway gateway,
    SpaceFaces faces,
    Future<Set<String>> Function() spaces, {
    SharedKeysGateway? keys,
  }) => SpaceMembersKeeper(
    (space) async {
      final (members, withKeys) = await (
        gateway.members(space),
        keys?.memberKeys(space) ?? Future.value(const <MemberKeys>[]),
      ).wait;
      await faces.keep(
        space,
        members,
        accounts: {
          for (final member in withKeys) ?member.member: member.person,
        },
      );
    },
    faces,
    spaces,
  );

  late final _runner = CoalescingRunner(
    _keep,
    onError: (error, stackTrace) => log(
      "The spaces' members not read",
      name: 'Sharing',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  StreamSubscription<void>? _syncs;

  /// The last reading asked for, done or not.
  Future<void>? _last;

  /// What runs after each reading, on the members as read.
  Future<void> Function()? _then;

  /// The person's membership in [space], as last read; none where it
  /// wasn't yet.
  String? meIn(String space) =>
      _faces.of(space).where((face) => face.you).firstOrNull?.member;

  /// Reads the members now, and again after each of [syncs], running
  /// [then] after each reading: what needs the person's membership, as the
  /// reminders an assignee is given (ADR 0052, D10).
  void keepUpOn(Stream<void> syncs, {Future<void> Function()? then}) {
    _then = then;
    unawaited(refresh());
    _syncs = syncs.listen((_) => unawaited(refresh()));
  }

  /// Reads every shared space's members, once more after a reading under
  /// way.
  Future<void> refresh() => _last = _runner.run();

  /// Completes once the last reading asked for is done.
  Future<void> get idle async => await _last;

  Future<void> _keep() async {
    for (final space in await _spaces()) {
      try {
        await _read(space);
      } on Object catch (error) {
        log(
          "A space's members not read: ${error.runtimeType}",
          name: 'Sharing',
        );
      }
    }
    await _then?.call();
  }

  Future<void> dispose() async {
    await _syncs?.cancel();
  }
}
