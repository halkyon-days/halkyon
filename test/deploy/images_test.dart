import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../../tool/src/images.dart';
import '../../tool/src/passkey_page.dart';

// The images CI's checks never build: the deploy does, on the server, and
// a package missing from one failed it there (26 Oct 2026, `halkyone_core`
// kept out by `.dockerignore`, `halkyone_llm` never copied). Their list is
// `dartImages`, whose resolution tool/check.dart replays.

/// The sidecars' images, which copy single files of the repository's: kept
/// out of the build's context, they failed it (29 Oct 2026, Train's running
/// profile, `apps/taygete/` left out whole).
const _sidecars = [
  'apps/taygete/sidecars/maps/Dockerfile',
  'apps/taygete/sidecars/routing/Dockerfile',
  'instance/images/places/Dockerfile',
];

/// The packages [package] takes by path, and theirs, with itself: pub
/// resolves every workspace member's dev dependencies too, so an image
/// needs those as well.
Set<String> _needed(String package) {
  final needed = <String>{};
  final waiting = [package];
  while (waiting.isNotEmpty) {
    final each = waiting.removeLast();
    if (!needed.add(each)) {
      continue;
    }
    final pubspec =
        loadYaml(File('$each/pubspec.yaml').readAsStringSync()) as YamlMap;
    for (final section in ['dependencies', 'dev_dependencies']) {
      final dependencies = pubspec[section] as YamlMap? ?? YamlMap();
      for (final dependency in dependencies.values) {
        if (dependency case {'path': final String path}) {
          // repository paths, with / wherever the tests run
          waiting.add(p.posix.normalize(p.posix.join(each, path)));
        }
      }
    }
  }
  return needed;
}

/// The folders the image's build stage copies in as they are named.
Set<String> _copied(String dockerfile) => {
  for (final match in RegExp(
    r'^COPY ((?:apps|packages)/\S+) \1$',
    multiLine: true,
  ).allMatches(dockerfile))
    match[1]!,
};

/// The members `tool/workspace_only.sh` keeps in the image's workspace.
List<String> _members(String dockerfile) => RegExp(
  r'^RUN sh tool/workspace_only\.sh (.+)$',
  multiLine: true,
).firstMatch(dockerfile)![1]!.split(' ');

/// The copies in `third_party/` the root's own dependencies are overridden with:
/// pub resolves the root's in every image, whatever the image builds.
Set<String> _rootCopies() {
  final pubspec = loadYaml(File('pubspec.yaml').readAsStringSync()) as YamlMap;
  final overrides = pubspec['dependency_overrides'] as YamlMap;
  return {
    for (final section in ['dependencies', 'dev_dependencies'])
      for (final name in (pubspec[section] as YamlMap? ?? YamlMap()).keys)
        if (overrides[name] case {'path': final String path}
            when path.startsWith('third_party/'))
          path,
  };
}

/// The lines of `.dockerignore` that name a folder, without the slash.
Set<String> _ignored() => {
  for (final line in File('.dockerignore').readAsLinesSync())
    if (line.trim() case final folder
        when folder.isNotEmpty && !folder.startsWith('#'))
      folder.replaceFirst(RegExp(r'/$'), ''),
};

void main() {
  for (final path in dartImages) {
    group(path, () {
      final dockerfile = File(path).readAsStringSync();
      final package = _members(dockerfile).first;

      // The servers serve the passkey page beside their API (ADR 0077, D11).
      final page = path.contains('_server/')
          ? _needed('packages/halkyone_passkey_page')
          : const <String>{};

      test('builds the package it lies in', () {
        expect(package, p.dirname(path));
      });

      if (page.isNotEmpty) {
        test("compiles the passkey page's script as tool/passkey_page.dart "
            'does, into the folder the server serves it from', () {
          final script = '$package/web/passkey/page.js';
          expect(passkeyPageHostScripts, contains(script));
          expect(
            dockerfile,
            contains(
              '\nRUN dart ${passkeyPageCompile.join(' ').replaceFirst(passkeyPageScript, script)}\n',
            ),
          );
          expect(
            dockerfile,
            contains('\nCOPY --from=build /app/$script web/passkey/page.js\n'),
          );
        });
      }

      test('copies every package the build resolves, and keeps each in the '
          'workspace', () {
        final needed = _needed(package).union(page);
        expect(_copied(dockerfile), needed);
        expect(_members(dockerfile).toSet(), needed);
      });

      // 2 Dec 2026: without connectrpc's copy the image took its release from
      // pub.dev, where the lock names the copy, and the checks' replay, offline,
      // failed on every machine whose cache had no such release.
      test(
        "copies the patched copies the root's own dependencies are "
        'overridden with, so tool/workspace_only.sh keeps their overrides',
        () {
          final copies = _rootCopies();
          final ignored = _ignored();
          for (final copy in copies) {
            expect(dockerfile, contains('\nCOPY $copy $copy\n'));
            expect(
              ignored.where(
                (folder) => copy == folder || p.isWithin(folder, copy),
              ),
              isEmpty,
              reason: '.dockerignore leaves $copy out',
            );
          }
        },
      );

      test("keeps none of them out of the build's context", () {
        final ignored = _ignored();
        for (final each in _needed(package).union(page)) {
          expect(
            ignored.where(
              (folder) => each == folder || p.isWithin(folder, each),
            ),
            isEmpty,
            reason: '.dockerignore leaves $each out',
          );
        }
      });
    });
  }

  for (final path in _sidecars) {
    test("$path copies files that are in the build's context", () {
      final ignored = _ignored();
      final sources = [
        for (final match in RegExp(
          r'^COPY (?:--\S+ )*(\S+) \S+$',
          multiLine: true,
        ).allMatches(File(path).readAsStringSync()))
          match[1]!,
      ];
      expect(sources, isNotEmpty);
      for (final source in sources) {
        expect(File(source).existsSync(), isTrue, reason: source);
        expect(
          ignored.where(
            (folder) => source == folder || p.isWithin(folder, source),
          ),
          isEmpty,
          reason: '.dockerignore leaves $source out',
        );
      }
    });
  }
}
