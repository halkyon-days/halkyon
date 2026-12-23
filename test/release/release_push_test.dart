import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../../tool/src/release/release_push.dart';
import '../../tool/src/release/version.dart';

void main() {
  Commit release({
    String subject = 'chore(release): taygete-v0.2.0',
    List<String> files = const [
      'apps/taygete/halkyone_taygete_flutter/pubspec.yaml',
      'apps/taygete/halkyone_taygete_flutter/assets/whats_new/0.2.0.en.txt',
      'apps/taygete/halkyone_taygete_flutter/assets/whats_new/0.2.0.de.txt',
    ],
  }) => Commit(hash: 'abc', subject: subject, body: 'Build 2.', files: files);

  const versionOnly = ['-version: 0.1.0+1', '+version: 0.2.0+2'];

  test('a release commit, the version and what is new alone, needs no '
      'checks', () {
    expect(releaseCommitProblem(release(), versionOnly), isNull);
    expect(
      releaseCommitProblem(
        release(
          subject: 'chore(release): myrmex-v0.1.1',
          files: ['apps/myrmex/halkyone_myrmex_flutter/pubspec.yaml'],
        ),
        versionOnly,
      ),
      isNull,
    );
  });

  test('anything else does: another subject, another file, or the pubspec '
      'changed beyond its version', () {
    expect(
      releaseCommitProblem(
        release(subject: 'fix(taygete): a fix'),
        versionOnly,
      ),
      isNotNull,
    );
    expect(
      releaseCommitProblem(
        release(subject: 'chore(release): taygete-v0.2.0 and more'),
        versionOnly,
      ),
      isNotNull,
    );
    for (final file in [
      'apps/taygete/halkyone_taygete_flutter/lib/main.dart',
      'pubspec.lock',
      'apps/taygete/halkyone_taygete_flutter/assets/whats_new/notes.md',
      'tool/pre-push',
    ]) {
      expect(
        releaseCommitProblem(
          release(files: [...release().files, file]),
          versionOnly,
        ),
        isNotNull,
        reason: file,
      );
    }
    expect(releaseCommitProblem(release(files: []), versionOnly), isNotNull);
    expect(
      releaseCommitProblem(release(), [...versionOnly, '+  http: ^1.0.0']),
      isNotNull,
    );
  });

  test('a push needs no checks only when it brings commits, all of them '
      'release commits', () {
    expect(onlyReleaseCommits(const []), isFalse);
    expect(onlyReleaseCommits([(release(), versionOnly)]), isTrue);
    expect(
      onlyReleaseCommits([
        (release(), versionOnly),
        (release(subject: 'feat(learn): more'), versionOnly),
      ]),
      isFalse,
    );
  });

  test(
    "a diff's added and removed lines are read without its file headers",
    () {
      const diff = '''
diff --git a/apps/taygete/halkyone_taygete_flutter/pubspec.yaml b/apps/taygete/halkyone_taygete_flutter/pubspec.yaml
index 1111111..2222222 100644
--- a/apps/taygete/halkyone_taygete_flutter/pubspec.yaml
+++ b/apps/taygete/halkyone_taygete_flutter/pubspec.yaml
@@ -3 +3 @@ description: Taygete
-version: 0.1.0+1
+version: 0.2.0+2
''';
      expect(changedLines(diff), versionOnly);
      expect(changedLines(''), isEmpty);
    },
  );

  group('CI passes a commit at once only when it is a release commit on top '
      'of main (ADR 0086, D13)', () {
    test('a release commit whose one parent is on main', () {
      expect(
        quickPassProblem(
          release(),
          versionOnly,
          parents: 1,
          parentOnMain: true,
        ),
        isNull,
      );
    });

    test('not when its parent is not on main: the code under it was never '
        'checked', () {
      expect(
        quickPassProblem(
          release(),
          versionOnly,
          parents: 1,
          parentOnMain: false,
        ),
        isNotNull,
      );
    });

    test('not a merge, nor the first commit', () {
      for (final parents in [0, 2]) {
        expect(
          quickPassProblem(
            release(),
            versionOnly,
            parents: parents,
            parentOnMain: true,
          ),
          isNotNull,
          reason: '$parents parents',
        );
      }
    });

    test('not anything but a release commit, however it is placed', () {
      expect(
        quickPassProblem(
          release(subject: 'fix(taygete): a fix'),
          versionOnly,
          parents: 1,
          parentOnMain: true,
        ),
        isNotNull,
      );
      expect(
        quickPassProblem(
          release(files: [...release().files, 'tool/check.dart']),
          versionOnly,
          parents: 1,
          parentOnMain: true,
        ),
        isNotNull,
      );
      expect(
        quickPassProblem(
          release(),
          [...versionOnly, '+  http: ^1.0.0'],
          parents: 1,
          parentOnMain: true,
        ),
        isNotNull,
      );
    });
  });

  test("CI's check job passes a release commit at once for a push alone, and "
      'every step after that decision is skipped then', () {
    final workflow =
        loadYaml(File('.github/workflows/ci.yaml').readAsStringSync()) as Map;
    final check = (workflow['jobs'] as Map)['check'] as Map;
    final steps = (check['steps'] as List).cast<Map<dynamic, dynamic>>();
    final decision = steps.indexWhere((step) => step['id'] == 'release');
    expect(decision, isNonNegative, reason: 'a step with the id release');
    expect(steps[decision]['if'], "github.event_name == 'push'");
    expect(
      steps[decision]['run'] as String,
      contains(r'dart tool/release_commit.dart "$GITHUB_SHA"'),
    );
    final after = steps.skip(decision + 1).toList();
    expect(after, isNotEmpty);
    for (final step in after) {
      expect(
        step['if'],
        "steps.release.outputs.quick != 'true'",
        reason: '${step['name']}',
      );
    }
    // The decision needs the commit's parent and main's history.
    final checkout = steps.first;
    expect((checkout['with'] as Map)['fetch-depth'], 0);
  });

  test('the tool CI decides with imports no package, so it runs before any '
      'is fetched', () {
    final seen = <String>{};
    void walk(String path) {
      if (!seen.add(path)) {
        return;
      }
      final source = File(path).readAsStringSync();
      for (final match in RegExp(
        "^import '([^']+)';",
        multiLine: true,
      ).allMatches(source)) {
        final uri = match[1]!;
        expect(uri, isNot(startsWith('package:')), reason: path);
        if (!uri.startsWith('dart:')) {
          walk(File(path).parent.uri.resolve(uri).toFilePath());
        }
      }
    }

    walk('tool/release_commit.dart');
    expect(seen.length, greaterThan(1));
  });
}
