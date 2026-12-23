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

/// Why a call about a shared space was refused (ADR 0044); nothing changed.
enum SharedSpaceRefusal implements _isc.SerializableModel {
  /// The host keeps no shared spaces.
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

  /// Invitations by mail name who invites by their handle: the caller has
  /// none.
  handleNeeded,

  /// The code proved another address than the one invited (D37).
  otherAddress,

  /// An agent owns no shared space: it creates none and is handed none (D45).
  agentOwner;

  static SharedSpaceRefusal fromJson(String name) {
    switch (name) {
      case 'unavailable':
        return SharedSpaceRefusal.unavailable;
      case 'notAllowed':
        return SharedSpaceRefusal.notAllowed;
      case 'noSuchHandle':
        return SharedSpaceRefusal.noSuchHandle;
      case 'alreadyMember':
        return SharedSpaceRefusal.alreadyMember;
      case 'ownerRole':
        return SharedSpaceRefusal.ownerRole;
      case 'self':
        return SharedSpaceRefusal.self;
      case 'nextOwnerNeeded':
        return SharedSpaceRefusal.nextOwnerNeeded;
      case 'lastMember':
        return SharedSpaceRefusal.lastMember;
      case 'handleNeeded':
        return SharedSpaceRefusal.handleNeeded;
      case 'otherAddress':
        return SharedSpaceRefusal.otherAddress;
      case 'agentOwner':
        return SharedSpaceRefusal.agentOwner;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "SharedSpaceRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
