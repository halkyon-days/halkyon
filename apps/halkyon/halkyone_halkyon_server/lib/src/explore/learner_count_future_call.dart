import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_server/src/explore/learner_count.dart';
import 'package:serverpod/serverpod.dart';

/// Counts the people who learn each published studyset here
/// ([countLearnersOf]); the server schedules it daily when it starts
/// (`server.dart`).
class LearnerCountFutureCall extends FutureCall {
  /// Counts the learners of every published studyset.
  Future<void> countLearners(Session session) =>
      countLearnersOf(session, now: clock.now());
}
