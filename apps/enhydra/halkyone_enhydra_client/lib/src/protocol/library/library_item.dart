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
import 'package:halkyone_enhydra_client/src/protocol/protocol.dart'
    as _idbqiolq;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../library/library_audio.dart' as _isi4clkz;

/// An item of the instance's library (ADR 0038, D16): something to listen to,
/// in one or more recordings, with what the operator says of it and the
/// licence and credit it is offered under.
abstract class LibraryItem
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  LibraryItem._({
    required this.id,
    required this.title,
    required this.category,
    this.description,
    this.speaker,
    required this.language,
    this.image,
    required this.audio,
    required this.licence,
    required this.credit,
    this.licenceUrl,
  });

  factory LibraryItem({
    required String id,
    required String title,
    required String category,
    String? description,
    String? speaker,
    required String language,
    String? image,
    required List<_isi4clkz.LibraryAudio> audio,
    required String licence,
    required String credit,
    String? licenceUrl,
  }) = _LibraryItemImpl;

  factory LibraryItem.fromJson(Map<String, dynamic> jsonSerialization) {
    return LibraryItem(
      id: jsonSerialization['id'] as String,
      title: jsonSerialization['title'] as String,
      category: jsonSerialization['category'] as String,
      description: jsonSerialization['description'] as String?,
      speaker: jsonSerialization['speaker'] as String?,
      language: jsonSerialization['language'] as String,
      image: jsonSerialization['image'] as String?,
      audio: _idbqiolq.Protocol().deserialize<List<_isi4clkz.LibraryAudio>>(
        jsonSerialization['audio'],
      ),
      licence: jsonSerialization['licence'] as String,
      credit: jsonSerialization['credit'] as String,
      licenceUrl: jsonSerialization['licenceUrl'] as String?,
    );
  }

  /// The operator's stable slug: sittings, favourites and lessons done refer
  /// to it, so it never changes once offered.
  String id;

  String title;

  /// One of Enhydra's categories (`meditation`, `sleep-story`, …) or one of
  /// the operator's own ([LibraryCatalogue.categories]).
  String category;

  String? description;

  /// Who speaks it, or wrote it.
  String? speaker;

  /// Its language, as BCP 47 (`en`, `de-CH`).
  String language;

  /// Its picture's served name, if it has one.
  String? image;

  /// Its recordings, at least one (by length or voice).
  List<_isi4clkz.LibraryAudio> audio;

  /// The licence it is offered under, as the operator names it.
  String licence;

  /// Whom it is credited to, as the licence asks.
  String credit;

  /// Where the licence's text is, if the operator says.
  String? licenceUrl;

  /// Returns a shallow copy of this [LibraryItem]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LibraryItem copyWith({
    String? id,
    String? title,
    String? category,
    String? description,
    String? speaker,
    String? language,
    String? image,
    List<_isi4clkz.LibraryAudio>? audio,
    String? licence,
    String? credit,
    String? licenceUrl,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LibraryItem',
      'id': id,
      'title': title,
      'category': category,
      if (description != null) 'description': description,
      if (speaker != null) 'speaker': speaker,
      'language': language,
      if (image != null) 'image': image,
      'audio': audio.toJson(valueToJson: (v) => v.toJson()),
      'licence': licence,
      'credit': credit,
      if (licenceUrl != null) 'licenceUrl': licenceUrl,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LibraryItem',
      'id': id,
      'title': title,
      'category': category,
      if (description != null) 'description': description,
      if (speaker != null) 'speaker': speaker,
      'language': language,
      if (image != null) 'image': image,
      'audio': audio.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'licence': licence,
      'credit': credit,
      if (licenceUrl != null) 'licenceUrl': licenceUrl,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _LibraryItemImpl extends LibraryItem {
  _LibraryItemImpl({
    required String id,
    required String title,
    required String category,
    String? description,
    String? speaker,
    required String language,
    String? image,
    required List<_isi4clkz.LibraryAudio> audio,
    required String licence,
    required String credit,
    String? licenceUrl,
  }) : super._(
         id: id,
         title: title,
         category: category,
         description: description,
         speaker: speaker,
         language: language,
         image: image,
         audio: audio,
         licence: licence,
         credit: credit,
         licenceUrl: licenceUrl,
       );

  /// Returns a shallow copy of this [LibraryItem]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LibraryItem copyWith({
    String? id,
    String? title,
    String? category,
    Object? description = _Undefined,
    Object? speaker = _Undefined,
    String? language,
    Object? image = _Undefined,
    List<_isi4clkz.LibraryAudio>? audio,
    String? licence,
    String? credit,
    Object? licenceUrl = _Undefined,
  }) {
    return LibraryItem(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description is String? ? description : this.description,
      speaker: speaker is String? ? speaker : this.speaker,
      language: language ?? this.language,
      image: image is String? ? image : this.image,
      audio: audio ?? this.audio.map((e0) => e0.copyWith()).toList(),
      licence: licence ?? this.licence,
      credit: credit ?? this.credit,
      licenceUrl: licenceUrl is String? ? licenceUrl : this.licenceUrl,
    );
  }
}
