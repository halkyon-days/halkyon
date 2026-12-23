import 'package:test/test.dart';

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
}
