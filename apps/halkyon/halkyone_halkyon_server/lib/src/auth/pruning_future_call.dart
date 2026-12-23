import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';

/// Deletes the anonymous accounts left from before (ADR 0020, D25), daily,
/// the IP addresses of attempts the rate limits are done with and the email
/// sign-in codes past their time, hourly, and the deletions the instance's
/// members haven't confirmed, hourly; the server schedules them when it
/// starts (`server.dart`). They are halkyone_base's (ADR 0014, ADR 0016),
/// and people go through its `deletePerson`, so Learn's own data of theirs
/// goes too.
class PruningFutureCall extends FutureCall {
  /// Prunes one batch of anonymous accounts and logs how many people went,
  /// forgets the resets that lapsed (ADR 0017) and the assistants' figures
  /// past their 3 months (ADR 0021, D41), and deletes the new accounts left
  /// unapproved for 14 days, with the waiting passes past their time
  /// (ADR 0021, D25).
  Future<void> pruneAccounts(Session session) async {
    final now = clock.now();
    final pruned = await pruneAnonymousPeople(session);
    final resets = await forgetLapsedResets(session, now: now);
    final unapproved = await forgetUnapprovedSignUps(session, now: now);
    final figures = await forgetOldAssistantFigures(session, now: now);
    session.log(
      'Pruned $pruned anonymous people, $resets lapsed resets, '
      '$unapproved accounts never approved and $figures days of assistant '
      'figures.',
    );
  }

  /// Forgets the sign-up attempts the rate limit is done with, with their IP
  /// addresses, the email sign-in codes past their time, the password
  /// sign-ins never finished and authenticators never confirmed (ADR 0017),
  /// and the invitations to shared spaces mailed that lapsed (Halkyon's ADR
  /// 0044, D37) with the agents' tokens unused for 90 days (D12), and logs
  /// how many.
  Future<void> forgetSignUpAttempts(Session session) async {
    final now = clock.now();
    final forgotten = await forgetOldSignUpAttempts(session, now: now);
    final codes = await forgetExpiredEmailCodes(session, now: now);
    final unfinished = await forgetUnconfirmedAuthenticators(
      session,
      now: now,
    );
    final invitations = await forgetLapsedSpaceInvitations(session, now: now);
    final agentTokens = await forgetLapsedAgentTokens(session);
    session.log(
      'Forgot $forgotten sign-up attempts, $codes email codes, '
      '$unfinished unfinished sign-ins and authenticators, $invitations '
      'lapsed invitations by mail and $agentTokens lapsed agent tokens.',
    );
  }

  /// Tells the instance's members again of the accounts gone (ADR 0016) and
  /// of the accounts whose sessions ended (ADR 0017: a password changed or
  /// reset) that they haven't confirmed yet, and logs how many confirmed.
  Future<void> tellMembersOfDeletions(Session session) async {
    final confirmed = await deliverDeletionNotices(session);
    final ended = await deliverSessionNotices(session);
    session.log(
      'Members confirmed $confirmed deleted accounts and $ended accounts '
      'whose sessions ended.',
    );
  }
}
