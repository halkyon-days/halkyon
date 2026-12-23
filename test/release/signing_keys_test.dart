import 'dart:io';

import 'package:test/test.dart';

import '../../tool/src/release/apps.dart';

/// `tool/with_signing_keys.sh` fetches each app's keys from Proton Pass for a
/// release: it must know every app released, by the item its key is kept in
/// and the variable the release tool reads its path from.
void main() {
  // The test runs in the repository's root, as `dart test` does.
  final script = File('tool/with_signing_keys.sh').readAsStringSync();

  test('every app released has its key fetched, under the variable the '
      'release tool reads, from the item named for it', () {
    for (final app in releasedApps.values) {
      expect(
        script,
        contains(
          '  ${app.id}) app_variable=${app.android.keystoreVariable} '
          "app_item='${app.name} – Android release keystore' ;;",
        ),
        reason: app.id,
      );
    }
  });

  test("the F-Droid index's key comes along for an app listed there", () {
    expect(releasedApps.values.where((app) => app.fdroid != null), isNotEmpty);
    expect(script, contains('HALKYON_FDROID_KEYSTORE='));
    expect(
      script,
      contains("fdroid_item='Halkyon Days – F-Droid index keystore'"),
    );
  });

  test('the keys go to a folder in memory, removed however the run ends', () {
    expect(script, contains(r'mktemp -d -p "$XDG_RUNTIME_DIR"'));
    expect(script, contains('trap forget_keys EXIT'));
    expect(script, contains(r'rm -rf "$keys"'));
  });

  // macOS has no $XDG_RUNTIME_DIR (ADR 0085, D3): the keys go to a RAM disk
  // of the run's own, mounted inside the user's $TMPDIR. Run here with
  // stand-ins for macOS's tools, Proton Pass and Dart, which say what they
  // were asked and what the release tool found.
  group('on macOS', testOn: 'posix', () {
    late Directory temp;
    late Directory repository;
    late Directory tmp;
    late File log;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('signing-keys-');
      repository = Directory('${temp.path}/repository')..createSync();
      tmp = Directory('${temp.path}/tmp')..createSync();
      log = File('${temp.path}/log')..createSync();
      Directory('${repository.path}/tool').createSync();
      File('tool/with_signing_keys.sh')
          .copySync('${repository.path}/tool/with_signing_keys.sh');
      Process.runSync('git', ['init', '-q', repository.path]);
      final bin = Directory('${temp.path}/bin')..createSync();
      void standIn(String name, String body) {
        File('${bin.path}/$name').writeAsStringSync('#!/bin/sh\n$body\n');
        Process.runSync('chmod', ['+x', '${bin.path}/$name']);
      }

      final logged = 'echo "\$(basename "\$0") \$*" >> "${log.path}"';
      standIn('uname', 'echo Darwin');
      standIn(
        'diskutil',
        '$logged\n[ "\$1 \$2" != "image attach" ] || echo /dev/disk9',
      );
      standIn('newfs_hfs', logged);
      standIn('pass-cli', '''
$logged
case "\$*" in
*'item view'*) echo '{"item":{"share_id":"s","id":"i","content":{"extra_fields":[{"name":"Password","content":{"Hidden":"pw"}},{"name":"Token","content":{"Hidden":"tk"}}]}},"attachments":[{"id":"a","content":{"name":"android-release.p12"}},{"id":"b","content":{"name":"fdroid-index.p12"}}]}' ;;
*'attachment download'*) while [ \$# -gt 0 ]; do [ "\$1" = --output ] && echo key > "\$2"; shift; done ;;
esac''');
      standIn('dart', '''
for variable in HALKYON_ANDROID_KEYSTORE HALKYON_FDROID_KEYSTORE; do
  eval "file=\\\$\$variable"
  [ -s "\$file" ] && echo "found \$variable \$file" >> "${log.path}"
done''');
    });

    tearDown(() => temp.deleteSync(recursive: true));

    ProcessResult release(List<String> arguments) => Process.runSync(
      'bash',
      ['tool/with_signing_keys.sh', ...arguments],
      workingDirectory: repository.path,
      environment: {
        'PATH': '${temp.path}/bin:${Platform.environment['PATH']}',
        'TMPDIR': tmp.path,
        'HOME': temp.path,
      },
      includeParentEnvironment: false,
    );

    test('keeps the keys on a RAM disk of its own, mounted inside '
        r'$TMPDIR, and detaches it once the run ends', () {
      final result = release(['halkyon', '--dry-run']);
      expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
      final lines = log.readAsLinesSync();
      expect(lines, contains('diskutil image attach --noMount ram://32768'));
      expect(lines, contains('newfs_hfs -v Halkyon keys /dev/disk9'));
      final mount = lines.singleWhere(
        (line) => line.startsWith('diskutil mount'),
      );
      expect(
        mount,
        matches(
          RegExp(
            '^diskutil mount -mountOptions nobrowse,nodev,nosuid '
            '-mountPoint ${RegExp.escape(tmp.path)}/halkyon-keys\\.\\S+ '
            r'/dev/disk9$',
          ),
        ),
      );
      final point = mount.split(' ')[5];
      for (final variable in [
        'HALKYON_ANDROID_KEYSTORE',
        'HALKYON_FDROID_KEYSTORE',
      ]) {
        expect(
          lines.where((line) => line.startsWith('found $variable $point/')),
          hasLength(1),
          reason: variable,
        );
      }
      expect(lines.last, 'diskutil eject force /dev/disk9');
      expect(Directory(point).existsSync(), isFalse);
      expect(tmp.listSync(), isEmpty);
    });

    test('detaches the RAM disk when the run fails, too', () {
      File('${temp.path}/bin/dart').writeAsStringSync('#!/bin/sh\nexit 3\n');
      final result = release(['halkyon']);
      expect(result.exitCode, 3, reason: '${result.stdout}${result.stderr}');
      expect(log.readAsLinesSync().last, 'diskutil eject force /dev/disk9');
      expect(tmp.listSync(), isEmpty);
    });
  });

  test("the keystores' passwords come from the items' field Password, "
      'under the variables the release tool reads them from, but for a dry '
      'run', () {
    final releaser = File('tool/src/release/releaser.dart').readAsStringSync();
    expect(script, contains('select(.name == "Password")'));
    expect(
      script,
      contains(r'export "${app_variable}_PASSWORD=$app_password"'),
    );
    expect(
      releaser,
      contains(r"variable: '${app.android.keystoreVariable}_PASSWORD'"),
    );
    expect(
      script,
      contains(r'export HALKYON_FDROID_KEYSTORE_PASSWORD="$fdroid_password"'),
    );
    expect(releaser, contains("variable: 'HALKYON_FDROID_KEYSTORE_PASSWORD'"));
    expect(script, contains(r'if ! $dry_run; then'));
    expect(script, contains(r'export HALKYON_GITHUB_TOKEN="$token"'));
    expect(releaser, contains("variable: 'HALKYON_GITHUB_TOKEN'"));
    expect(script, isNot(contains('FORGEJO')));
  });

  test("fdroid runs the F-Droid repository's script alone, with the "
      "index's key and its password only", () {
    expect(script, contains(r'tool/fdroid_repo.sh "$@" || status=$?'));
    final alone = script.substring(
      script.indexOf(r'if [ "$1" = fdroid ]; then'),
      script.indexOf(r'tool/fdroid_repo.sh "$@"'),
    );
    expect(alone, isNot(contains('app_item')));
    expect(alone, isNot(contains('github_token')));
  });

  test('several apps named, each gets its own key, under its own name and '
      'variable, and the release tool every argument as given', () {
    expect(script, contains(r'*) apps+=("${word%%:*}") ;;'));
    expect(script, contains('-* | major | minor | patch) ;;'));
    expect(
      script,
      contains(
        r'fetch "$app_item" android-release.p12 "$keys/$app-android-release.p12"',
      ),
    );
    expect(
      script,
      contains(r'export "$app_variable=$keys/$app-android-release.p12"'),
    );
    expect(script, contains(r'dart run tool/release.dart "$@" || status=$?'));
  });
}
