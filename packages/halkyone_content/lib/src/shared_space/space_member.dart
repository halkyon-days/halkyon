/// What a member may do in a shared space (Halkyon's ADR 0044, D2).
enum SpaceRole() {
  /// Everything: manages the members, hands the space on, deletes it.
  owner,

  /// Changes its content.
  editor,

  /// Reads and studies it.
  viewer;

  /// Whether the role changes content: the Owner's and an Editor's.
  bool get writes => this != viewer;
}

/// A shared space the person is a member of: the sync engine's space, what
/// it holds in the app's words, and their role in it; whether it is new to
/// them, someone else having made them a member they haven't seen since,
/// and that one's handle while it is (ADR 0044, D40).
typedef SpaceInfo = ({
  String id,
  String kind,
  SpaceRole role,
  bool isNew,
  String? sharedBy,
});

/// The token a link to join names, from what the person pasted: the link
/// (`https://halkyon.li/join/<token>`, with anything after the token left
/// off) or the token alone; null for nothing.
String? joinTokenOf(String pasted) {
  final text = pasted.trim();
  final at = text.indexOf('/join/');
  final rest = at < 0 ? text : text.substring(at + '/join/'.length);
  final token = rest.split(RegExp(r'[/?#\s]')).first;
  return token.isEmpty ? null : token;
}

/// A member of a shared space, or someone invited who hasn't joined yet, as
/// the members see them: by their public profile, never by account ID.
final class const SpaceMember({
  /// What names them in calls about the space: their membership, or the
  /// invitation while it waits.
  required final String id,

  /// Their handle; null without a public profile.
  required final String? handle,

  /// Their display name; empty without one.
  required final String displayName,
  required final SpaceRole role,

  /// When they joined; null while invited.
  required final DateTime? joinedAt,

  /// Whether the invitation waits for them to join or decline (ADR 0049,
  /// D1).
  required final bool invited,

  /// Whether this is the person.
  required final bool you,

  /// Whether this is an invitation mailed to an address (D38), which
  /// members never see: neither handle nor name.
  final bool byEmail = false,

  /// Whether this is an agent's account (D44), a Viewer always.
  final bool agent = false,

  /// Where their public profile's avatar is; null for none (ADR 0049, D5).
  final String? avatarUrl,
});
