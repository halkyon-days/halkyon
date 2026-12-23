import 'package:test/test.dart';

import '../../tool/src/release/build_info.dart';
import '../../tool/src/release/version.dart';

void main() {
  const commit = '0123456789abcdef0123456789abcdef01234567';
  const built = ReleaseBuild(
    app: 'taygete',
    version: Version(0, 2, 0),
    build: 7,
    commit: commit,
    files: [
      'taygete-0.2.0-unsigned.apk',
      'images.txt',
      'halkyone-instance-0.2.0.tar.gz',
    ],
    webBuild: 'ab12',
    images: {'ghcr.io/halkyon-days/taygete-server:0.2.0': 'sha256:ff00'},
  );

  test('what the workflow built reads back as it was written', () {
    final read = ReleaseBuild.parse(built.toJson())!;
    expect(read.app, 'taygete');
    expect(read.version, const Version(0, 2, 0));
    expect(read.build, 7);
    expect(read.commit, commit);
    expect(read.files, built.files);
    expect(read.webBuild, 'ab12');
    expect(read.images, built.images);
    expect(
      read.problemsFor(
        app: 'taygete',
        version: const Version(0, 2, 0),
        build: 7,
        commit: commit,
      ),
      isEmpty,
    );
  });

  test('a build of another app, version, build number or commit is refused, '
      'each named', () {
    final read = ReleaseBuild.parse(built.toJson())!;
    expect(
      read.problemsFor(
        app: 'myrmex',
        version: const Version(0, 2, 0),
        build: 7,
        commit: commit,
      ),
      [contains('myrmex')],
    );
    for (final (version, build, from) in [
      (const Version(0, 2, 1), 7, commit),
      (const Version(0, 2, 0), 8, commit),
      (const Version(0, 2, 0), 7, commit.replaceAll('0', 'f')),
    ]) {
      expect(
        read.problemsFor(
          app: 'taygete',
          version: version,
          build: build,
          commit: from,
        ),
        hasLength(1),
        reason: '$version+$build from $from',
      );
    }
  });

  test('a record that is no build, or names a file outside its folder, '
      'reads as none', () {
    for (final json in [
      '',
      'null',
      '[]',
      '{"app": "taygete"}',
      built.toJson().replaceFirst('"0.2.0"', '"0.2"'),
      built.toJson().replaceFirst(
        'taygete-0.2.0-unsigned.apk',
        '../taygete-0.2.0-unsigned.apk',
      ),
      built.toJson().replaceFirst('images.txt', 'sub/images.txt'),
      built.toJson().replaceFirst('images.txt', '.hidden'),
    ]) {
      expect(ReleaseBuild.parse(json), isNull, reason: json);
    }
  });

  test('the APK GitHub builds is named apart from the one released, which '
      "is signed with the app's key", () {
    expect(
      unsignedApkFile('taygete', const Version(0, 2, 0)),
      'taygete-0.2.0-unsigned.apk',
    );
  });
}
