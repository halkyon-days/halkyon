/// What `tool/check.dart` checks, as pure functions its tests reach.
library;

import 'package:yaml/yaml.dart';

/// Code generators' output, which is never formatted by hand: Serverpod's
/// client packages from top to bottom (but for [_written]), a server's
/// generated sources and test tools, and gen-l10n's localizations.
final _generated = RegExp(
  '(^|/)[a-z_]+_client/'
  '|/lib/src/generated/'
  r'|/serverpod_test_tools\.dart$'
  r'|/lib/l10n/[a-z_]*localizations[a-z_]*\.dart$',
);

/// What is written by hand in a client package: the module's SRP client
/// half and its tests (the generator writes only its `lib/src/protocol/`).
final _written = RegExp(
  r'^packages/halkyone_base_client/(lib/srp\.dart$|lib/src/srp/|test/)',
);

/// Others' plugins kept patched in the repository (`third_party/`), formatted
/// as their authors keep them.
final _others = RegExp('^third_party/');

/// Whether [path] (relative to the repository's root) is a Dart file of our
/// own, which the formatting check covers.
bool isOwnDartFile(String path) =>
    path.endsWith('.dart') &&
    !_others.hasMatch(path) &&
    (_written.hasMatch(path) || !_generated.hasMatch(path));

/// The root's files every package's resolution or analysis depends on.
const _rootFiles = {'pubspec.yaml', 'pubspec.lock', 'analysis_options.yaml'};

/// The workspace's packages that [paths] (changed files, relative to the
/// repository's root) are in, each file counted in the innermost package
/// holding it ([packages]: name to its folder, relative to the root); null
/// for every package, should a root file all of them depend on have changed.
/// Files in no package (docs, tools, deploy) touch none.
List<String>? packagesTouched(
  Iterable<String> paths,
  Map<String, String> packages,
) {
  final touched = <String>{};
  for (final path in paths) {
    if (_rootFiles.contains(path)) {
      return null;
    }
    String? innermost;
    for (final MapEntry(key: name, value: folder) in packages.entries) {
      if (path.startsWith('$folder/') &&
          (innermost == null || folder.length > packages[innermost]!.length)) {
        innermost = name;
      }
    }
    if (innermost != null) {
      touched.add(innermost);
    }
  }
  return touched.toList()..sort();
}

/// The filters handed to Melos for the tests: none for every package, or
/// the packages [touched] alone, which the check widens to those depending
/// on them first (`melos list --include-dependents`, [listedPackages]).
/// Never `--include-dependents` here: Melos adds the dependents after a
/// script's own filters, so `test:dart`'s `flutter: false` let Flutter
/// packages in (17 Nov 2026). (Melos' own `--diff` compares commits alone,
/// so a check before committing would see nothing.)
List<String> melosFilters({List<String>? touched}) => [
  if (touched != null)
    for (final name in touched) '--scope=$name',
];

/// The packages `melos list` printed, one a line.
List<String> listedPackages(String output) => [
  for (final line in output.split('\n'))
    if (RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(line.trim())) line.trim(),
];

/// The version [package] is locked at in [lock] (a `pubspec.lock`'s text),
/// or null where the lock doesn't name it.
String? lockedVersion(String lock, String package) => switch (loadYaml(lock)) {
  {'packages': final Map<Object?, Object?> packages} =>
    switch (packages[package]) {
      {'version': final String version} => version,
      _ => null,
    },
  _ => null,
};

/// The version of the Serverpod CLI that `serverpod version` reported in
/// [output], or null where it reported none.
String? serverpodCliVersion(String output) => RegExp(
  r'^Serverpod version: (\S+)$',
  multiLine: true,
).firstMatch(output)?.group(1);

/// How a file absent from the working tree shows in a [differingFiles]
/// snapshot.
const absentFile = 'absent';

/// The files whose content differs between the snapshots [before] and
/// [after], sorted. A snapshot maps each file that differs from the
/// committed one (relative to the repository's root) to a digest of its
/// content, or [absentFile]; a file it doesn't name is as committed.
List<String> differingFiles(
  Map<String, String> before,
  Map<String, String> after,
) => [
  for (final path in {...before.keys, ...after.keys})
    if (before[path] != after[path]) path,
]..sort();
