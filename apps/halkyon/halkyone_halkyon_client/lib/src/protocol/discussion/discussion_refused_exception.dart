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

import '../discussion/discussion_refusal.dart' as _i5ff9exj;

/// Writing in a discussion was refused; nothing changed.
abstract class DiscussionRefusedException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  DiscussionRefusedException._({required this.reason});

  factory DiscussionRefusedException({
    required _i5ff9exj.DiscussionRefusal reason,
  }) = _DiscussionRefusedExceptionImpl;

  factory DiscussionRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return DiscussionRefusedException(
      reason: _i5ff9exj.DiscussionRefusal.fromJson(
        (jsonSerialization['reason'] as String),
      ),
    );
  }

  /// Why it was refused.
  _i5ff9exj.DiscussionRefusal reason;

  /// Returns a shallow copy of this [DiscussionRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DiscussionRefusedException copyWith({_i5ff9exj.DiscussionRefusal? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DiscussionRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DiscussionRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  String toString() {
    return 'DiscussionRefusedException(reason: $reason)';
  }
}

class _DiscussionRefusedExceptionImpl extends DiscussionRefusedException {
  _DiscussionRefusedExceptionImpl({required _i5ff9exj.DiscussionRefusal reason})
    : super._(reason: reason);

  /// Returns a shallow copy of this [DiscussionRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DiscussionRefusedException copyWith({_i5ff9exj.DiscussionRefusal? reason}) {
    return DiscussionRefusedException(reason: reason ?? this.reason);
  }
}
