import 'package:equatable/equatable.dart';

/// A person's public profile (ADR 0005, rule 2): the handle others find
/// them by, at the instance's account domain ([address],
/// `ada@halkyon.eu`), a display name, a bio, links and an
/// avatar.
final class const PublicProfile({
  /// The handle as its person wrote it.
  required final String handle,

  /// The handle with the account domain.
  required final String address,

  /// The name shown beside the handle; empty for none.
  final String displayName = '',

  /// A few words about the person; empty for none.
  final String bio = '',

  /// Pages about the person, in their order.
  final List<String> links = const [],

  /// Those of [links] whose pages link back to [pageUrl] with `rel="me"`,
  /// as the instance last checked (ADR 0011).
  final List<String> verifiedLinks = const [],

  /// The profile's page on the web (`https://halkyon.eu/@ada`),
  /// which the person's other pages link back to; null where the instance
  /// has none.
  final String? pageUrl,

  /// Where their avatar is, a PNG; null for none.
  final String? avatarUrl,

  /// Whether the handle is fixed: its person has published.
  final bool handleFixed = false,
}) with Equatable {
  /// This profile with [verified] as its links checked, those it still has.
  PublicProfile withVerifiedLinks(List<String> verified) => PublicProfile(
    handle: handle,
    address: address,
    displayName: displayName,
    bio: bio,
    links: links,
    verifiedLinks: [
      for (final link in verified)
        if (links.contains(link)) link,
    ],
    pageUrl: pageUrl,
    avatarUrl: avatarUrl,
    handleFixed: handleFixed,
  );

  /// The most links a profile holds, as the instance allows.
  static const maxLinks = 4;

  /// The longest a display name may be, as the instance allows.
  static const maxDisplayNameLength = 30;

  /// The longest a handle may be (Mastodon's rule, as the instance's).
  static const maxHandleLength = 30;

  /// The longest a bio may be, as the instance allows.
  static const maxBioLength = 500;

  /// The longest a link may be, as the instance allows.
  static const maxLinkLength = 2000;

  @override
  List<Object?> get props => [
    handle,
    address,
    displayName,
    bio,
    links,
    verifiedLinks,
    pageUrl,
    avatarUrl,
    handleFixed,
  ];
}

/// Why the instance refused to save or remove a profile.
enum ProfileProblem() {
  /// The handle isn't 1 to 30 letters, digits or underscores.
  handleInvalid,

  /// The handle is kept for the instance.
  handleReserved,

  /// Someone else has the handle.
  handleTaken,

  /// The person has published: the handle is fixed, the profile stays.
  published,

  /// The display name is too long.
  displayNameTooLong,

  /// The bio is too long.
  bioTooLong,

  /// Too many links.
  tooManyLinks,

  /// A link isn't an absolute HTTP(S) URL.
  linkInvalid,

  /// The picture can't be read, or isn't a PNG of at most 1 MB.
  avatarInvalid,

  /// The links were checked too often in the last hour.
  tooManyLinkChecks,

  /// Too many handles were asked about in the last hour.
  tooManyHandleChecks;

  /// The problems with a handle.
  static const handleProblems = {
    handleInvalid,
    handleReserved,
    handleTaken,
    published,
    tooManyHandleChecks,
  };
}

/// The instance refused to save or remove a profile, for [problem];
/// nothing changed.
final class ProfileRefused(final ProfileProblem problem) implements Exception {
  @override
  String toString() => 'ProfileRefused($problem)';
}
