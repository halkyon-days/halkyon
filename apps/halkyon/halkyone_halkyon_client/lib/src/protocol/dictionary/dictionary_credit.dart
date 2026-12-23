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

/// Who made what a dictionary is drawn from, under which licence.
abstract class DictionaryCredit
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DictionaryCredit._({
    required this.name,
    required this.by,
    required this.license,
    required this.url,
  });

  factory DictionaryCredit({
    required String name,
    required String by,
    required String license,
    required String url,
  }) = _DictionaryCreditImpl;

  factory DictionaryCredit.fromJson(Map<String, dynamic> jsonSerialization) {
    return DictionaryCredit(
      name: jsonSerialization['name'] as String,
      by: jsonSerialization['by'] as String,
      license: jsonSerialization['license'] as String,
      url: jsonSerialization['url'] as String,
    );
  }

  /// What it is (`JMdict`).
  String name;

  /// Who made it.
  String by;

  /// Its licence, an SPDX identifier.
  String license;

  /// Where it is described.
  String url;

  /// Returns a shallow copy of this [DictionaryCredit]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DictionaryCredit copyWith({
    String? name,
    String? by,
    String? license,
    String? url,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DictionaryCredit',
      'name': name,
      'by': by,
      'license': license,
      'url': url,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DictionaryCredit',
      'name': name,
      'by': by,
      'license': license,
      'url': url,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _DictionaryCreditImpl extends DictionaryCredit {
  _DictionaryCreditImpl({
    required String name,
    required String by,
    required String license,
    required String url,
  }) : super._(
         name: name,
         by: by,
         license: license,
         url: url,
       );

  /// Returns a shallow copy of this [DictionaryCredit]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DictionaryCredit copyWith({
    String? name,
    String? by,
    String? license,
    String? url,
  }) {
    return DictionaryCredit(
      name: name ?? this.name,
      by: by ?? this.by,
      license: license ?? this.license,
      url: url ?? this.url,
    );
  }
}
