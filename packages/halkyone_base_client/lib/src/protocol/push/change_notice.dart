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

/// What a running app's stream tells it (Halkyon's ADR 0054, D12): that
/// something changed in a space it syncs, nothing more; the first as it
/// connects, so that it catches up on what it missed meanwhile.
abstract class ChangeNotice
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ChangeNotice._({required this.opened});

  factory ChangeNotice({required bool opened}) = _ChangeNoticeImpl;

  factory ChangeNotice.fromJson(Map<String, dynamic> jsonSerialization) {
    return ChangeNotice(
      opened: _isc.BoolJsonExtension.fromJson(jsonSerialization['opened']),
    );
  }

  /// Whether the stream just connected, rather than told of a change.
  bool opened;

  /// Returns a shallow copy of this [ChangeNotice]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ChangeNotice copyWith({bool? opened});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.ChangeNotice',
      'opened': opened,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.ChangeNotice',
      'opened': opened,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _ChangeNoticeImpl extends ChangeNotice {
  _ChangeNoticeImpl({required bool opened}) : super._(opened: opened);

  /// Returns a shallow copy of this [ChangeNotice]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ChangeNotice copyWith({bool? opened}) {
    return ChangeNotice(opened: opened ?? this.opened);
  }
}
