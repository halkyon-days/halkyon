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
import 'package:halkyone_halkyon_client/src/protocol/protocol.dart'
    as _it1aqsy8;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../dictionary/dictionary_hit.dart' as _in6hgebk;

/// A dictionary entry with one of its keys: what a text's words were found
/// by, the app looking up every way a sentence may be cut into words.
abstract class DictionaryKeyHit
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DictionaryKeyHit._({
    required this.key,
    required this.hit,
  });

  factory DictionaryKeyHit({
    required String key,
    required _in6hgebk.DictionaryHit hit,
  }) = _DictionaryKeyHitImpl;

  factory DictionaryKeyHit.fromJson(Map<String, dynamic> jsonSerialization) {
    return DictionaryKeyHit(
      key: jsonSerialization['key'] as String,
      hit: _it1aqsy8.Protocol().deserialize<_in6hgebk.DictionaryHit>(
        jsonSerialization['hit'],
      ),
    );
  }

  /// The key asked for that the entry has (`食べる`).
  String key;

  _in6hgebk.DictionaryHit hit;

  /// Returns a shallow copy of this [DictionaryKeyHit]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DictionaryKeyHit copyWith({
    String? key,
    _in6hgebk.DictionaryHit? hit,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DictionaryKeyHit',
      'key': key,
      'hit': hit.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DictionaryKeyHit',
      'key': key,
      'hit': hit.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _DictionaryKeyHitImpl extends DictionaryKeyHit {
  _DictionaryKeyHitImpl({
    required String key,
    required _in6hgebk.DictionaryHit hit,
  }) : super._(
         key: key,
         hit: hit,
       );

  /// Returns a shallow copy of this [DictionaryKeyHit]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DictionaryKeyHit copyWith({
    String? key,
    _in6hgebk.DictionaryHit? hit,
  }) {
    return DictionaryKeyHit(
      key: key ?? this.key,
      hit: hit ?? this.hit.copyWith(),
    );
  }
}
