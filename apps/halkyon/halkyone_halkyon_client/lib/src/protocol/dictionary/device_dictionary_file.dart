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

/// A file a device downloads to look Japanese up by itself (ADR 0012): MeCab's
/// IPADIC, which cuts text into words, or a dictionary as the instance holds it.
/// The app keeps one of each name and downloads it again when its hash changes.
abstract class DeviceDictionaryFile
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DeviceDictionaryFile._({
    required this.name,
    required this.url,
    required this.sha256,
    required this.size,
  });

  factory DeviceDictionaryFile({
    required String name,
    required String url,
    required String sha256,
    required int size,
  }) = _DeviceDictionaryFileImpl;

  factory DeviceDictionaryFile.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return DeviceDictionaryFile(
      name: jsonSerialization['name'] as String,
      url: jsonSerialization['url'] as String,
      sha256: jsonSerialization['sha256'] as String,
      size: jsonSerialization['size'] as int,
    );
  }

  /// What it is: `mecab-ipadic`, or a dictionary by its source and meaning
  /// language (`jmdict-en`).
  String name;

  /// Where to download it, on the instance's web server.
  String url;

  /// Its SHA-256, in hex.
  String sha256;

  /// Its size, in bytes.
  int size;

  /// Returns a shallow copy of this [DeviceDictionaryFile]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DeviceDictionaryFile copyWith({
    String? name,
    String? url,
    String? sha256,
    int? size,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DeviceDictionaryFile',
      'name': name,
      'url': url,
      'sha256': sha256,
      'size': size,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DeviceDictionaryFile',
      'name': name,
      'url': url,
      'sha256': sha256,
      'size': size,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _DeviceDictionaryFileImpl extends DeviceDictionaryFile {
  _DeviceDictionaryFileImpl({
    required String name,
    required String url,
    required String sha256,
    required int size,
  }) : super._(
         name: name,
         url: url,
         sha256: sha256,
         size: size,
       );

  /// Returns a shallow copy of this [DeviceDictionaryFile]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DeviceDictionaryFile copyWith({
    String? name,
    String? url,
    String? sha256,
    int? size,
  }) {
    return DeviceDictionaryFile(
      name: name ?? this.name,
      url: url ?? this.url,
      sha256: sha256 ?? this.sha256,
      size: size ?? this.size,
    );
  }
}
