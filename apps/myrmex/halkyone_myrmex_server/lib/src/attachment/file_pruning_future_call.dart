import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';

/// Deletes the stored files nobody can reach any more (Halkyon's ADR 0043):
/// those no live attachment names, a week after they were last claimed; the
/// server schedules it daily when it starts (`schedulePruning`).
class FilePruningFutureCall extends FutureCall {
  /// Prunes one batch and logs how many files went.
  Future<void> pruneFiles(Session session) async {
    final pruned = await pruneUnreferencedFiles(session, now: clock.now());
    session.log('Pruned $pruned unreferenced files.');
  }
}
