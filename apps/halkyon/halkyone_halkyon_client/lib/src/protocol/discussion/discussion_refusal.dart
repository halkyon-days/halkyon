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

/// Why writing in a discussion was refused; nothing changed.
enum DiscussionRefusal implements _isc.SerializableModel {
  /// The person signed in without an identity: anything involving other
  /// people needs one.
  noIdentity,

  /// The person has no public profile: posts name their writer.
  noProfile,

  /// The studyset's author keeps the person from writing on their
  /// studysets.
  blocked,

  /// The author took the studyset off Explore: what is there stays
  /// readable, but nobody asks anything new.
  withdrawn,

  /// The release doesn't hold what the question would be about.
  notInRelease,

  /// A title or text left empty.
  empty,

  /// A title, text or comment longer than allowed.
  tooLong,

  /// More posts in the last hour than a person may write.
  tooMany;

  static DiscussionRefusal fromJson(String name) {
    switch (name) {
      case 'noIdentity':
        return DiscussionRefusal.noIdentity;
      case 'noProfile':
        return DiscussionRefusal.noProfile;
      case 'blocked':
        return DiscussionRefusal.blocked;
      case 'withdrawn':
        return DiscussionRefusal.withdrawn;
      case 'notInRelease':
        return DiscussionRefusal.notInRelease;
      case 'empty':
        return DiscussionRefusal.empty;
      case 'tooLong':
        return DiscussionRefusal.tooLong;
      case 'tooMany':
        return DiscussionRefusal.tooMany;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "DiscussionRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
