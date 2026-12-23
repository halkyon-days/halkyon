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

/// One recording of a library item (ADR 0038, D16).
abstract class LibraryAudio
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  LibraryAudio._({
    required this.file,
    this.label,
    required this.durationSeconds,
    required this.size,
  });

  factory LibraryAudio({
    required String file,
    String? label,
    required int durationSeconds,
    required int size,
  }) = _LibraryAudioImpl;

  factory LibraryAudio.fromJson(Map<String, dynamic> jsonSerialization) {
    return LibraryAudio(
      file: jsonSerialization['file'] as String,
      label: jsonSerialization['label'] as String?,
      durationSeconds: jsonSerialization['durationSeconds'] as int,
      size: jsonSerialization['size'] as int,
    );
  }

  /// Its served name: a hash of where it is in the folder, its size and when
  /// it changed, with its extension; a new file is a new name.
  String file;

  /// What tells it from the item's other recordings (`10 minutes`, `Anna`).
  String? label;

  /// How long it plays, in seconds, as the manifest says.
  int durationSeconds;

  /// Its size, in bytes.
  int size;

  /// Returns a shallow copy of this [LibraryAudio]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LibraryAudio copyWith({
    String? file,
    String? label,
    int? durationSeconds,
    int? size,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LibraryAudio',
      'file': file,
      if (label != null) 'label': label,
      'durationSeconds': durationSeconds,
      'size': size,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LibraryAudio',
      'file': file,
      if (label != null) 'label': label,
      'durationSeconds': durationSeconds,
      'size': size,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _LibraryAudioImpl extends LibraryAudio {
  _LibraryAudioImpl({
    required String file,
    String? label,
    required int durationSeconds,
    required int size,
  }) : super._(
         file: file,
         label: label,
         durationSeconds: durationSeconds,
         size: size,
       );

  /// Returns a shallow copy of this [LibraryAudio]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LibraryAudio copyWith({
    String? file,
    Object? label = _Undefined,
    int? durationSeconds,
    int? size,
  }) {
    return LibraryAudio(
      file: file ?? this.file,
      label: label is String? ? label : this.label,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      size: size ?? this.size,
    );
  }
}
