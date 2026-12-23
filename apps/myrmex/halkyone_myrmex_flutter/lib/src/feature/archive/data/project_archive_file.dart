import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/model/project_archive.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/comment_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/data/label_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_payload.dart';

/// What an archive's `myrmex.json` names itself.
const projectArchiveFormat = 'myrmex.project';

/// The version of the archive this app writes and reads (ADR 0052, D17).
/// Each row in it is its synced payload's JSON, which names its own
/// schema, so a row changing its schema needs no new version here.
const projectArchiveVersion = 1;

/// The file holding everything but the attachments' files.
const _index = 'myrmex.json';

/// Where an attachment's file is, by its SHA-256.
String _filePath(String sha256) => 'files/$sha256';

/// [archive] as a `.zip` (ADR 0052, D17): `myrmex.json`, each row as its
/// synced payload's JSON under its ID, and each attachment's file, opened,
/// at `files/<sha256>`, stored as it is (files are mostly compressed
/// already).
Uint8List zipProjectArchive(ProjectArchive archive) =>
    ZipEncoder().encodeBytes(Archive().._add(archive, ''));

/// What a file of everything's `myrmex-all.json` names itself.
const projectsArchiveFormat = 'myrmex.all';

/// The version of the file of everything this app writes and reads.
const projectsArchiveVersion = 1;

/// The file naming the folders of a file of everything.
const _allIndex = 'myrmex-all.json';

/// The folder of the Inbox's archive in a file of everything.
const _inboxFolder = 'inbox';

/// [projects] and the [inbox] as one `.zip` (ADR 0055, D11): each laid out
/// as its own archive in a folder of its own (`001/`, `002/`, …, and
/// `inbox/`), and `myrmex-all.json` naming them, so that each folder could
/// be zipped and imported alone too.
Uint8List zipProjectArchives(
  List<ProjectArchive> projects, {
  ProjectArchive? inbox,
}) {
  final folders = [
    for (var i = 1; i <= projects.length; i++) i.toString().padLeft(3, '0'),
  ];
  final zip = Archive()
    ..add(
      ArchiveFile.bytes(
        _allIndex,
        utf8.encode(
          const JsonEncoder.withIndent('  ').convert({
            'format': projectsArchiveFormat,
            'version': projectsArchiveVersion,
            'projects': folders,
            'inbox': ?(inbox == null ? null : _inboxFolder),
          }),
        ),
      ),
    );
  for (final (i, archive) in projects.indexed) {
    zip._add(archive, '${folders[i]}/');
  }
  if (inbox != null) {
    zip._add(inbox, '$_inboxFolder/');
  }
  return ZipEncoder().encodeBytes(zip);
}

extension on Archive {
  /// Adds [archive]'s files, each under [prefix].
  void _add(ProjectArchive archive, String prefix) {
    for (final (path, bytes, compress) in _entries(archive)) {
      add(
        ArchiveFile.bytes('$prefix$path', bytes)
          ..compression = compress ? null : CompressionType.none,
      );
    }
  }
}

/// The files of [archive], by their paths: whether each is compressed.
List<(String, Uint8List, bool)> _entries(ProjectArchive archive) {
  Map<String, Object?> row(String id, ByteData payload) => {
    'id': id,
    'payload': jsonDecode(utf8.decode(Uint8List.sublistView(payload))),
  };
  final index = {
    'format': projectArchiveFormat,
    'version': projectArchiveVersion,
    'top': archive.topId,
    'projects': [
      for (final (:id, :content) in archive.projects)
        row(id, encodeProject(content)),
    ],
    'sections': [
      for (final (:id, :content) in archive.sections)
        row(id, encodeSection(content)),
    ],
    'tasks': [
      for (final (:id, :content) in archive.tasks) row(id, encodeTask(content)),
    ],
    'comments': [
      for (final (:id, :content) in archive.comments)
        row(id, encodeComment(content)),
    ],
    'attachments': [
      for (final (:id, :content) in archive.attachments)
        row(id, encodeAttachment(content)),
    ],
    'labels': [
      for (final (:id, :content) in archive.labels)
        row(id, encodeLabel(content)),
    ],
  };
  return [
    (
      _index,
      Uint8List.fromList(
        utf8.encode(const JsonEncoder.withIndent('  ').convert(index)),
      ),
      true,
    ),
    // Files are mostly compressed already.
    for (final MapEntry(:key, :value) in archive.files.entries)
      (_filePath(key), value, false),
  ];
}

/// The archive [bytes] hold, read whole; throws [ArchiveRefused] where it
/// isn't one, doesn't read here in every part, or lacks a file.
ProjectArchive readProjectArchive(Uint8List bytes) =>
    _readArchive(_unzip(bytes));

/// The archives [bytes] hold (ADR 0055, D11): a file of everything's
/// projects and Inbox, or a project's archive alone; read whole, throwing
/// [ArchiveRefused] where any part of it doesn't read here.
({List<ProjectArchive> projects, ProjectArchive? inbox}) readProjectArchives(
  Uint8List bytes,
) {
  final contents = _unzip(bytes);
  final head = contents[_allIndex];
  if (head == null) {
    return (projects: [_readArchive(contents)], inbox: null);
  }
  final Object? index;
  try {
    index = jsonDecode(utf8.decode(head));
  } on Object {
    throw const ArchiveRefused(ArchiveRefusal.unreadable);
  }
  ProjectArchive folder(Object? name) => switch (name) {
    final String name when name.isNotEmpty && !name.contains('/') =>
      _readArchive({
        for (final MapEntry(:key, :value) in contents.entries)
          if (key.startsWith('$name/')) key.substring(name.length + 1): value,
      }),
    _ => throw const ArchiveRefused(ArchiveRefusal.unreadable),
  };
  return switch (index) {
    {'format': projectsArchiveFormat, 'version': final int version}
        when version > projectsArchiveVersion =>
      throw const ArchiveRefused(ArchiveRefusal.unreadable),
    {
      'format': projectsArchiveFormat,
      'version': int(),
      'projects': final List<Object?> folders,
    } =>
      (
        projects: [for (final name in folders) folder(name)],
        inbox: switch (index['inbox']) {
          null => null,
          final name => folder(name),
        },
      ),
    _ => throw const ArchiveRefused(ArchiveRefusal.notAnArchive),
  };
}

/// The files of the `.zip` in [bytes] by their paths; throws
/// [ArchiveRefused] for a file that isn't one.
Map<String, Uint8List> _unzip(Uint8List bytes) {
  try {
    return {
      for (final file in ZipDecoder().decodeBytes(bytes).files)
        if (file.isFile) file.name: file.content,
    };
  } on Object {
    throw const ArchiveRefused(ArchiveRefusal.notAnArchive);
  }
}

/// The archive of [contents], its files by their paths.
ProjectArchive _readArchive(Map<String, Uint8List> contents) {
  final Map<String, Object?> index;
  try {
    final file = contents[_index];
    if (file == null) {
      throw const ArchiveRefused(ArchiveRefusal.notAnArchive);
    }
    index = jsonDecode(utf8.decode(file)) as Map<String, Object?>;
  } on ArchiveRefused {
    rethrow;
  } on Object {
    throw const ArchiveRefused(ArchiveRefusal.notAnArchive);
  }
  if (index['format'] != projectArchiveFormat) {
    throw const ArchiveRefused(ArchiveRefusal.notAnArchive);
  }
  if (index['version'] case final int version
      when version > projectArchiveVersion) {
    throw const ArchiveRefused(ArchiveRefusal.unreadable);
  }

  List<Archived<T>> rows<T>(String key, T? Function(ByteData) decode) {
    final read = <Archived<T>>[];
    for (final row in index[key] as List<Object?>? ?? const []) {
      final (id, payload) = switch (row) {
        {'id': final String id, 'payload': final Map<String, Object?> json} => (
          id,
          json,
        ),
        _ => throw const ArchiveRefused(ArchiveRefusal.unreadable),
      };
      final content = decode(
        ByteData.sublistView(
          Uint8List.fromList(utf8.encode(jsonEncode(payload))),
        ),
      );
      if (content == null) {
        throw const ArchiveRefused(ArchiveRefusal.unreadable);
      }
      read.add((id: id, content: content));
    }
    return read;
  }

  try {
    final archive = ProjectArchive(
      topId: index['top']! as String,
      projects: rows('projects', decodeProject),
      sections: rows('sections', decodeSection),
      tasks: rows('tasks', decodeTask),
      comments: rows('comments', decodeComment),
      attachments: rows('attachments', decodeAttachment),
      labels: rows('labels', decodeLabel),
      files: _files(contents),
    );
    if (!archive.projects.any((project) => project.id == archive.topId)) {
      throw const ArchiveRefused(ArchiveRefusal.unreadable);
    }
    for (final (id: _, :content) in archive.attachments) {
      if (archive.files[content.sha256] == null) {
        throw const ArchiveRefused(ArchiveRefusal.fileMissing);
      }
    }
    return archive;
  } on ArchiveRefused {
    rethrow;
  } on Object {
    throw const ArchiveRefused(ArchiveRefusal.unreadable);
  }
}

/// The files of [contents] under `files/`, by their SHA-256, each only
/// where its bytes hash to its name.
Map<String, Uint8List> _files(Map<String, Uint8List> contents) => {
  for (final MapEntry(key: name, value: bytes) in contents.entries)
    if (name.startsWith('files/'))
      if (name.substring('files/'.length) case final hash
          when sha256.convert(bytes).toString() == hash)
        hash: bytes,
};
