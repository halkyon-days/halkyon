import 'dart:io';

import 'package:test/test.dart';

/// The apps no longer in the F-Droid repository (`tool/fdroid_retire.sh`):
/// their APKs, icons and listings leave the working folder, and
/// `tool/fdroid_repo.sh` doesn't fetch them back from the published index.
void main() {
  late Directory working;

  setUp(() => working = Directory.systemTemp.createTempSync('fdroid-retired'));
  tearDown(() => working.deleteSync(recursive: true));

  void file(String path) => File('${working.path}/$path')
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(path);

  List<String> left() =>
      working
          .listSync(recursive: true)
          .whereType<File>()
          .map((file) => file.path.substring(working.path.length + 1))
          .toList()
        ..sort();

  ProcessResult retire(String list) {
    final retired = File('${working.path}/retired.txt')
      ..writeAsStringSync(list);
    final result = Process.runSync(
      'tool/fdroid_retire.sh',
      [working.path],
      environment: {'HALKYON_FDROID_RETIRED': retired.path},
    );
    retired.deleteSync();
    return result;
  }

  test("a retired app's APKs, icons and listing go, from the repository and "
      "the archive, and no other app's", () {
    const kept = [
      'archive/one.halky.halkyon_34.apk',
      'metadata/one.halky.halkyon.yml',
      'metadata/one.halky.halkyon/en-US/icon.png',
      'repo/app.halkyon.learner_1.apk',
      'repo/icons-640/one.halky.halkyon.37.png',
      'repo/index-v2.json',
      'repo/one.halky.halkyon_37.apk',
    ];
    kept.forEach(file);
    [
      'archive/app.halkyon.learn_2.apk',
      'archive/icons/app.halkyon.learn.2.png',
      'metadata/app.halkyon.learn.yml',
      'metadata/app.halkyon.learn/en-US/changelogs/29.txt',
      'repo/app.halkyon.learn/en-US/icon.png',
      'repo/app.halkyon.learn_29.apk',
      'repo/app.halkyon.learn_29.apk.idsig',
      'repo/icons-640/app.halkyon.learn.29.png',
    ].forEach(file);

    final result = retire('# Why.\n\napp.halkyon.learn\n');

    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(left(), kept);
  });

  test(
    'a working folder holding nothing of a retired app is left as it is',
    () {
      file('repo/one.halky.halkyon_37.apk');

      expect(retire('app.halkyon.learn\n').exitCode, 0);
      expect(left(), ['repo/one.halky.halkyon_37.apk']);
    },
  );

  test('anything but an app ID is refused, and nothing removed', () {
    file('repo/one.halky.halkyon_37.apk');
    for (final line in [
      '*',
      '..',
      '../repo',
      'one',
      '/',
      'one.halky.*',
      'a b.c',
    ]) {
      expect(retire('$line\n').exitCode, isNot(0), reason: line);
      expect(left(), ['repo/one.halky.halkyon_37.apk'], reason: line);
    }
  });

  test('an app listed in the repository is refused, and nothing removed', () {
    file('repo/one.halky.halkyon_37.apk');

    expect(retire('one.halky.halkyon\n').exitCode, isNot(0));
    expect(left(), ['repo/one.halky.halkyon_37.apk']);
  });

  test('the retired apps are those under the IDs before Halkyon Days', () {
    final result = Process.runSync('tool/fdroid_retire.sh', ['--list']);

    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect((result.stdout as String).trim().split('\n'), [
      'app.halkyon.learn',
      'app.halkyon.todo',
      'app.halkyon.train',
    ]);
  });

  test("the repository's script fetches none of them back, and retires them "
      'before it writes the index', () {
    final script = File('tool/fdroid_repo.sh').readAsStringSync();

    expect(script, contains(r'retired=$(tool/fdroid_retire.sh --list)'));
    expect(
      script,
      contains(r'select(.key as $id | $retired | index($id) | not)'),
    );
    final retires = script.indexOf(r'tool/fdroid_retire.sh "$working"');
    expect(
      retires,
      allOf(
        greaterThan(script.indexOf('restore archive')),
        lessThan(script.indexOf('fdroid update')),
      ),
    );
  });
}
