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
import 'package:halkyone_halkyon_server/src/generated/protocol.dart'
    as _ig104ati;
import 'package:serverpod/serverpod.dart' as _is;

import '../feedback/feedback_message_view.dart' as _irmjyw1o;
import '../feedback/feedback_person.dart' as _i4q3oto5;

/// A thread of reports and suggestions as the app shows it: on which
/// published studyset, or in which shared space (Halkyon's ADR 0044, D46),
/// by whom, what it says (its payload's JSON, or sealed), its replies, and
/// where it stands.
abstract class FeedbackView
    implements _is.SerializableModel, _is.ProtocolSerialization {
  FeedbackView._({
    required this.threadId,
    required this.publicId,
    required this.studysetTitle,
    required this.location,
    required this.kind,
    required this.writer,
    required this.payload,
    this.space,
    this.keyId,
    this.nonce,
    required this.createdAt,
    required this.messages,
    required this.status,
    required this.hidden,
    required this.mine,
    required this.forMe,
    required this.unseen,
  });

  factory FeedbackView({
    required _is.UuidValue threadId,
    required _is.UuidValue publicId,
    required String studysetTitle,
    required String location,
    required String kind,
    required _i4q3oto5.FeedbackPerson writer,
    required String payload,
    _is.UuidValue? space,
    String? keyId,
    String? nonce,
    required DateTime createdAt,
    required List<_irmjyw1o.FeedbackMessageView> messages,
    required String status,
    required bool hidden,
    required bool mine,
    required bool forMe,
    required bool unseen,
  }) = _FeedbackViewImpl;

  factory FeedbackView.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedbackView(
      threadId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['threadId'],
      ),
      publicId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['publicId'],
      ),
      studysetTitle: jsonSerialization['studysetTitle'] as String,
      location: jsonSerialization['location'] as String,
      kind: jsonSerialization['kind'] as String,
      writer: _ig104ati.Protocol().deserialize<_i4q3oto5.FeedbackPerson>(
        jsonSerialization['writer'],
      ),
      payload: jsonSerialization['payload'] as String,
      space: jsonSerialization['space'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['space']),
      keyId: jsonSerialization['keyId'] as String?,
      nonce: jsonSerialization['nonce'] as String?,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      messages: _ig104ati.Protocol()
          .deserialize<List<_irmjyw1o.FeedbackMessageView>>(
            jsonSerialization['messages'],
          ),
      status: jsonSerialization['status'] as String,
      hidden: _is.BoolJsonExtension.fromJson(jsonSerialization['hidden']),
      mine: _is.BoolJsonExtension.fromJson(jsonSerialization['mine']),
      forMe: _is.BoolJsonExtension.fromJson(jsonSerialization['forMe']),
      unseen: _is.BoolJsonExtension.fromJson(jsonSerialization['unseen']),
    );
  }

  _is.UuidValue threadId;

  /// The published studyset: its public id, title and location; in a
  /// shared space, the space's id, and neither title nor location.
  _is.UuidValue publicId;

  String studysetTitle;

  String location;

  /// 'report' or 'suggestion'; 'space-report' or 'space-suggestion' in a
  /// shared space.
  String kind;

  /// Who wrote it.
  _i4q3oto5.FeedbackPerson writer;

  /// What it says: its payload as written; sealed (keyId), in base64.
  String payload;

  /// The shared space it is in (D46); null on a published studyset.
  _is.UuidValue? space;

  /// The key a thread in a private shared studyset is sealed with, and
  /// its nonce in base64; null while readable.
  String? keyId;

  String? nonce;

  /// When it was written, in UTC.
  DateTime createdAt;

  /// Its replies, oldest first.
  List<_irmjyw1o.FeedbackMessageView> messages;

  /// 'open', 'closed', 'accepted' or 'declined'.
  String status;

  /// Whether the author hid it: then only its writer and the author see it.
  bool hidden;

  /// Whether the caller wrote it; whether the caller is the author (in a
  /// shared space, its Owner or an Editor, who decide on it).
  bool mine;

  bool forMe;

  /// Whether something in it is new to the caller.
  bool unseen;

  /// Returns a shallow copy of this [FeedbackView]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FeedbackView copyWith({
    _is.UuidValue? threadId,
    _is.UuidValue? publicId,
    String? studysetTitle,
    String? location,
    String? kind,
    _i4q3oto5.FeedbackPerson? writer,
    String? payload,
    _is.UuidValue? space = const _is.$UndefinedUuidValue(),
    String? keyId,
    String? nonce,
    DateTime? createdAt,
    List<_irmjyw1o.FeedbackMessageView>? messages,
    String? status,
    bool? hidden,
    bool? mine,
    bool? forMe,
    bool? unseen,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedbackView',
      'threadId': threadId.toJson(),
      'publicId': publicId.toJson(),
      'studysetTitle': studysetTitle,
      'location': location,
      'kind': kind,
      'writer': writer.toJson(),
      'payload': payload,
      if (space != null) 'space': space?.toJson(),
      if (keyId != null) 'keyId': keyId,
      if (nonce != null) 'nonce': nonce,
      'createdAt': createdAt.toJson(),
      'messages': messages.toJson(valueToJson: (v) => v.toJson()),
      'status': status,
      'hidden': hidden,
      'mine': mine,
      'forMe': forMe,
      'unseen': unseen,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedbackView',
      'threadId': threadId.toJson(),
      'publicId': publicId.toJson(),
      'studysetTitle': studysetTitle,
      'location': location,
      'kind': kind,
      'writer': writer.toJsonForProtocol(),
      'payload': payload,
      if (space != null) 'space': space?.toJson(),
      if (keyId != null) 'keyId': keyId,
      if (nonce != null) 'nonce': nonce,
      'createdAt': createdAt.toJson(),
      'messages': messages.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'status': status,
      'hidden': hidden,
      'mine': mine,
      'forMe': forMe,
      'unseen': unseen,
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedbackViewImpl extends FeedbackView {
  _FeedbackViewImpl({
    required _is.UuidValue threadId,
    required _is.UuidValue publicId,
    required String studysetTitle,
    required String location,
    required String kind,
    required _i4q3oto5.FeedbackPerson writer,
    required String payload,
    _is.UuidValue? space,
    String? keyId,
    String? nonce,
    required DateTime createdAt,
    required List<_irmjyw1o.FeedbackMessageView> messages,
    required String status,
    required bool hidden,
    required bool mine,
    required bool forMe,
    required bool unseen,
  }) : super._(
         threadId: threadId,
         publicId: publicId,
         studysetTitle: studysetTitle,
         location: location,
         kind: kind,
         writer: writer,
         payload: payload,
         space: space,
         keyId: keyId,
         nonce: nonce,
         createdAt: createdAt,
         messages: messages,
         status: status,
         hidden: hidden,
         mine: mine,
         forMe: forMe,
         unseen: unseen,
       );

  /// Returns a shallow copy of this [FeedbackView]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FeedbackView copyWith({
    _is.UuidValue? threadId,
    _is.UuidValue? publicId,
    String? studysetTitle,
    String? location,
    String? kind,
    _i4q3oto5.FeedbackPerson? writer,
    String? payload,
    _is.UuidValue? space = const _is.$UndefinedUuidValue(),
    Object? keyId = _Undefined,
    Object? nonce = _Undefined,
    DateTime? createdAt,
    List<_irmjyw1o.FeedbackMessageView>? messages,
    String? status,
    bool? hidden,
    bool? mine,
    bool? forMe,
    bool? unseen,
  }) {
    return FeedbackView(
      threadId: threadId ?? this.threadId,
      publicId: publicId ?? this.publicId,
      studysetTitle: studysetTitle ?? this.studysetTitle,
      location: location ?? this.location,
      kind: kind ?? this.kind,
      writer: writer ?? this.writer.copyWith(),
      payload: payload ?? this.payload,
      space: space is _is.UndefinedSentinel ? this.space : space,
      keyId: keyId is String? ? keyId : this.keyId,
      nonce: nonce is String? ? nonce : this.nonce,
      createdAt: createdAt ?? this.createdAt,
      messages: messages ?? this.messages.map((e0) => e0.copyWith()).toList(),
      status: status ?? this.status,
      hidden: hidden ?? this.hidden,
      mine: mine ?? this.mine,
      forMe: forMe ?? this.forMe,
      unseen: unseen ?? this.unseen,
    );
  }
}
