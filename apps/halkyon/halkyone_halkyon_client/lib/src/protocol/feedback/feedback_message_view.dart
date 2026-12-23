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

import '../feedback/feedback_person.dart' as _i4q3oto5;

/// A reply in a thread, as the app shows it.
abstract class FeedbackMessageView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FeedbackMessageView._({
    required this.id,
    required this.by,
    required this.fromAuthor,
    required this.payload,
    this.keyId,
    this.nonce,
    required this.createdAt,
  });

  factory FeedbackMessageView({
    required _isc.UuidValue id,
    required _i4q3oto5.FeedbackPerson by,
    required bool fromAuthor,
    required String payload,
    String? keyId,
    String? nonce,
    required DateTime createdAt,
  }) = _FeedbackMessageViewImpl;

  factory FeedbackMessageView.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedbackMessageView(
      id: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      by: _it1aqsy8.Protocol().deserialize<_i4q3oto5.FeedbackPerson>(
        jsonSerialization['by'],
      ),
      fromAuthor: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['fromAuthor'],
      ),
      payload: jsonSerialization['payload'] as String,
      keyId: jsonSerialization['keyId'] as String?,
      nonce: jsonSerialization['nonce'] as String?,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  _isc.UuidValue id;

  /// Who wrote it, and whether that is the published studyset's author
  /// (in a shared space, its Owner or an Editor).
  _i4q3oto5.FeedbackPerson by;

  bool fromAuthor;

  /// What it says: its payload as written; sealed (keyId), in base64.
  String payload;

  /// The key a reply in a private shared studyset is sealed with, and its
  /// nonce in base64; null while readable.
  String? keyId;

  String? nonce;

  /// When, in UTC.
  DateTime createdAt;

  /// Returns a shallow copy of this [FeedbackMessageView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedbackMessageView copyWith({
    _isc.UuidValue? id,
    _i4q3oto5.FeedbackPerson? by,
    bool? fromAuthor,
    String? payload,
    String? keyId,
    String? nonce,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedbackMessageView',
      'id': id.toJson(),
      'by': by.toJson(),
      'fromAuthor': fromAuthor,
      'payload': payload,
      if (keyId != null) 'keyId': keyId,
      if (nonce != null) 'nonce': nonce,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedbackMessageView',
      'id': id.toJson(),
      'by': by.toJsonForProtocol(),
      'fromAuthor': fromAuthor,
      'payload': payload,
      if (keyId != null) 'keyId': keyId,
      if (nonce != null) 'nonce': nonce,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedbackMessageViewImpl extends FeedbackMessageView {
  _FeedbackMessageViewImpl({
    required _isc.UuidValue id,
    required _i4q3oto5.FeedbackPerson by,
    required bool fromAuthor,
    required String payload,
    String? keyId,
    String? nonce,
    required DateTime createdAt,
  }) : super._(
         id: id,
         by: by,
         fromAuthor: fromAuthor,
         payload: payload,
         keyId: keyId,
         nonce: nonce,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [FeedbackMessageView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedbackMessageView copyWith({
    _isc.UuidValue? id,
    _i4q3oto5.FeedbackPerson? by,
    bool? fromAuthor,
    String? payload,
    Object? keyId = _Undefined,
    Object? nonce = _Undefined,
    DateTime? createdAt,
  }) {
    return FeedbackMessageView(
      id: id ?? this.id,
      by: by ?? this.by.copyWith(),
      fromAuthor: fromAuthor ?? this.fromAuthor,
      payload: payload ?? this.payload,
      keyId: keyId is String? ? keyId : this.keyId,
      nonce: nonce is String? ? nonce : this.nonce,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
