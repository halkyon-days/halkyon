/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// Why publishing was refused; nothing was published.
enum PublishRefusal implements _isc.SerializableModel {
  /// The person has no public profile yet: a release names its author.
  noProfile,

  /// A studyset's licence doesn't allow passing it on (none, or one not
  /// known to be open): mirroring and copying are passing it on. `items`
  /// says which studysets.
  licenseNotOpen,

  /// Cards, notes or steps have a conflict to settle first (`items` says
  /// which).
  conflicts,

  /// Files of the content haven't reached the instance yet: a device still
  /// uploads them.
  filesMissing,

  /// Nothing changed since the last release.
  nothingChanged,

  /// The release notes are longer than 5,000 characters.
  notesTooLong,

  /// The name isn't 1 to 50 lower-case letters, digits or hyphens, starting
  /// with a letter or digit.
  slugInvalid,

  /// Another studyset of the person has the name.
  slugTaken,

  /// The studyset has its name since its first publish: others refer to it.
  slugFixed,

  /// Publishing that studyset is already under way.
  busy,

  /// It is a copy of a published studyset whose licence forbids passing on
  /// adaptations ("no derivatives"): only its author publishes it.
  forkForbidden,

  /// It is a copy of a published studyset under a licence that asks
  /// adaptations to stay under it (ShareAlike): `license` says which.
  licenseMustStay,

  /// The studyset is private (ADR 0019): its content is encrypted, so the
  /// instance can't read a release from it. Making it non-private opens it.
  private,

  /// The tag names the device sent don't name exactly the tags the release's
  /// items carry, or a tag the release needs has no name the instance can
  /// read: tags are encrypted with the person's key (ADR 0019, D2).
  tagNamesMismatch,

  /// The studyset is a topic, inside another: only whole, top-level
  /// studysets are published, a topic with its studyset (the developer's,
  /// 17 Nov 2026; ADR 0005's amendment). A topic published before stays
  /// published until withdrawn, with no new release.
  topic,

  /// A release's tag empty, longer than 60 characters, or more than 5 for
  /// one release (`tagRelease`, `publish`'s `releaseTags`).
  tagInvalid;

  static PublishRefusal fromJson(String name) {
    switch (name) {
      case 'noProfile':
        return PublishRefusal.noProfile;
      case 'licenseNotOpen':
        return PublishRefusal.licenseNotOpen;
      case 'conflicts':
        return PublishRefusal.conflicts;
      case 'filesMissing':
        return PublishRefusal.filesMissing;
      case 'nothingChanged':
        return PublishRefusal.nothingChanged;
      case 'notesTooLong':
        return PublishRefusal.notesTooLong;
      case 'slugInvalid':
        return PublishRefusal.slugInvalid;
      case 'slugTaken':
        return PublishRefusal.slugTaken;
      case 'slugFixed':
        return PublishRefusal.slugFixed;
      case 'busy':
        return PublishRefusal.busy;
      case 'forkForbidden':
        return PublishRefusal.forkForbidden;
      case 'licenseMustStay':
        return PublishRefusal.licenseMustStay;
      case 'private':
        return PublishRefusal.private;
      case 'tagNamesMismatch':
        return PublishRefusal.tagNamesMismatch;
      case 'topic':
        return PublishRefusal.topic;
      case 'tagInvalid':
        return PublishRefusal.tagInvalid;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "PublishRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
