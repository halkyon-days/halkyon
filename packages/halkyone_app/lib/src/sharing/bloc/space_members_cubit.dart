import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_content/halkyone_content.dart';

/// What happened to something asked of a shared space: done, refused for a
/// reason, or failed otherwise (no connection).
sealed class const SpaceAction();

/// Done.
final class const SpaceActionDone() extends SpaceAction;

/// Refused by the instance for [reason]; nothing changed.
final class const SpaceActionRefused(final SpaceRefusal reason)
    extends SpaceAction;

/// Failed otherwise: no connection, most likely.
final class const SpaceActionFailed() extends SpaceAction;

/// A shared space's members as its Share sheet shows them (Halkyon's ADR
/// 0044, D29, D32): read from the instance, each with how this device sees
/// their keys, and what the person asks of them, the members read again
/// after each.
class SpaceMembersCubit(
  final SharedSpaceGateway _spaces,
  final SharedKeys _keys,

  /// The space.
  final String space, {

  /// What it holds, in the app's words, where the app has sentences for each
  /// (`Sharing.textsFor`).
  final String? kind,
}) extends Cubit<SpaceMembersState> {
  this : super(const SpaceMembersStateLoading());

  /// Reads the members and their keys.
  Future<void> load() async {
    try {
      final members = await _spaces.members(space);
      final trust = <String, MemberTrust>{};
      try {
        for (final member in await _keys.trustIn(space)) {
          if (member.handle case final handle?) {
            trust[handle.toLowerCase()] = member;
          }
        }
      } on Object {
        // Without the keys here (no password on this device), the members
        // show without codes.
      }
      String? link;
      if (members.any((m) => m.you && m.role == SpaceRole.owner)) {
        try {
          link = await _spaces.joinLink(space);
        } on Object {
          // The members show without the link, which the next reading
          // tries again.
        }
      }
      if (!isClosed) {
        emit(
          SpaceMembersStateReady(members: members, trust: trust, link: link),
        );
      }
    } on Object {
      if (!isClosed) {
        emit(const SpaceMembersStateFailed());
      }
    }
  }

  /// Invites the person with [handle] as [role].
  Future<SpaceAction> invite(String handle, SpaceRole role) =>
      _run(() => _spaces.invite(space, handle.trim(), role));

  /// Mails an invitation as [role] to [address], worded in [language]
  /// (Halkyon's ADR 0044, D37).
  Future<SpaceAction> inviteByEmail(
    String address,
    SpaceRole role,
    String language,
  ) => _run(
    () => _spaces.inviteByEmail(space, address.trim(), role, language),
  );

  /// Switches the space's link on, a new one, or off for good (D39).
  Future<SpaceAction> setJoinLink({required bool on}) =>
      _run(() => _spaces.setJoinLink(space, on: on));

  /// Gives [member] the role [role].
  Future<SpaceAction> setRole(SpaceMember member, SpaceRole role) =>
      _run(() => _spaces.setRole(space, member.id, role));

  /// Removes [member], or takes back their invitation.
  Future<SpaceAction> remove(SpaceMember member) =>
      _run(() => _spaces.remove(space, member.id));

  /// Makes [member] the Owner, the person an Editor.
  Future<SpaceAction> handOn(SpaceMember member) =>
      _run(() => _spaces.handOn(space, member.id));

  /// Leaves the space; its Owner names [nextOwner].
  Future<SpaceAction> leave({SpaceMember? nextOwner}) =>
      _run(() => _spaces.leave(space, nextOwner: nextOwner?.id), reload: false);

  /// Deletes the space with everything in it; its Owner's.
  Future<SpaceAction> delete() =>
      _run(() => _spaces.delete(space), reload: false);

  /// Marks [trust]'s keys compared, by their safety code.
  Future<void> markCompared(MemberTrust trust) async {
    await _keys.markCompared(trust.person);
    await load();
  }

  /// Trusts [trust]'s new keys, whose code the person compared.
  Future<void> trustNewKeys(MemberTrust trust) async {
    await _keys.trustNewKeys(trust.person, trust.keys);
    await load();
  }

  Future<SpaceAction> _run(
    Future<void> Function() call, {
    bool reload = true,
  }) async {
    final SpaceAction outcome;
    try {
      await call();
      outcome = const SpaceActionDone();
    } on SpaceRefused catch (refused) {
      return SpaceActionRefused(refused.reason);
    } on Object {
      return const SpaceActionFailed();
    }
    if (reload) {
      await load();
    }
    return outcome;
  }
}

/// Where a shared space's members are.
sealed class const SpaceMembersState() with Equatable {
  @override
  List<Object?> get props => [];
}

/// Being read.
final class const SpaceMembersStateLoading() extends SpaceMembersState;

/// Read: [members], the Owner first, and how this device sees the keys of
/// those with a handle, by their handle in lower case; for the Owner, the
/// space's [link] while someone may join by it.
final class const SpaceMembersStateReady({
  required final List<SpaceMember> members,
  required final Map<String, MemberTrust> trust,
  final String? link,
}) extends SpaceMembersState {
  /// The person's own role there.
  SpaceRole? get yourRole =>
      members.where((member) => member.you).firstOrNull?.role;

  /// How this device sees [member]'s keys; null for none known.
  MemberTrust? trustOf(SpaceMember member) =>
      member.handle == null ? null : trust[member.handle!.toLowerCase()];

  @override
  List<Object?> get props => [members, trust, link];
}

/// Not read: no connection, most likely.
final class const SpaceMembersStateFailed() extends SpaceMembersState;
