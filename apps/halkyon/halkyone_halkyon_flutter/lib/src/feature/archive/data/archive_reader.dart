import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:halkyone_halkyon_core/core/asset/data/file_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/model/import_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_file.dart';

/// Why a file isn't an archive this app can import.
enum ArchiveProblem() {
  /// Not a `.zip`, or one without `archive.json`.
  notAnArchive,

  /// An archive in a format newer than this app reads.
  newerFormat,

  /// An archive whose files aren't what its format says.
  unreadable,
}

/// A file that isn't an archive this app can import, and why.
final class const ArchiveUnreadable(final ArchiveProblem problem)
    implements Exception {
  @override
  String toString() => 'ArchiveUnreadable(${problem.name})';
}

/// Reads archives (see [ImportArchive]).
abstract interface class ArchiveReader() {
  /// The archives in [bytes] (see [readArchives]): one for a studyset's,
  /// one per top-level studyset for a library's; throws [ArchiveUnreadable]
  /// for a file that isn't one this app can import.
  Future<List<ImportArchive>> read(Uint8List bytes);

  /// As [read], of the file at [path] on the device, left there: its files
  /// are read from it one at a time as they are written, so an archive of
  /// any size is imported in little memory. Null where this reader reads
  /// none from a path (a browser's): read its bytes then.
  Future<List<ImportArchive>>? readFile(String path);
}

/// The archives in [bytes]: a studyset's archive alone, or a library's
/// (`LibraryExporter`, ADR 0055, D11), whose `library.json` names its
/// folders, each read as a studyset's archive, in its order. Throws
/// [ArchiveUnreadable] for a file that isn't one this app can import, and
/// for a library of a newer format or with a folder that isn't an archive,
/// whole: nothing of it is imported then.
List<ImportArchive> readArchives(Uint8List bytes) {
  final contents = _unzip(bytes);
  return archivesIn(
    {
      for (final MapEntry(:key, :value) in contents.entries)
        if (!isArchiveFile(key)) key: value,
    },
    (prefix) => MemoryFileSource({
      for (final MapEntry(:key, :value) in contents.entries)
        if (key.startsWith('${prefix}files/'))
          key.substring('${prefix}files/'.length): value,
    }),
  );
}

/// Whether the entry [path] of an archive is one of its files (`files/…`,
/// or a library's `<folder>/files/…`), which [archivesIn] reads through a
/// [FileSource] rather than whole.
bool isArchiveFile(String path) => RegExp('^([^/]+/)?files/').hasMatch(path);

/// The archives an archive's entries make: [entries], every one but its
/// files ([isArchiveFile]) by its path, and its files through the source
/// [filesUnder] gives for the folder an archive is in (`''` for a
/// studyset's archive, `'<folder>/'` within a library's). See
/// [readArchives].
List<ImportArchive> archivesIn(
  Map<String, Uint8List> entries,
  FileSource Function(String prefix) filesUnder,
) {
  final head = entries['library.json'];
  if (head == null) {
    return [_read(entries, filesUnder(''))];
  }
  final Object? library;
  try {
    library = jsonDecode(utf8.decode(head));
  } on Object {
    throw const ArchiveUnreadable(ArchiveProblem.unreadable);
  }
  final List<Object?> folders;
  switch (library) {
    case {'format': final int format} when format > _libraryFormat:
      throw const ArchiveUnreadable(ArchiveProblem.newerFormat);
    case {'format': int(), 'studysets': final List<Object?> named}:
      folders = named;
    default:
      throw const ArchiveUnreadable(ArchiveProblem.unreadable);
  }
  return [
    for (final folder in folders)
      if (folder is String && folder.isNotEmpty && !folder.contains('/'))
        _read({
          for (final MapEntry(:key, :value) in entries.entries)
            if (key.startsWith('$folder/'))
              key.substring(folder.length + 1): value,
        }, filesUnder('$folder/'))
      else
        throw const ArchiveUnreadable(ArchiveProblem.unreadable),
  ];
}

/// The format of a library's `library.json` this app reads, as
/// `LibraryExporter.format` writes it (not imported from there: the reader
/// runs in a browser's worker, which reaches no repository).
const _libraryFormat = 1;

/// The archive in [bytes]; throws [ArchiveUnreadable] for a file that isn't
/// one this app can import.
ImportArchive readArchive(Uint8List bytes) {
  final contents = _unzip(bytes);
  return _read(contents, MemoryFileSource(_filesOf(contents)));
}

/// The files of a studyset's archive's [contents], by their hashes.
Map<String, Uint8List> _filesOf(Map<String, Uint8List> contents) => {
  for (final MapEntry(:key, :value) in contents.entries)
    if (key.startsWith('files/')) key.substring('files/'.length): value,
};

/// The files of the `.zip` in [bytes] by their paths; throws
/// [ArchiveUnreadable] for a file that isn't one.
Map<String, Uint8List> _unzip(Uint8List bytes) {
  final Archive zip;
  try {
    zip = ZipDecoder().decodeBytes(bytes);
  } on Object {
    throw const ArchiveUnreadable(ArchiveProblem.notAnArchive);
  }
  return {
    for (final file in zip.files)
      if (file.isFile) file.name: file.content,
  };
}

/// The archive an export made of [files], read as [readArchive] reads it
/// once zipped, without zipping it: sharing a studyset moves it by export
/// and import (Halkyon's ADR 0044, D28), and packing a large one only to
/// unpack it took a while.
ImportArchive readExportedArchive(List<ExportFile> files) {
  final contents = {for (final file in files) file.path: file.bytes};
  return _read(contents, MemoryFileSource(_filesOf(contents)));
}

/// The archive of the entries [contents] holds by their paths (its files'
/// left out, or passed over), its files those of [files].
ImportArchive _read(Map<String, Uint8List> contents, FileSource files) {
  Object? json(Uint8List content) {
    try {
      return jsonDecode(utf8.decode(content));
    } on Object {
      throw const ArchiveUnreadable(ArchiveProblem.unreadable);
    }
  }

  final head = contents['archive.json'];
  if (head == null) {
    throw const ArchiveUnreadable(ArchiveProblem.notAnArchive);
  }
  final header = json(head);
  switch (header) {
    case {'format': final int format} when format > ImportArchive.format:
      throw const ArchiveUnreadable(ArchiveProblem.newerFormat);
    case {'format': int()}:
      break;
    default:
      throw const ArchiveUnreadable(ArchiveProblem.notAnArchive);
  }

  final items = <String, Map<String, Object?>>{};
  var reviews = const <ArchiveReview>[];
  for (final MapEntry(key: name, value: content) in contents.entries) {
    if (name.startsWith('files/')) {
      continue;
    } else if (name == 'reviews.json') {
      reviews = _reviews(json(content));
    } else if (name != 'archive.json' && name.endsWith('.json')) {
      if (json(content) case final Map<String, Object?> item) {
        items[name] = item;
      } else {
        throw const ArchiveUnreadable(ArchiveProblem.unreadable);
      }
    }
  }
  if (!items.containsKey('studyset.json')) {
    throw const ArchiveUnreadable(ArchiveProblem.unreadable);
  }

  // What the import of v0.17.0 leaves alone: keys of the files it reads.
  final answers = <ArchiveAnswer>[];
  final readings = <ArchiveReading>[];
  final archived = <String>{};
  final starred = <String>{};
  for (final MapEntry(key: path, value: item) in items.entries) {
    if (item['id'] is! String) {
      continue;
    }
    final id = item['id']! as String;
    final segments = path.split('/');
    if (segments.last == 'studyset.json') {
      if (item['archived'] == true) {
        archived.add(id);
      }
      if (item['starred'] == true) {
        starred.add(id);
      }
    } else if (segments.length >= 4 &&
        segments[segments.length - 2] == 'steps' &&
        segments[segments.length - 4] == 'paths') {
      answers.addAll(_answers(id, item['answers']));
    } else if (segments.length >= 2 &&
        segments[segments.length - 2] == 'pdfs') {
      readings.addAll(_readings(id, item['readings']));
    }
  }
  return ImportArchive(
    items: items,
    files: files,
    reviews: reviews,
    tags: _tags((header as Map<String, Object?>)['tags']),
    answers: answers,
    readings: readings,
    archived: archived,
    starred: starred,
  );
}

/// [text] as a time in UTC; null for anything else.
DateTime? _time(Object? text) => switch (text) {
  final String text => DateTime.tryParse(text)?.toUtc(),
  _ => null,
};

/// The tags `archive.json` lists, none without.
List<ArchiveTag> _tags(Object? json) => switch (json) {
  null => const [],
  final List<Object?> tags => [
    for (final tag in tags)
      switch (tag) {
        final Map<String, Object?> tag
            when tag['name'] is String && tag['color'] is String =>
          (
            name: tag['name']! as String,
            colorName: tag['color']! as String,
            fromJellyfin: tag['origin'] == 'jellyfin',
          ),
        _ => throw const ArchiveUnreadable(ArchiveProblem.unreadable),
      },
  ],
  _ => throw const ArchiveUnreadable(ArchiveProblem.unreadable),
};

/// The answers the step [step] lists, none without.
List<ArchiveAnswer> _answers(String step, Object? json) => switch (json) {
  null => const [],
  final List<Object?> answers => [
    for (final answer in answers)
      switch (answer) {
        final Map<String, Object?> answer
            when _time(answer['answeredAt']) != null &&
                answer['outcome'] is String &&
                (answer['answer'] is String?) =>
          (
            step: step,
            answeredAt: _time(answer['answeredAt'])!,
            outcome: answer['outcome']! as String,
            answer: answer['answer'] as String?,
          ),
        _ => throw const ArchiveUnreadable(ArchiveProblem.unreadable),
      },
  ],
  _ => throw const ArchiveUnreadable(ArchiveProblem.unreadable),
};

/// The reading log the PDF [pdf] lists, none without.
List<ArchiveReading> _readings(String pdf, Object? json) => switch (json) {
  null => const [],
  final List<Object?> readings => [
    for (final reading in readings)
      switch (reading) {
        {
          'readAt': final at,
          'kind': final String kind,
          'page': final int page,
        }
            when _time(at) != null && page >= 0 =>
          (pdf: pdf, readAt: _time(at)!, kind: kind, page: page),
        _ => throw const ArchiveUnreadable(ArchiveProblem.unreadable),
      },
  ],
  _ => throw const ArchiveUnreadable(ArchiveProblem.unreadable),
};

List<ArchiveReview> _reviews(Object? json) {
  if (json is! List) {
    throw const ArchiveUnreadable(ArchiveProblem.unreadable);
  }
  return [
    for (final review in json)
      switch (review) {
        {
          'card': final String card,
          'rating': final int rating,
          'reviewedAt': final String at,
        }
            when rating >= 1 && rating <= 4 && DateTime.tryParse(at) != null =>
          (
            card: card,
            rating: rating,
            reviewedAt: DateTime.parse(at).toUtc(),
            durationMs: switch (review['durationMs']) {
              final int ms when ms >= 0 => ms,
              _ => 0,
            },
            mode: switch (review['mode']) {
              final String mode => mode,
              _ => 'review',
            },
          ),
        _ => throw const ArchiveUnreadable(ArchiveProblem.unreadable),
      },
  ];
}
