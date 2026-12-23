// Which tests check.dart runs in browsers, and what it makes of their reports
// (Halkyon's ADR 0046, D23).
import 'dart:convert';

import 'package:path/path.dart' as p;

/// The browser tests among [files] (path to content), by the package each
/// lies in, the nearest of [packages] (folders, relative to the root, `.`
/// the root itself): each a `*_test.dart` under its package's `test/`
/// marked `@TestOn('browser')` above its imports; their paths relative to
/// the package, sorted. Packages without one are left out. Paths are git's,
/// with / on every system (`git ls-files`), and answered so.
Map<String, List<String>> browserTestsByPackage(
  Map<String, String> files,
  Iterable<String> packages,
) {
  final roots = [for (final package in packages) p.posix.normalize(package)]
    ..sort((a, b) => b.length.compareTo(a.length));
  final found = <String, List<String>>{};
  for (final MapEntry(key: path, value: content) in files.entries) {
    if (!path.endsWith('_test.dart') || !_marksBrowser(content)) {
      continue;
    }
    final package = roots.firstWhere(
      (root) => root == '.' || p.posix.isWithin(root, path),
      orElse: () => '',
    );
    if (package.isEmpty) {
      continue;
    }
    final relative = p.posix.relative(path, from: package);
    if (p.posix.split(relative).first != 'test') {
      continue;
    }
    (found[package] ??= []).add(relative);
  }
  return {
    for (final package in found.keys.toList()..sort())
      package: found[package]!..sort(),
  };
}

final _browserMark = RegExp(r'''^@TestOn\((['"])browser\1\)''');

/// Whether [content] is marked `@TestOn('browser')` before its first import.
bool _marksBrowser(String content) {
  for (final line in const LineSplitter().convert(content)) {
    if (line.startsWith('import ') || line.startsWith('export ')) {
      return false;
    }
    if (_browserMark.hasMatch(line)) {
      return true;
    }
  }
  return false;
}

/// The names of the tests package:test's JSON report [report] (one event a
/// line) says were skipped, in their order. In the browser tests a skip
/// means a build missing beside them (`markTestSkipped`); what a browser or
/// compiler doesn't run, a test leaves by returning, unreported.
List<String> skippedTests(String report) {
  final names = <int, String>{};
  final skipped = <String>[];
  for (final line in const LineSplitter().convert(report)) {
    if (!line.startsWith('{')) {
      continue;
    }
    switch (jsonDecode(line)) {
      case {
        'type': 'testStart',
        'test': {'id': final int id, 'name': final String name},
      }:
        names[id] = name;
      case {'type': 'testDone', 'testID': final int id, 'skipped': true}:
        skipped.add(names[id] ?? 'test $id');
    }
  }
  return skipped;
}
