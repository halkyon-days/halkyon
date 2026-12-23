import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_content/halkyone_content.dart';

/// The invitations by @handle waiting for the person or their agents to
/// join or decline (Halkyon's ADR 0049): the Inbox lists them and the
/// Profile tab's badge counts them. Read as the person's data opens and
/// after every sync that went through, as an invitation brings no rows to
/// merge; an instance out of reach keeps what was read last.
class InvitationsCubit(
  final SharedSpaceGateway _spaces,

  /// Every sync that went through, after which they are read again.
  final Stream<void> _synced,
) extends Cubit<List<SpaceInvitation>> {
  this : super(const []) {
    _subscription = _synced.listen((_) => unawaited(refresh()));
  }

  late final StreamSubscription<void> _subscription;

  /// Reads the invitations again.
  Future<void> refresh() async {
    try {
      final invitations = await _spaces.invitations();
      if (!isClosed) {
        emit(invitations);
      }
    } on Object {
      // Out of reach: what was read last stays.
    }
  }

  /// Joins the space [invitation] invites to; whether it went.
  Future<bool> join(String invitation) => _answer(invitation, _spaces.join);

  /// Declines [invitation]; whether it went.
  Future<bool> decline(String invitation) =>
      _answer(invitation, _spaces.decline);

  Future<bool> _answer(
    String invitation,
    Future<void> Function(String invitation) answer,
  ) async {
    try {
      await answer(invitation);
    } on SpaceRefused catch (refused) {
      // Taken back meanwhile: it goes all the same.
      if (refused.reason != SpaceRefusal.notFound) {
        return false;
      }
    } on Object {
      return false;
    }
    if (!isClosed) {
      emit([
        for (final waiting in state)
          if (waiting.id != invitation) waiting,
      ]);
    }
    return true;
  }

  @override
  Future<void> close() async {
    // Unawaited: a cancel future may never complete under a test's fake
    // clock (AGENTS.md, Testing).
    unawaited(_subscription.cancel());
    await super.close();
  }
}
