import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:serverpod/serverpod.dart';

/// The folder holding every published studyset's repository: the server's
/// `repositories` folder, or the one `REPOSITORIES_DIR` names (the
/// deployment's volume).
Directory get repositoriesFolder => _repositoriesFolder ??= Directory(
  Platform.environment['REPOSITORIES_DIR'] ?? 'repositories',
);

/// Makes [folder] the one holding the repositories, for tests; null goes
/// back to the environment's.
set repositoriesFolder(Directory? folder) => _repositoriesFolder = folder;

Directory? _repositoriesFolder;

/// The repository of the published studyset [publicId].
ReleaseRepository repositoryOf(UuidValue publicId) => ReleaseRepository(
  Directory('${repositoriesFolder.path}/${publicId.uuid}.git'),
);

/// A file of a release, read when it is written: a stored file is only in
/// memory while it is.
typedef ReleaseFile = Future<Uint8List> Function();

/// Who a commit or tag names.
typedef GitIdentity = ({String name, String email});

/// A release as git recorded it: its commit, the commit's tree, and the
/// commit `main` pointed to before (null for the first).
typedef GitRelease = ({String commit, String tree, String? previous});

/// A published studyset's releases (ADR 0005, rule 3): a bare git
/// repository, worked on through the `git` command alone. Each release is a
/// commit on `main` holding the release's files and nothing else, and the
/// annotated tag `v<version>` on it.
///
/// Git runs apart from whatever the machine configures (no system or user
/// configuration, no prompts), so the same files make the same tree
/// anywhere, and nothing signs or rewrites a commit. One release at a time
/// per repository: the caller sees to that.
final class ReleaseRepository {
  ReleaseRepository(Directory directory) : directory = directory.absolute;

  final Directory directory;

  /// The highest version tagged; 0 for none, or no repository yet.
  Future<int> latestVersion() async {
    if (!directory.existsSync()) {
      return 0;
    }
    final tags = await _git(['tag', '--list', 'v*']);
    return tags
        .split('\n')
        .map((tag) => int.tryParse(tag.trim().replaceFirst('v', '')) ?? 0)
        .fold<int>(
          0,
          (highest, version) => version > highest ? version : highest,
        );
  }

  /// Records [files] (by path) as release [version], [message] its commit's
  /// and its tag's message, made at [at]; null, recording nothing, when
  /// they are the latest release's files exactly. Creates the repository
  /// at the first.
  Future<GitRelease?> release({
    required Map<String, ReleaseFile> files,
    required int version,
    required String message,
    required GitIdentity author,
    required GitIdentity committer,
    required DateTime at,
  }) async {
    if (!directory.existsSync()) {
      await directory.create(recursive: true);
      await _git(['init', '--bare', '--quiet', '--initial-branch=main']);
      // Nothing is ever removed: a release stays, and a backup that reads
      // the refs before the objects finds every object they name.
      await _git(['config', 'gc.auto', '0']);
    }
    final work = await Directory.systemTemp.createTemp('release-');
    try {
      // A work tree holding the release's files alone, and an index of its
      // own: git's tree is then exactly them, whatever came before.
      final tree = Directory('${work.path}/tree');
      for (final MapEntry(key: path, value: read) in files.entries) {
        final file = File('${tree.path}/$path');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(await read());
      }
      final inWorkTree = {
        'GIT_WORK_TREE': tree.path,
        'GIT_INDEX_FILE': '${work.path}/index',
      };
      await _git(
        ['add', '--all', '--force', '.'],
        environment: inWorkTree,
        workingDirectory: tree.path,
      );
      final treeHash = await _git(['write-tree'], environment: inWorkTree);
      final previous = await _maybe([
        'rev-parse',
        '--verify',
        'refs/heads/main',
      ]);
      if (previous != null &&
          await _git(['rev-parse', '$previous^{tree}']) == treeHash) {
        return null;
      }

      final date = '${at.toUtc().millisecondsSinceEpoch ~/ 1000} +0000';
      final identities = {
        'GIT_AUTHOR_NAME': _plain(author.name),
        'GIT_AUTHOR_EMAIL': _plain(author.email),
        'GIT_AUTHOR_DATE': date,
        'GIT_COMMITTER_NAME': _plain(committer.name),
        'GIT_COMMITTER_EMAIL': _plain(committer.email),
        'GIT_COMMITTER_DATE': date,
      };
      final commit = await _git([
        'commit-tree',
        treeHash,
        if (previous != null) ...['-p', previous],
        '-m',
        message,
      ], environment: identities);
      // Moves `main` only from where it was: an empty old value means it
      // must not exist yet.
      await _git(['update-ref', 'refs/heads/main', commit, previous ?? '']);
      // The tagger is the committer.
      await _git([
        'tag',
        '--annotate',
        '--message',
        message,
        'v$version',
        commit,
      ], environment: identities);
      return (commit: commit, tree: treeHash, previous: previous);
    } finally {
      await work.delete(recursive: true);
    }
  }

  /// The paths of release [version]'s files, without reading them; none
  /// for a release that doesn't exist.
  Future<List<String>> paths(int version) async {
    final listing = await _maybe([
      'ls-tree',
      '-r',
      '-z',
      '--name-only',
      'v$version',
    ]);
    return [
      for (final path in (listing ?? '').split('\x00'))
        if (path.isNotEmpty) path,
    ];
  }

  /// Release [version]'s files of JSON (every file but those under
  /// `files/`), by path; read through one `git cat-file` for all.
  Future<Map<String, String>> readJson(int version) async =>
      (await readJsonPart(version)).items;

  /// [count] of release [version]'s files of JSON from the [start]th, in
  /// the order of their paths, every one from there without [count]; and
  /// how many it holds in all.
  Future<({Map<String, String> items, int total})> readJsonPart(
    int version, {
    int start = 0,
    int? count,
  }) async {
    final listing = await _git(['ls-tree', '-r', '-z', 'v$version']);
    final all = <({String path, String object})>[];
    for (final entry in listing.split('\x00')) {
      // `<mode> blob <object>\t<path>`
      final tab = entry.indexOf('\t');
      if (tab < 0) {
        continue;
      }
      final path = entry.substring(tab + 1);
      if (!path.startsWith('files/')) {
        all.add((path: path, object: entry.substring(0, tab).split(' ')[2]));
      }
    }
    final objects = all.skip(start).take(count ?? all.length).toList();
    final process = await Process.start(
      'git',
      ['cat-file', '--batch'],
      workingDirectory: directory.path,
      includeParentEnvironment: false,
      environment: _environment(const {}),
    );
    // Read while the names are still being written: git answers each name
    // as it reads it, and once its answers fill the pipe it reads no more
    // names, so writing them all first waited for ever on a large release.
    final reading = (
      process.stdout.fold(
        BytesBuilder(copy: false),
        (all, chunk) => all..add(chunk),
      ),
      process.stderr.drain<void>(),
      process.exitCode,
    ).wait;
    process.stdin.write(objects.map((each) => '${each.object}\n').join());
    await process.stdin.close();
    final (output, _, exitCode) = await reading;
    if (exitCode != 0) {
      throw ProcessException('git', ['cat-file', '--batch'], '', exitCode);
    }
    // Each object: `<object> <type> <size>\n`, its bytes, `\n`.
    final bytes = output.takeBytes();
    final files = <String, String>{};
    var at = 0;
    for (final (:path, object: _) in objects) {
      final header = bytes.indexOf(0x0a, at);
      final size = int.parse(
        utf8.decode(bytes.sublist(at, header)).split(' ')[2],
      );
      files[path] = utf8.decode(bytes.sublist(header + 1, header + 1 + size));
      at = header + 1 + size + 1;
    }
    return (items: files, total: all.length);
  }

  /// The file at [path] of release [version], as its bytes.
  Future<Uint8List> readFile(int version, String path) async {
    final result = await Process.run(
      'git',
      ['cat-file', 'blob', 'v$version:$path'],
      workingDirectory: directory.path,
      includeParentEnvironment: false,
      environment: _environment(const {}),
      stdoutEncoding: null,
    );
    if (result.exitCode != 0) {
      throw ProcessException(
        'git',
        ['cat-file', 'blob', 'v$version:$path'],
        '${result.stderr}'.trim(),
        result.exitCode,
      );
    }
    return Uint8List.fromList(result.stdout as List<int>);
  }

  /// Deletes the repository with every release in it.
  Future<void> delete() async {
    if (directory.existsSync()) {
      await directory.delete(recursive: true);
    }
  }

  /// Takes back [release], tagged [version], when recording it elsewhere
  /// failed: the tag goes and `main` points where it did, or the repository
  /// goes when it was its first.
  Future<void> undo(GitRelease release, int version) async {
    if (release.previous case final previous?) {
      await _git(['tag', '--delete', 'v$version']);
      await _git(['update-ref', 'refs/heads/main', previous, release.commit]);
    } else {
      await directory.delete(recursive: true);
    }
  }

  /// Runs git on the repository with [arguments] and returns what it
  /// printed, trimmed; throws [ProcessException] when it fails.
  Future<String> _git(
    List<String> arguments, {
    Map<String, String> environment = const {},
    String? workingDirectory,
  }) async {
    final result = await Process.run(
      'git',
      arguments,
      workingDirectory: workingDirectory ?? directory.path,
      includeParentEnvironment: false,
      environment: _environment(environment),
    );
    if (result.exitCode != 0) {
      throw ProcessException(
        'git',
        arguments,
        '${result.stderr}'.trim(),
        result.exitCode,
      );
    }
    return '${result.stdout}'.trim();
  }

  /// Git's environment: the repository, and nothing of the machine's
  /// configuration; [extra] on top.
  Map<String, String> _environment(Map<String, String> extra) => {
    'PATH': Platform.environment['PATH'] ?? '/usr/bin:/bin',
    'GIT_DIR': directory.path,
    'GIT_CONFIG_NOSYSTEM': '1',
    'GIT_CONFIG_GLOBAL': '/dev/null',
    'GIT_TERMINAL_PROMPT': '0',
    'LC_ALL': 'C',
    ...extra,
  };

  /// [_git], null when it fails (a ref that doesn't exist).
  Future<String?> _maybe(List<String> arguments) async {
    try {
      return await _git(arguments);
    } on ProcessException {
      return null;
    }
  }
}

/// [text] as git takes a name or address: without the angle brackets and
/// line breaks that would end it early.
String _plain(String text) => text.replaceAll(RegExp(r'[<>\n\r]'), '').trim();
