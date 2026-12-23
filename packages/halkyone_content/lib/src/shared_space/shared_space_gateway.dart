import 'package:halkyone_content/src/shared_space/space_member.dart';

/// What a link to join a shared space says before anyone joins (ADR 0044,
/// D39): what it holds and as whom, who invites, never its content's names.
final class const SpaceJoinPreview({
  /// What the space holds, in the app's words.
  required final String kind,

  /// The role joining gives.
  required final SpaceRole role,

  /// Whether it is an invitation mailed to an address, which joining
  /// proves with a mailed code (D37); else the space's own link.
  required final bool byEmail,

  /// The handle of who invites; null without a public profile.
  required final String? inviterHandle,

  /// Their display name; empty without one.
  required final String inviterName,

  /// When a mailed invitation lapses; null for a link.
  required final DateTime? lapsesAt,

  /// Whether the person is a member already.
  required final bool member,
});

/// An invitation by @handle waiting for the person, or for their agent, to
/// join or decline (ADR 0049, D1, D4). It names no studyset: before
/// joining they hold no key to read its title (D7).
final class const SpaceInvitation({
  /// What names it in [SharedSpaceGateway.join] and
  /// [SharedSpaceGateway.decline].
  required final String id,

  /// The space it invites to.
  required final String space,

  /// What the space holds, in the app's words.
  required final String kind,

  /// The role joining gives.
  required final SpaceRole role,

  /// The inviter's handle; null without a public profile.
  required final String? invitedBy,

  /// The inviter's display name; empty without one.
  required final String inviterName,
  required final DateTime invitedAt,

  /// The handle of the person's agent it invites; null where it invites
  /// the person.
  final String? agent,
});

/// Why a call about a shared space was refused; nothing changed.
enum SpaceRefusal() {
  /// The instance keeps no shared spaces for this app.
  unavailable,

  /// Only the Owner does that (or a member who may invite, inviting).
  notAllowed,

  /// No account has that handle.
  noSuchHandle,

  /// They are a member or invited already.
  alreadyMember,

  /// The Owner's role passes only by handing the space on.
  ownerRole,

  /// Not on oneself: the Owner hands on or leaves instead.
  self,

  /// The Owner leaves only naming who takes the space on.
  nextOwnerNeeded,

  /// The only member doesn't leave: they delete the space.
  lastMember,

  /// Inviting by mail names who invites by their handle: the person has
  /// none (ADR 0044, D37).
  handleNeeded,

  /// The code proved another address than the one invited (D37).
  otherAddress,

  /// What was typed is no email address.
  notAnAddress,

  /// Too many mails for that address, or from this network, this hour.
  tooManyMails,

  /// The mail couldn't be sent.
  mailFailed,

  /// The mailed code isn't right.
  wrongCode,

  /// The mailed code is no longer valid: used, too many tries, too old.
  codeExpired,

  /// An agent owns no shared space (ADR 0044, D45).
  agentOwner,

  /// No such space the person is in, or no such member in it; for a link,
  /// one that holds no more.
  notFound,
}

/// A call about a shared space refused for [reason].
final class const SpaceRefused(final SpaceRefusal reason) implements Exception {
  @override
  String toString() => 'SpaceRefused(${reason.name})';
}

/// The shared spaces the instance keeps (halkyone_base's `sharedSpace`
/// endpoint, Halkyon's ADR 0044, D1, D2, D11, D13). Each call throws
/// [SpaceRefused] where the instance refuses it. Tests replace it with a
/// fake.
abstract interface class SharedSpaceGateway() {
  /// Makes a space holding [kind] (the app's word), with the person its
  /// Owner; returns its id, the sync engine's space.
  Future<String> create(String kind);

  /// The spaces the person is a member of, with their role in each.
  Future<List<SpaceInfo>> mine();

  /// The members of [space] and those invited, the Owner first, then as
  /// they joined.
  Future<List<SpaceMember>> members(String space);

  /// Invites the person with [handle] to [space] as [role]: invited until
  /// they join or decline (ADR 0049, D1); the person's own agent joins at
  /// once (D4).
  Future<SpaceMember> invite(String space, String handle, SpaceRole role);

  /// The invitations by @handle waiting for the person or their agents,
  /// the latest first (ADR 0049).
  Future<List<SpaceInvitation>> invitations();

  /// Joins the space [invitation] invites to, as it says; the space.
  Future<SpaceInfo> join(String invitation);

  /// Declines [invitation]: it goes, and nothing records it (ADR 0049, D3).
  Future<void> decline(String invitation);

  /// Mails an invitation to [space] as [role] to [address], worded in
  /// [language] (D37, D38): its link admits whoever proves the address.
  Future<SpaceMember> inviteByEmail(
    String space,
    String address,
    SpaceRole role,
    String language,
  );

  /// What the link of [token] invites to (D39).
  Future<SpaceJoinPreview> preview(String token);

  /// Mails a code to [address], worded in [language], to accept an
  /// invitation sent there; the request it answers.
  Future<String> sendJoinCode(String address, {required String language});

  /// Joins the space the invitation mailed with [token] is to, once [code],
  /// mailed for [request], proves its address (D37); the space.
  Future<SpaceInfo> acceptEmailInvitation(
    String token, {
    required String request,
    required String code,
  });

  /// The link of [space] while someone may join by it; null while not.
  Future<String?> joinLink(String space);

  /// Switches [space]'s link on, a new one, or off for good; the Owner's.
  /// The link while on.
  Future<String?> setJoinLink(String space, {required bool on});

  /// Joins the space whose link [token] is, as a Viewer (D5, D39).
  Future<SpaceInfo> joinByLink(String token);

  /// Marks [space] seen (D40): no longer new to the person.
  Future<void> markSeen(String space);

  /// Gives the member [member] of [space] the role [role]; the Owner's.
  Future<void> setRole(String space, String member, SpaceRole role);

  /// Removes the member or invitation [member] from [space]; the Owner's.
  Future<void> remove(String space, String member);

  /// Makes [member] the Owner of [space], and the person, its Owner, an
  /// Editor.
  Future<void> handOn(String space, String member);

  /// Leaves [space]; its Owner names who takes it on ([nextOwner]).
  Future<void> leave(String space, {String? nextOwner});

  /// Deletes [space] with everything in it; its Owner's.
  Future<void> delete(String space);
}
