@TestOn('!windows')
library;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// tool/workspace_only.sh, which every Dart image runs on the root's pubspec
/// before its `dart pub get`.
void main() {
  late Directory image;

  setUp(() {
    image = Directory.systemTemp.createTempSync('workspace_only');
    File(p.join(image.path, 'pubspec.yaml')).writeAsStringSync('''
name: _
workspace:
  - apps/a
  - apps/b
  - packages/c

dev_dependencies:
  held: ^2.0.1

dependency_overrides:
  hosted: ^0.5.2
  # A comment of the first.
  held:
    path: third_party/held
  # A comment of the second.
  absent:
    path: third_party/absent
  last: 4.0.0

melos:
  scripts: {}
''');
    File(p.join(image.path, 'third_party', 'held', 'pubspec.yaml'))
      ..createSync(recursive: true)
      ..writeAsStringSync('name: held\n');
  });

  tearDown(() => image.deleteSync(recursive: true));

  String narrowed(List<String> members) {
    final result = Process.runSync('sh', [
      p.absolute('tool/workspace_only.sh'),
      ...members,
    ], workingDirectory: image.path);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return File(p.join(image.path, 'pubspec.yaml')).readAsStringSync();
  }

  test('keeps the members named alone', () {
    final pubspec = narrowed(['apps/a', 'packages/c']);
    expect(pubspec, contains('  - apps/a\n  - packages/c\n'));
    expect(pubspec, isNot(contains('apps/b')));
  });

  test("refuses a member the workspace doesn't have", () {
    final result = Process.runSync('sh', [
      p.absolute('tool/workspace_only.sh'),
      'apps/z',
    ], workingDirectory: image.path);
    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('apps/z'));
  });

  // 2 Dec 2026: connectrpc, the root's own dev dependency, was dropped with the
  // plugins' overrides, so an image resolved its release from pub.dev where the
  // lock names our copy, and the checks' replay, offline, found none.
  test("keeps the override of a copy the image holds, and drops one's it "
      "doesn't, the others as they are", () {
    final pubspec = narrowed(['apps/a']);
    expect(pubspec, contains('  held:\n    path: third_party/held\n'));
    expect(pubspec, isNot(contains('absent')));
    expect(pubspec, contains('  hosted: ^0.5.2\n'));
    expect(pubspec, contains('  last: 4.0.0\n'));
    expect(pubspec, contains('melos:\n  scripts: {}\n'));
  });
}
