import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:halkyone_enhydra_server/src/generated/protocol.dart';
import 'package:yaml/yaml.dart';

// The operator's library (ADR 0038, D16): a folder of recordings, pictures
// and one manifest, `library.yaml`, which says what each is, by whom and
// under which licence (`library.example.yaml` beside the pubspec, commented).
// Reading it checks everything and refuses, with the reason, what doesn't
// pass, serving the rest: an item without a licence or a credit, a file
// outside the folder, a course pointing at an item not served.

/// The manifest's name in the library's folder.
const libraryManifestName = 'library.yaml';

/// Enhydra's own categories, by their keys in manifests; the app names
/// them. Operators may add their own (`categories:`), never under these.
const libraryCategories = [
  'meditation',
  'sleep-story',
  'sound',
  'movement',
  'autogenic-training',
  'progressive-muscle-relaxation',
  'routine',
  'dream-journey',
  'knowledge',
  'morning-story',
  'other',
];

/// The recordings' extensions served, with the types the platforms' players
/// read.
const _audioExtensions = {'mp3', 'm4a', 'aac', 'ogg', 'oga', 'opus', 'flac'};

/// The pictures' extensions served.
const _imageExtensions = {'jpg', 'jpeg', 'png', 'webp'};

/// An id: the operator's slug.
final _slug = RegExp(r'^[a-z0-9][a-z0-9-]{0,63}$');

/// A language tag, as BCP 47 writes them (not every rule of it: enough to
/// keep out what isn't one).
final _language = RegExp(r'^[A-Za-z]{2,3}(-[A-Za-z0-9]{1,8})*$');

/// A length written as `m:ss` or `h:mm:ss`.
final _clock = RegExp(r'^(?:(\d+):)?(\d+):([0-5]\d)$');

/// The longest title and description, so a manifest can't grow the
/// catalogue past what a screen shows.
const _maxTitle = 200;
const _maxDescription = 4000;

/// What a folder offers (ADR 0038, D16): the items, courses and the
/// operator's categories that passed, the files they serve by their served
/// names, what was refused and why, and a fingerprint that changes with the
/// manifest and with every file it names. [broken] where the manifest
/// couldn't be read at all, which a server already serving a library takes
/// for a slip being mended rather than the library's end.
final class LibraryContents {
  const LibraryContents._({
    this.items = const [],
    this.courses = const [],
    this.categories = const [],
    this.files = const {},
    this.problems = const [],
    this.fingerprint = '',
    this.broken = false,
  });

  /// No library.
  static const none = LibraryContents._();

  final List<LibraryItem> items;
  final List<LibraryCourse> courses;
  final List<LibraryCategory> categories;

  /// Every file served, by its served name.
  final Map<String, File> files;

  /// What was refused, and why, one line each, in the manifest's order.
  final List<String> problems;

  final String fingerprint;
  final bool broken;

  /// Whether it offers nothing.
  bool get isEmpty => items.isEmpty;
}

/// Reads the library in [folder] (see the file's head); never throws.
LibraryContents readLibrary(Directory folder) {
  final manifest = File('${folder.path}/$libraryManifestName');
  if (!manifest.existsSync()) {
    return LibraryContents._(
      problems: ['no $libraryManifestName in ${folder.path}'],
    );
  }
  final Object? yaml;
  final String text;
  try {
    text = manifest.readAsStringSync();
    yaml = loadYaml(text);
  } on Object catch (error) {
    return LibraryContents._(
      problems: [
        "$libraryManifestName isn't YAML that reads: ${_firstLine(error)}",
      ],
      broken: true,
    );
  }
  if (yaml is! Map) {
    return const LibraryContents._(
      problems: ['$libraryManifestName holds no map of items'],
      broken: true,
    );
  }
  return _Reader(folder, text).read(yaml);
}

String _firstLine(Object error) => '$error'.split('\n').first;

/// A manifest's field that isn't as it should be: the item or course is
/// refused for it.
final class _Refused implements Exception {
  const _Refused(this.reason);

  final String reason;
}

final class _Reader {
  _Reader(this.folder, this.text);

  final Directory folder;
  final String text;
  final problems = <String>[];
  final files = <String, File>{};

  /// The files of the item or course being read, kept once it passes.
  final pending = <String, File>{};
  late final String _root = folder.resolveSymbolicLinksSync();

  LibraryContents read(Map<Object?, Object?> yaml) {
    final categories = <LibraryCategory>[];
    for (final (index, entry) in _list(yaml['categories']).indexed) {
      try {
        final map = _map(entry, 'a category');
        final key = _text(map, 'key');
        if (!_slug.hasMatch(key)) {
          throw const _Refused('its key is no slug (a-z, 0-9, -)');
        }
        if (libraryCategories.contains(key) ||
            categories.any((category) => category.key == key)) {
          throw _Refused('`$key` is taken');
        }
        categories.add(
          LibraryCategory(
            key: key,
            english: _text(map, 'english', max: _maxTitle),
            german: _text(map, 'german', max: _maxTitle),
          ),
        );
      } on _Refused catch (refused) {
        problems.add('category ${index + 1}: refused, ${refused.reason}');
      }
    }
    final known = {...libraryCategories, for (final c in categories) c.key};

    final items = <LibraryItem>[];
    for (final (index, entry) in _list(yaml['items']).indexed) {
      final id = entry is Map ? '${entry['id']}' : '${index + 1}';
      try {
        pending.clear();
        final item = _item(_map(entry, 'an item'), known);
        if (items.any((kept) => kept.id == item.id)) {
          throw const _Refused('its id is taken by an item before');
        }
        items.add(item);
        files.addAll(pending);
      } on _Refused catch (refused) {
        problems.add('item `$id`: refused, ${refused.reason}');
      }
    }
    final served = {for (final item in items) item.id};

    final courses = <LibraryCourse>[];
    for (final (index, entry) in _list(yaml['courses']).indexed) {
      final id = entry is Map ? '${entry['id']}' : '${index + 1}';
      try {
        pending.clear();
        final course = _course(_map(entry, 'a course'), known, served);
        if (courses.any((kept) => kept.id == course.id)) {
          throw const _Refused('its id is taken by a course before');
        }
        courses.add(course);
        files.addAll(pending);
      } on _Refused catch (refused) {
        problems.add('course `$id`: refused, ${refused.reason}');
      }
    }

    final names = files.keys.toList()..sort();
    return LibraryContents._(
      items: items,
      courses: courses,
      categories: categories,
      files: Map.unmodifiable(files),
      problems: problems,
      fingerprint: sha256
          .convert(utf8.encode('$text\n${names.join('\n')}'))
          .toString(),
    );
  }

  LibraryItem _item(Map<Object?, Object?> map, Set<String> categories) {
    final id = _id(map);
    final licence = _optional(map, 'licence') ?? '';
    if (licence.isEmpty) {
      throw const _Refused('it names no licence');
    }
    final credit = _optional(map, 'credit') ?? '';
    if (credit.isEmpty) {
      throw const _Refused('it names no credit');
    }
    final category = _category(map, categories);
    final language = _languageOf(map);
    final recordings = _list(map['audio']);
    if (recordings.isEmpty) {
      throw const _Refused('it has no recording (`audio:`)');
    }
    return LibraryItem(
      id: id,
      title: _text(map, 'title', max: _maxTitle),
      category: category,
      description: _optional(map, 'description', max: _maxDescription),
      speaker: _optional(map, 'speaker', max: _maxTitle),
      language: language,
      image: _file(map, 'image', _imageExtensions, 'a picture'),
      audio: [
        for (final recording in recordings)
          _audio(_map(recording, 'a recording')),
      ],
      licence: licence,
      credit: credit,
      licenceUrl: _optional(map, 'licence-url', max: _maxTitle),
    );
  }

  LibraryAudio _audio(Map<Object?, Object?> map) {
    final file = _file(map, 'file', _audioExtensions, 'a sound')!;
    return LibraryAudio(
      file: file,
      label: _optional(map, 'label', max: _maxTitle),
      durationSeconds: _duration(map['duration']),
      size: pending[file]!.lengthSync(),
    );
  }

  LibraryCourse _course(
    Map<Object?, Object?> map,
    Set<String> categories,
    Set<String> items,
  ) {
    final id = _id(map);
    final lessons = <LibraryLesson>[];
    for (final entry in _list(map['lessons'])) {
      final lesson = _map(entry, 'a lesson');
      final item = _text(lesson, 'item');
      if (!items.contains(item)) {
        throw _Refused('its lesson `$item` is no item served');
      }
      if (lessons.any((kept) => kept.item == item)) {
        throw _Refused('`$item` is in it twice');
      }
      lessons.add(
        LibraryLesson(
          item: item,
          title: _optional(lesson, 'title', max: _maxTitle),
        ),
      );
    }
    if (lessons.isEmpty) {
      throw const _Refused('it has no lesson');
    }
    return LibraryCourse(
      id: id,
      title: _text(map, 'title', max: _maxTitle),
      description: _optional(map, 'description', max: _maxDescription),
      category: _category(map, categories),
      language: _languageOf(map),
      image: _file(map, 'image', _imageExtensions, 'a picture'),
      lessons: lessons,
    );
  }

  String _id(Map<Object?, Object?> map) {
    final id = _text(map, 'id');
    if (!_slug.hasMatch(id)) {
      throw const _Refused('its id is no slug (a-z, 0-9, -, up to 64)');
    }
    return id;
  }

  String _category(Map<Object?, Object?> map, Set<String> known) {
    final category = _text(map, 'category');
    if (!known.contains(category)) {
      throw _Refused('its category `$category` is none known');
    }
    return category;
  }

  String _languageOf(Map<Object?, Object?> map) {
    final language = _text(map, 'language');
    if (!_language.hasMatch(language)) {
      throw _Refused('its language `$language` is no BCP 47 tag');
    }
    return language;
  }

  /// The file [map]'s [field] names, inside the folder, of one of
  /// [extensions], by its served name; null where it names none.
  String? _file(
    Map<Object?, Object?> map,
    String field,
    Set<String> extensions,
    String what,
  ) {
    final path = _optional(map, field);
    if (path == null) {
      return null;
    }
    // C:\… on Windows too
    final absolute = File(path).isAbsolute;
    final file = File(absolute ? path : '${folder.path}/$path');
    if (!file.existsSync()) {
      // A link to outside still exists; a path that doesn't is either.
      if (absolute || path.split('/').contains('..')) {
        throw _Refused('`$path` is outside the library');
      }
      throw _Refused('there is no file `$path`');
    }
    final resolved = file.resolveSymbolicLinksSync();
    // resolved as the system writes paths, with a backslash on Windows
    final separator = Platform.pathSeparator;
    if (!resolved.startsWith('$_root$separator')) {
      throw _Refused('`$path` is outside the library');
    }
    final extension = resolved.contains('.')
        ? resolved.split('.').last.toLowerCase()
        : '';
    if (!extensions.contains(extension)) {
      throw _Refused('`$path` is not $what (${extensions.join(', ')})');
    }
    final stat = File(resolved).statSync();
    // with / everywhere, so a file is served by the same name on every system
    final relative = resolved
        .substring(_root.length + 1)
        .replaceAll(separator, '/');
    final name =
        '${sha256.convert(utf8.encode('$relative|${stat.size}|${stat.modified.microsecondsSinceEpoch}')).toString().substring(0, 24)}'
        '.$extension';
    pending[name] = File(resolved);
    return name;
  }

  int _duration(Object? value) {
    final seconds = switch (value) {
      final int seconds => seconds,
      final String text => switch (_clock.firstMatch(text.trim())) {
        final match? =>
          int.parse(match.group(1) ?? '0') * 3600 +
              int.parse(match.group(2)!) * 60 +
              int.parse(match.group(3)!),
        null => null,
      },
      _ => null,
    };
    if (seconds == null || seconds <= 0) {
      throw const _Refused(
        'a recording has no duration (seconds, or `m:ss`)',
      );
    }
    return seconds;
  }

  Map<Object?, Object?> _map(Object? value, String what) => switch (value) {
    final Map<Object?, Object?> map => map,
    _ => throw _Refused('it is not $what'),
  };

  List<Object?> _list(Object? value) => switch (value) {
    final List<Object?> list => list,
    _ => const [],
  };

  String _text(Map<Object?, Object?> map, String field, {int max = 64}) {
    final text = _optional(map, field, max: max);
    if (text == null || text.isEmpty) {
      throw _Refused('it has no $field');
    }
    return text;
  }

  String? _optional(
    Map<Object?, Object?> map,
    String field, {
    int max = 1024,
  }) {
    final value = map[field];
    if (value == null) {
      return null;
    }
    if (value is Map || value is List) {
      throw _Refused('its $field is no text');
    }
    final text = '$value'.trim();
    if (text.length > max) {
      throw _Refused('its $field is longer than $max characters');
    }
    return text;
  }
}
