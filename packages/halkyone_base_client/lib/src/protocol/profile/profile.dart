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
import 'package:halkyone_base_client/src/protocol/protocol.dart' as _ic344pde;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// A person's public profile as the app shows it (ADR 0005, rule 2): never
/// whose it is, only who they say they are.
abstract class Profile
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Profile._({
    required this.handle,
    required this.address,
    required this.displayName,
    required this.bio,
    required this.links,
    this.verifiedLinks,
    this.pageUrl,
    this.avatarUrl,
    required this.handleFixed,
    this.agentOf,
  });

  factory Profile({
    required String handle,
    required String address,
    required String displayName,
    required String bio,
    required List<String> links,
    List<String>? verifiedLinks,
    String? pageUrl,
    String? avatarUrl,
    required bool handleFixed,
    String? agentOf,
  }) = _ProfileImpl;

  factory Profile.fromJson(Map<String, dynamic> jsonSerialization) {
    return Profile(
      handle: jsonSerialization['handle'] as String,
      address: jsonSerialization['address'] as String,
      displayName: jsonSerialization['displayName'] as String,
      bio: jsonSerialization['bio'] as String,
      links: _ic344pde.Protocol().deserialize<List<String>>(
        jsonSerialization['links'],
      ),
      verifiedLinks: jsonSerialization['verifiedLinks'] == null
          ? null
          : _ic344pde.Protocol().deserialize<List<String>>(
              jsonSerialization['verifiedLinks'],
            ),
      pageUrl: jsonSerialization['pageUrl'] as String?,
      avatarUrl: jsonSerialization['avatarUrl'] as String?,
      handleFixed: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['handleFixed'],
      ),
      agentOf: jsonSerialization['agentOf'] as String?,
    );
  }

  /// The handle as its person wrote it.
  String handle;

  /// The handle with the account domain, as the fediverse knows it
  /// (`ada@halkyon.eu`).
  String address;

  /// The name shown beside the handle; empty for none.
  String displayName;

  /// A few words about the person; empty for none.
  String bio;

  /// Pages about the person, in their order.
  List<String> links;

  /// Those of [links] whose pages link back to [pageUrl] with `rel="me"`
  /// (ADR 0011). Null from servers that predate it: none.
  List<String>? verifiedLinks;

  /// The profile's page on the web (`https://halkyon.eu/@ada`),
  /// which a person's other pages link back to. Null where the instance
  /// has none, and from servers that predate it.
  String? pageUrl;

  /// Where their avatar is, a PNG; null for none.
  String? avatarUrl;

  /// Whether the handle is fixed, as its person has published.
  bool handleFixed;

  /// For an agent (Halkyon's ADR 0044, D45), its owner's handle; null for a
  /// person.
  String? agentOf;

  /// Returns a shallow copy of this [Profile]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Profile copyWith({
    String? handle,
    String? address,
    String? displayName,
    String? bio,
    List<String>? links,
    List<String>? verifiedLinks = const _isc.$UndefinedList<String>(),
    String? pageUrl,
    String? avatarUrl,
    bool? handleFixed,
    String? agentOf,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.Profile',
      'handle': handle,
      'address': address,
      'displayName': displayName,
      'bio': bio,
      'links': links.toJson(),
      if (verifiedLinks != null) 'verifiedLinks': verifiedLinks?.toJson(),
      if (pageUrl != null) 'pageUrl': pageUrl,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      'handleFixed': handleFixed,
      if (agentOf != null) 'agentOf': agentOf,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.Profile',
      'handle': handle,
      'address': address,
      'displayName': displayName,
      'bio': bio,
      'links': links.toJson(),
      if (verifiedLinks != null) 'verifiedLinks': verifiedLinks?.toJson(),
      if (pageUrl != null) 'pageUrl': pageUrl,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      'handleFixed': handleFixed,
      if (agentOf != null) 'agentOf': agentOf,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ProfileImpl extends Profile {
  _ProfileImpl({
    required String handle,
    required String address,
    required String displayName,
    required String bio,
    required List<String> links,
    List<String>? verifiedLinks,
    String? pageUrl,
    String? avatarUrl,
    required bool handleFixed,
    String? agentOf,
  }) : super._(
         handle: handle,
         address: address,
         displayName: displayName,
         bio: bio,
         links: links,
         verifiedLinks: verifiedLinks,
         pageUrl: pageUrl,
         avatarUrl: avatarUrl,
         handleFixed: handleFixed,
         agentOf: agentOf,
       );

  /// Returns a shallow copy of this [Profile]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Profile copyWith({
    String? handle,
    String? address,
    String? displayName,
    String? bio,
    List<String>? links,
    List<String>? verifiedLinks = const _isc.$UndefinedList<String>(),
    Object? pageUrl = _Undefined,
    Object? avatarUrl = _Undefined,
    bool? handleFixed,
    Object? agentOf = _Undefined,
  }) {
    return Profile(
      handle: handle ?? this.handle,
      address: address ?? this.address,
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      links: links ?? this.links.map((e0) => e0).toList(),
      verifiedLinks: verifiedLinks is _isc.UndefinedSentinel
          ? this.verifiedLinks?.map((e0) => e0).toList()
          : verifiedLinks,
      pageUrl: pageUrl is String? ? pageUrl : this.pageUrl,
      avatarUrl: avatarUrl is String? ? avatarUrl : this.avatarUrl,
      handleFixed: handleFixed ?? this.handleFixed,
      agentOf: agentOf is String? ? agentOf : this.agentOf,
    );
  }
}
