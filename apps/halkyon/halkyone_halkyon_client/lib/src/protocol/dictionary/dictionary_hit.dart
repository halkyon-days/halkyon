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

/// A dictionary entry as the app receives it: what it shows and turns into a
/// card, without what only the search needs.
abstract class DictionaryHit
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DictionaryHit._({
    required this.source,
    required this.sourceId,
    required this.headword,
    this.reading,
    required this.labels,
    required this.entry,
    this.version,
  });

  factory DictionaryHit({
    required String source,
    required String sourceId,
    required String headword,
    String? reading,
    required List<String> labels,
    required String entry,
    String? version,
  }) = _DictionaryHitImpl;

  factory DictionaryHit.fromJson(Map<String, dynamic> jsonSerialization) {
    return DictionaryHit(
      source: jsonSerialization['source'] as String,
      sourceId: jsonSerialization['sourceId'] as String,
      headword: jsonSerialization['headword'] as String,
      reading: jsonSerialization['reading'] as String?,
      labels: _it1aqsy8.Protocol().deserialize<List<String>>(
        jsonSerialization['labels'],
      ),
      entry: jsonSerialization['entry'] as String,
      version: jsonSerialization['version'] as String?,
    );
  }

  /// The source and the entry's id in it: a card keeps them, to find the
  /// word again and not to add it twice.
  String source;

  String sourceId;

  String headword;

  /// Null when the headword is its own reading.
  String? reading;

  /// `common`, `jlpt:n5`, …
  List<String> labels;

  /// The entry as cards take it, as JSON (the curator's README).
  String entry;

  /// A digest of what cards take of it; a card keeps it, to know when the
  /// entry was corrected since. Null from a server older than it.
  String? version;

  /// Returns a shallow copy of this [DictionaryHit]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DictionaryHit copyWith({
    String? source,
    String? sourceId,
    String? headword,
    String? reading,
    List<String>? labels,
    String? entry,
    String? version,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DictionaryHit',
      'source': source,
      'sourceId': sourceId,
      'headword': headword,
      if (reading != null) 'reading': reading,
      'labels': labels.toJson(),
      'entry': entry,
      if (version != null) 'version': version,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DictionaryHit',
      'source': source,
      'sourceId': sourceId,
      'headword': headword,
      if (reading != null) 'reading': reading,
      'labels': labels.toJson(),
      'entry': entry,
      if (version != null) 'version': version,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DictionaryHitImpl extends DictionaryHit {
  _DictionaryHitImpl({
    required String source,
    required String sourceId,
    required String headword,
    String? reading,
    required List<String> labels,
    required String entry,
    String? version,
  }) : super._(
         source: source,
         sourceId: sourceId,
         headword: headword,
         reading: reading,
         labels: labels,
         entry: entry,
         version: version,
       );

  /// Returns a shallow copy of this [DictionaryHit]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DictionaryHit copyWith({
    String? source,
    String? sourceId,
    String? headword,
    Object? reading = _Undefined,
    List<String>? labels,
    String? entry,
    Object? version = _Undefined,
  }) {
    return DictionaryHit(
      source: source ?? this.source,
      sourceId: sourceId ?? this.sourceId,
      headword: headword ?? this.headword,
      reading: reading is String? ? reading : this.reading,
      labels: labels ?? this.labels.map((e0) => e0).toList(),
      entry: entry ?? this.entry,
      version: version is String? ? version : this.version,
    );
  }
}
