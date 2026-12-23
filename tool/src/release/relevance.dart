/// Which changes count for an app's next version (decided 2026-10-19): only
/// commits touching it, so a Todo feature never raises Learn's version.
library;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'app_release.dart';

/// Where shared packages were before they were renamed (ADR 0045, step 3,
/// 12 Nov 2026): a commit from then counts by their names then, for every
/// app using them.
const formerSharedPaths = {
  'packages/halkyone_app': 'packages/halkyon_app',
  'packages/halkyone_base_client': 'packages/halkyon_base_client',
  'packages/halkyone_base_server': 'packages/halkyon_base_server',
  'packages/halkyone_content': 'packages/halkyon_content',
  'packages/halkyone_core': 'packages/halkyon_core',
  'packages/halkyone_editor': 'packages/halkyon_editor',
  'packages/halkyone_interop': 'packages/halkyon_interop',
  'packages/halkyone_keys': 'packages/halkyon_keys',
  'packages/halkyone_llm': 'packages/halkyon_llm',
  'packages/halkyone_ui': 'packages/halkyon_ui',
};

/// The paths, relative to the root, whose changes count for [app]: its
/// folder, every shared package its packages use by path (transitively,
/// their runtime dependencies), the workspace's pubspec and lock, its
/// release files, and where its packages and the shared ones were before
/// they moved ([AppRelease.formerPaths], [formerSharedPaths]). [rootPubspec]
/// is the root's pubspec, [pubspecs] each workspace member's by its folder.
List<String> relevantPaths(
  AppRelease app, {
  required String rootPubspec,
  required Map<String, String> pubspecs,
}) {
  final members = _workspace(rootPubspec);
  final appPackages = members.where(
    (member) => p.posix.isWithin(app.directory, member),
  );
  final used = <String>{};
  final pending = [...appPackages];
  while (pending.isNotEmpty) {
    final package = pending.removeLast();
    for (final dependency in _pathDependencies(package, pubspecs[package])) {
      if (used.add(dependency)) {
        pending.add(dependency);
      }
    }
  }
  final shared =
      used
          .where((package) => !p.posix.isWithin(app.directory, package))
          .toList()
        ..sort();
  return [
    app.directory,
    ...shared,
    'pubspec.yaml',
    'pubspec.lock',
    ...app.releaseFiles,
    ...app.formerPaths,
    for (final package in shared) ?formerSharedPaths[package],
  ];
}

/// [relevantPaths] read from the pubspecs under [root].
List<String> readRelevantPaths(AppRelease app, Directory root) {
  String read(String path) => File(p.join(root.path, path)).readAsStringSync();
  final rootPubspec = read('pubspec.yaml');
  return relevantPaths(
    app,
    rootPubspec: rootPubspec,
    pubspecs: {
      for (final member in _workspace(rootPubspec))
        member: read('$member/pubspec.yaml'),
    },
  );
}

/// Which of [paths] the changed [files] fall under: a path itself, or a file
/// inside the folder it names.
List<String> touchedPaths(Iterable<String> files, List<String> paths) => [
  for (final path in paths)
    if (files.any((file) => file == path || p.posix.isWithin(path, file))) path,
];

/// The members the root pubspec's workspace lists.
List<String> _workspace(String rootPubspec) {
  final yaml = loadYaml(rootPubspec);
  if (yaml is! YamlMap || yaml['workspace'] is! YamlList) {
    return const [];
  }
  return [
    for (final member in yaml['workspace'] as YamlList)
      p.posix.normalize(member.toString()),
  ];
}

/// The folders [package]'s pubspec depends on by path, among its runtime
/// dependencies (what only its tests use doesn't make a release), relative
/// to the root.
Iterable<String> _pathDependencies(String package, String? pubspec) sync* {
  if (pubspec == null) {
    return;
  }
  final yaml = loadYaml(pubspec);
  if (yaml is! YamlMap || yaml['dependencies'] is! YamlMap) {
    return;
  }
  for (final dependency in (yaml['dependencies'] as YamlMap).values) {
    if (dependency is YamlMap && dependency['path'] is String) {
      yield p.posix.normalize(
        p.posix.join(package, dependency['path'] as String),
      );
    }
  }
}
