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

/// A device's report of the studysets copied from one publication (ADR 0019,
/// D3): the copy's studysets, its topics with it.
abstract class CopyReport
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  CopyReport._({
    required this.publicationId,
    required this.studysetIds,
  });

  factory CopyReport({
    required String publicationId,
    required List<_isc.UuidValue> studysetIds,
  }) = _CopyReportImpl;

  factory CopyReport.fromJson(Map<String, dynamic> jsonSerialization) {
    return CopyReport(
      publicationId: jsonSerialization['publicationId'] as String,
      studysetIds: _it1aqsy8.Protocol().deserialize<List<_isc.UuidValue>>(
        jsonSerialization['studysetIds'],
      ),
    );
  }

  /// The publication's public id.
  String publicationId;

  /// The person's studysets that are part of the copy.
  List<_isc.UuidValue> studysetIds;

  /// Returns a shallow copy of this [CopyReport]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CopyReport copyWith({
    String? publicationId,
    List<_isc.UuidValue>? studysetIds,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CopyReport',
      'publicationId': publicationId,
      'studysetIds': studysetIds.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CopyReport',
      'publicationId': publicationId,
      'studysetIds': studysetIds.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _CopyReportImpl extends CopyReport {
  _CopyReportImpl({
    required String publicationId,
    required List<_isc.UuidValue> studysetIds,
  }) : super._(
         publicationId: publicationId,
         studysetIds: studysetIds,
       );

  /// Returns a shallow copy of this [CopyReport]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CopyReport copyWith({
    String? publicationId,
    List<_isc.UuidValue>? studysetIds,
  }) {
    return CopyReport(
      publicationId: publicationId ?? this.publicationId,
      studysetIds: studysetIds ?? this.studysetIds.map((e0) => e0).toList(),
    );
  }
}
