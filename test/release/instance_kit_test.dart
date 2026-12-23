import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../tool/src/release/instance_kit.dart';
import '../../tool/src/release/version.dart';

// The kit an instance runs (ADR 0057, D2a): every app's release packs the
// tag's instance/ as halkyone-instance-<version>.tar.gz, the same bytes from
// the same tag, its image sources left out.

void main() {
  test("is named by the releasing app's version", () {
    expect(
      instanceKitFile(const Version(0, 32, 0)),
      'halkyone-instance-0.32.0.tar.gz',
    );
  });

  group('holds', () {
    test("instance/'s files and their folders, sorted, the folders before "
        'what they hold, without the image sources', () {
      expect(
        instanceKitMembers([
          'instance/setup.sh',
          'instance/README.md',
          'instance/images/places/Dockerfile',
          'instance/images/places/data.sh',
          'instance/caddy/sites/halkyon.caddy',
          'instance/compose.yaml',
          'deploy/compose.yaml',
          'instances/x',
          'apps/taygete/sidecars/maps/Dockerfile',
        ]),
        [
          'instance',
          'instance/README.md',
          'instance/caddy',
          'instance/caddy/sites',
          'instance/caddy/sites/halkyon.caddy',
          'instance/compose.yaml',
          'instance/setup.sh',
        ],
      );
    });

    test('nothing in a tag without instance/, or with its image sources '
        'alone', () {
      expect(instanceKitMembers(['deploy/compose.yaml']), isEmpty);
      expect(
        instanceKitMembers(['instance/images/places/Dockerfile']),
        isEmpty,
      );
      expect(instanceKitMembers(const []), isEmpty);
    });
  });

  // GNU tar's, as the release packs it on Linux (its snap builds in LXD)
  group('is packed', testOn: 'linux', () {
    late Directory temp;
    late Directory checkout;
    const mtime = 1795000000;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('instance-kit-test-');
      checkout = Directory(p.join(temp.path, 'checkout'))..createSync();
      for (final (path, text) in [
        ('instance/compose.yaml', 'services: {}\n'),
        ('instance/setup.sh', '#!/bin/sh\n'),
        ('instance/caddy/Caddyfile', ':80\n'),
        ('instance/images/places/Dockerfile', 'FROM scratch\n'),
      ]) {
        File(p.join(checkout.path, path))
          ..createSync(recursive: true)
          ..writeAsStringSync(text);
      }
      Process.runSync('chmod', [
        '755',
        p.join(checkout.path, 'instance/setup.sh'),
      ]);
    });

    tearDown(() => temp.deleteSync(recursive: true));

    Future<List<int>> pack(String name) async {
      final archive = p.join(temp.path, name);
      await packInstanceKit(
        checkout: checkout.path,
        members: instanceKitMembers([
          'instance/compose.yaml',
          'instance/setup.sh',
          'instance/caddy/Caddyfile',
          'instance/images/places/Dockerfile',
        ]),
        mtime: mtime,
        archive: archive,
      );
      return File(archive).readAsBytesSync();
    }

    test("under the single folder halkyone-instance/, at the commit's "
        'time, owned by 0:0 and no names, the executable bit kept', () async {
      await pack('kit.tar.gz');
      final listing = Process.runSync('tar', [
        '--list',
        '--verbose',
        '--full-time',
        '--utc',
        '--file',
        p.join(temp.path, 'kit.tar.gz'),
      ]);
      expect(listing.exitCode, 0, reason: '${listing.stderr}');
      final lines = const LineSplitter().convert('${listing.stdout}');
      expect(
        [for (final line in lines) line.split(RegExp(r'\s+')).last],
        [
          'halkyone-instance/',
          'halkyone-instance/caddy/',
          'halkyone-instance/caddy/Caddyfile',
          'halkyone-instance/compose.yaml',
          'halkyone-instance/setup.sh',
        ],
      );
      for (final line in lines) {
        // Owners without names are listed by their numbers.
        expect(line, contains(' 0/0 '));
        expect(line, contains('2026-11-18 11:06:40'));
      }
      expect(lines.last, startsWith('-rwxr-xr-x '));
      expect(lines[3], startsWith('-rw-r--r-- '));
      expect(lines.first, startsWith('drwxr-xr-x '));
    });

    test(
      "into the same bytes however the checkout's files were touched",
      () async {
        final first = await pack('first.tar.gz');
        for (final file
            in checkout.listSync(recursive: true).whereType<File>()) {
          file.setLastModifiedSync(DateTime(2030));
        }
        Process.runSync('chmod', [
          'g+w',
          p.join(checkout.path, 'instance/compose.yaml'),
        ]);
        expect(await pack('second.tar.gz'), first);
      },
    );
  });
}
