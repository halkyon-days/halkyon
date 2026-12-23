import 'package:equatable/equatable.dart';

// The instance's library as the app keeps it (ADR 0038, D16), its own since
// ADR 0080 (D3), where it had been Serverpod's generated models. The JSON is
// theirs, so a `library.json` a device kept still reads: the same keys,
// absent optional fields left out, a time in UTC as ISO 8601, and the
// `__className__` they wrote ignored.

/// The instance's library as a signed-in person's device gets it: what the
/// operator's manifest offers that passed its checks, the operator's own
/// categories, and where and how the device fetches the files. Empty where
/// the instance has no library.
final class const LibraryCatalogue({
  /// Every item served, as the manifest lists them.
  required final List<LibraryItem> items,

  /// Every course served, as the manifest lists them.
  required final List<LibraryCourse> courses,

  /// The operator's own categories, with their names; Enhydra's own are
  /// named by the app.
  required final List<LibraryCategory> categories,

  /// Where the files are: a file's URL is this, `/`, its served name, then
  /// `?access=` and [access]. Null where the instance has no web server.
  final String? filesUrl,

  /// What lets the device fetch the files until [accessUntil], signed by
  /// the server; null with no library.
  final String? access,

  /// Until when [access] holds.
  final DateTime? accessUntil,
}) with Equatable {
  factory fromJson(Map<String, dynamic> json) => LibraryCatalogue(
    items: _list(json['items'], LibraryItem.fromJson),
    courses: _list(json['courses'], LibraryCourse.fromJson),
    categories: _list(json['categories'], LibraryCategory.fromJson),
    filesUrl: json['filesUrl'] as String?,
    access: json['access'] as String?,
    accessUntil: _timeOf(json['accessUntil']),
  );

  LibraryCatalogue copyWith({
    List<LibraryItem>? items,
    List<LibraryCourse>? courses,
    List<LibraryCategory>? categories,
  }) => LibraryCatalogue(
    items: items ?? this.items,
    courses: courses ?? this.courses,
    categories: categories ?? this.categories,
    filesUrl: filesUrl,
    access: access,
    accessUntil: accessUntil,
  );

  Map<String, dynamic> toJson() => {
    'items': [for (final item in items) item.toJson()],
    'courses': [for (final course in courses) course.toJson()],
    'categories': [for (final category in categories) category.toJson()],
    'filesUrl': ?filesUrl,
    'access': ?access,
    'accessUntil': ?accessUntil?.toUtc().toIso8601String(),
  };

  @override
  List<Object?> get props => [
    items,
    courses,
    categories,
    filesUrl,
    access,
    accessUntil,
  ];
}

/// An item of the instance's library: something to listen to, in one or
/// more recordings, with what the operator says of it and the licence and
/// credit it is offered under.
final class const LibraryItem({
  /// The operator's stable slug: sittings, favourites and lessons done
  /// refer to it, so it never changes once offered.
  required final String id,
  required final String title,

  /// One of Enhydra's categories (`meditation`, `sleep-story`, …) or one of
  /// the operator's own ([LibraryCatalogue.categories]).
  required final String category,
  final String? description,

  /// Who speaks it, or wrote it.
  final String? speaker,

  /// Its language, as BCP 47 (`en`, `de-CH`).
  required final String language,

  /// Its picture's served name, if it has one.
  final String? image,

  /// Its recordings, at least one (by length or voice).
  required final List<LibraryAudio> audio,

  /// The licence it is offered under, as the operator names it.
  required final String licence,

  /// Whom it is credited to, as the licence asks.
  required final String credit,

  /// Where the licence's text is, if the operator says.
  final String? licenceUrl,
}) with Equatable {
  factory fromJson(Map<String, dynamic> json) => LibraryItem(
    id: json['id'] as String,
    title: json['title'] as String,
    category: json['category'] as String,
    description: json['description'] as String?,
    speaker: json['speaker'] as String?,
    language: json['language'] as String,
    image: json['image'] as String?,
    audio: _list(json['audio'], LibraryAudio.fromJson),
    licence: json['licence'] as String,
    credit: json['credit'] as String,
    licenceUrl: json['licenceUrl'] as String?,
  );

  LibraryItem copyWith({String? id, String? title, String? language}) =>
      LibraryItem(
        id: id ?? this.id,
        title: title ?? this.title,
        category: category,
        description: description,
        speaker: speaker,
        language: language ?? this.language,
        image: image,
        audio: audio,
        licence: licence,
        credit: credit,
        licenceUrl: licenceUrl,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'category': category,
    'description': ?description,
    'speaker': ?speaker,
    'language': language,
    'image': ?image,
    'audio': [for (final one in audio) one.toJson()],
    'licence': licence,
    'credit': credit,
    'licenceUrl': ?licenceUrl,
  };

  @override
  List<Object?> get props => [
    id,
    title,
    category,
    description,
    speaker,
    language,
    image,
    audio,
    licence,
    credit,
    licenceUrl,
  ];
}

/// One recording of a library item.
final class const LibraryAudio({
  /// Its served name: a hash of where it is in the folder, its size and
  /// when it changed, with its extension; a new file is a new name.
  required final String file,

  /// What tells it from the item's other recordings (`10 minutes`, `Anna`).
  final String? label,

  /// How long it plays, in seconds, as the manifest says.
  required final int durationSeconds,

  /// Its size, in bytes.
  required final int size,
}) with Equatable {
  factory fromJson(Map<String, dynamic> json) => LibraryAudio(
    file: json['file'] as String,
    label: json['label'] as String?,
    durationSeconds: json['durationSeconds'] as int,
    size: json['size'] as int,
  );

  Map<String, dynamic> toJson() => {
    'file': file,
    'label': ?label,
    'durationSeconds': durationSeconds,
    'size': size,
  };

  @override
  List<Object?> get props => [file, label, durationSeconds, size];
}

/// A course of the instance's library: lessons in order, each a library
/// item.
final class const LibraryCourse({
  /// The operator's stable slug, which lessons done refer to.
  required final String id,
  required final String title,
  final String? description,
  required final String category,

  /// Its language, as BCP 47.
  required final String language,

  /// Its picture's served name, if it has one.
  final String? image,
  required final List<LibraryLesson> lessons,
}) with Equatable {
  factory fromJson(Map<String, dynamic> json) => LibraryCourse(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    category: json['category'] as String,
    language: json['language'] as String,
    image: json['image'] as String?,
    lessons: _list(json['lessons'], LibraryLesson.fromJson),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': ?description,
    'category': category,
    'language': language,
    'image': ?image,
    'lessons': [for (final lesson in lessons) lesson.toJson()],
  };

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    category,
    language,
    image,
    lessons,
  ];
}

/// A lesson of a library course: the item it plays, once in the course,
/// and a title of its own where the course gives one.
final class const LibraryLesson({
  /// The item's id.
  required final String item,
  final String? title,
}) with Equatable {
  factory fromJson(Map<String, dynamic> json) => LibraryLesson(
    item: json['item'] as String,
    title: json['title'] as String?,
  );

  Map<String, dynamic> toJson() => {'item': item, 'title': ?title};

  @override
  List<Object?> get props => [item, title];
}

/// A category of the operator's own, with its names, beside Enhydra's own,
/// which the app names.
final class const LibraryCategory({
  required final String key,
  required final String english,
  required final String german,
}) with Equatable {
  factory fromJson(Map<String, dynamic> json) => LibraryCategory(
    key: json['key'] as String,
    english: json['english'] as String,
    german: json['german'] as String,
  );

  Map<String, dynamic> toJson() => {
    'key': key,
    'english': english,
    'german': german,
  };

  @override
  List<Object?> get props => [key, english, german];
}

List<T> _list<T>(Object? json, T Function(Map<String, dynamic>) read) => [
  for (final one in json! as List<Object?>) read(one! as Map<String, dynamic>),
];

/// A time as Serverpod wrote it: ISO 8601, or milliseconds since the epoch
/// in UTC.
DateTime? _timeOf(Object? json) => switch (json) {
  null => null,
  final int milliseconds => DateTime.fromMillisecondsSinceEpoch(
    milliseconds,
    isUtc: true,
  ),
  _ => DateTime.parse(json as String),
};
