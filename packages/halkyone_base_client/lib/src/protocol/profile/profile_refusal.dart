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

/// Why saving or removing a public profile was refused; nothing changed.
enum ProfileRefusal implements _isc.SerializableModel {
  /// The handle isn't 1 to 30 letters (a to z), digits or underscores.
  handleInvalid,

  /// The handle is kept for the instance (`admin`, `support`, …).
  handleReserved,

  /// Someone else has the handle, whatever its case.
  handleTaken,

  /// The person has published: their handle can't change, nor their profile
  /// go, any more.
  published,

  /// The display name is longer than 30 characters.
  displayNameTooLong,

  /// The bio is longer than 500 characters.
  bioTooLong,

  /// More than 4 links.
  tooManyLinks,

  /// A link isn't an absolute HTTP(S) URL of at most 2,000 characters.
  linkInvalid,

  /// The avatar isn't a PNG of at most 1 MB.
  avatarInvalid,

  /// The links were checked too often in the last hour.
  tooManyLinkChecks,

  /// Too many answers about new handles in the last hour (checking them,
  /// saving, signing up or blocking with them): each tells which handles
  /// exist.
  tooManyHandleChecks;

  static ProfileRefusal fromJson(String name) {
    switch (name) {
      case 'handleInvalid':
        return ProfileRefusal.handleInvalid;
      case 'handleReserved':
        return ProfileRefusal.handleReserved;
      case 'handleTaken':
        return ProfileRefusal.handleTaken;
      case 'published':
        return ProfileRefusal.published;
      case 'displayNameTooLong':
        return ProfileRefusal.displayNameTooLong;
      case 'bioTooLong':
        return ProfileRefusal.bioTooLong;
      case 'tooManyLinks':
        return ProfileRefusal.tooManyLinks;
      case 'linkInvalid':
        return ProfileRefusal.linkInvalid;
      case 'avatarInvalid':
        return ProfileRefusal.avatarInvalid;
      case 'tooManyLinkChecks':
        return ProfileRefusal.tooManyLinkChecks;
      case 'tooManyHandleChecks':
        return ProfileRefusal.tooManyHandleChecks;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "ProfileRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
