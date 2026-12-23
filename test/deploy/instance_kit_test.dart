import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../../tool/src/release/app_release.dart';
import '../../tool/src/release/apps.dart';

// The instance kit (ADR 0057, D2, D2a): what its compose files name exists,
// and every image they pin is one a release pushes, so ./update.sh finds it
// in a release's images.txt.

void main() {
  const kit = 'instance';
  final composeFiles = Directory(kit)
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith('.yaml'))
      .toList();

  /// The variable ./update.sh pins an image in (`variable_of`).
  String variableOf(String image) =>
      '${image.toUpperCase().replaceAll('-', '_')}_IMAGE';

  test('every image the kit pins is one a release pushes', () {
    final pinned = {
      for (final file in composeFiles)
        for (final match in RegExp(
          r'\$\{([A-Z_]+_IMAGE)\b',
        ).allMatches(file.readAsStringSync()))
          match.group(1)!,
    };
    final released = {
      for (final app in releasedApps.values)
        for (final image in app.images) variableOf(image.name),
      for (final image in sharedImages) variableOf(image.name),
    };

    expect(pinned.difference(released), isEmpty);
    expect(
      released.difference(pinned),
      isEmpty,
      reason: 'every released image runs in the kit',
    );
  });

  test("no compose file sets Serverpod's allowed origins, so the reading "
      "companion's sync socket isn't refused (Halkyon's ADR 0047, D14); a "
      "web app's origin reaches its server as WEB_APP_ORIGIN", () {
    for (final file in composeFiles) {
      expect(
        file.readAsStringSync(),
        isNot(contains('SERVERPOD_ALLOWED_ORIGINS')),
        reason: file.path,
      );
    }
    for (final web in ['halkyon-web.yaml', 'myrmex-web.yaml']) {
      expect(
        File('$kit/$web').readAsStringSync(),
        contains('WEB_APP_ORIGIN:'),
        reason: web,
      );
    }
  });

  test('every file a compose file mounts from the kit is in it', () {
    for (final file in composeFiles) {
      for (final match in RegExp(
        r'- \./([\w./-]+):',
      ).allMatches(file.readAsStringSync())) {
        final path = match.group(1)!;
        // The web builds are fetched by ./update.sh.
        if (path == 'web') {
          continue;
        }
        expect(
          File('$kit/$path').existsSync(),
          isTrue,
          reason: '${file.path} mounts $path',
        );
      }
    }
  });

  test('.env.example names every compose file of the kit, and nothing '
      'else', () {
    final example = File('$kit/.env.example').readAsStringSync();
    final named = {
      for (final match in RegExp(r'[\w-]+\.yaml').allMatches(example))
        match.group(0)!,
    };

    expect(named, {
      for (final file in composeFiles) file.uri.pathSegments.last,
    });
  });

  test('its scripts are executable, as git records them (and the kit packs '
      'them)', () {
    // The mode git records, not the checkout's: a checkout under a private
    // umask (CI's runner) gives the owner alone the bit.
    final recorded = {
      for (final line in LineSplitter.split(
        Process.runSync('git', ['ls-files', '-s', kit]).stdout as String,
      ))
        line.split('\t').last: line.split(' ').first,
    };
    for (final script in [
      'setup.sh',
      'update.sh',
      'backup.sh',
      'compose',
      'instance',
      'databases.sh',
    ]) {
      expect(recorded['$kit/$script'], '100755', reason: script);
    }
  });

  test('holds the keys main and the releases take, which the pre-push hook '
      'and the release tool read too', () {
    Set<String> keysOf(String path) => {
      for (final line in File(path).readAsLinesSync())
        if (line.trim().isNotEmpty && !line.startsWith('#')) line.trim(),
    };

    expect(keysOf('$kit/allowed-signers'), isNotEmpty);
    expect(
      keysOf('$kit/allowed-signers'),
      everyElement(matches(RegExp(r'^[0-9A-F]{40}$'))),
    );
    expect(
      File('$kit/release-keys.asc').readAsStringSync(),
      startsWith('-----BEGIN PGP PUBLIC KEY BLOCK-----'),
    );
  });

  // Each app's Serverpod server (ADR 0084, D12), held to what it reads.
  for (final (app, name) in [
    ('halkyon', 'Halkyon'),
    ('myrmex', 'Myrmex'),
    ('taygete', 'Taygete'),
    ('enhydra', 'Enhydra'),
  ]) {
    final prefix = app.toUpperCase();
    group("$name's server", () {
      final services = _servicesOf('$kit/$app.yaml');
      final package = 'apps/$app/halkyone_${app}_server';

      /// Every name the server and its modules read, whichever helper reads
      /// it: the quoted ones in capitals.
      final reads = {
        for (final folder in [
          '$package/lib',
          'packages/halkyone_base_server/lib',
          'packages/halkyone_sync_server/lib',
        ])
          for (final file in Directory(folder).listSync(recursive: true))
            if (file is File && file.path.endsWith('.dart'))
              for (final match in RegExp(
                "'([A-Z][A-Z0-9_]{2,})'",
              ).allMatches(file.readAsStringSync()))
                match.group(1)!,
      };

      test("is given settings it reads alone, but for Serverpod's own", () {
        final environment = _environmentOf(services, '$app-server');
        expect(
          environment.keys
              .where((name) => !name.startsWith('SERVERPOD_'))
              .toSet()
              .difference(reads),
          isEmpty,
        );
        // Its migrations run with the same, once, and exit.
        expect(_environmentOf(services, '$app-migrate'), {
          ...environment,
          'role': 'maintenance',
        });
        expect((services['$app-migrate'] as Map)['command'], [
          '--apply-migrations',
        ]);
      });

      test("trusts Caddy's address alone to name the visitor, whom the "
          'per-network limits count', () {
        final caddy =
            ((_servicesOf('$kit/compose.yaml')['caddy'] as Map)['networks']
                    as Map)['edge']
                as Map;
        expect(
          _environmentOf(services, '$app-server')['TRUSTED_PROXIES'],
          '${caddy['ipv4_address']} ${caddy['ipv6_address']}',
        );
      });

      test('every secret it names is one `./instance $app secrets` prints, '
          'and that prints none it leaves unused', () {
        final printed = {
          for (final match
              in RegExp("'([A-Z_]+_(?:PASSWORD|PEPPER|KEY))'").allMatches(
                File(
                  'packages/halkyone_base_server/lib/src/instance/'
                  'instance_command.dart',
                ).readAsStringSync(),
              ))
            '${prefix}_${match.group(1)}',
          '${prefix}_PUSH_VAPID_PRIVATE_KEY',
        };
        final named = {
          for (final match in RegExp(
            '\\\$\\{(${prefix}_[A-Z_]*(?:PASSWORD|PEPPER|KEY))\\b',
          ).allMatches(File('$kit/$app.yaml').readAsStringSync()))
            match.group(1)!,
        };
        expect(named, printed);
      });

      test("its site sends each of its pages to its web server, passkeys' "
          'among them, and the rest to its API', () {
        final site = File('$kit/caddy/$app.caddy').readAsStringSync();
        final pages = RegExp('@pages path (.+)').firstMatch(site)!.group(1)!;
        expect(
          pages.split(' '),
          containsAll([
            '/privacy',
            '/.well-known/assetlinks.json',
            '/passkey',
            '/passkey/page.js',
          ]),
        );
        expect(site, contains('reverse_proxy $app-server:8082'));
        expect(site, contains('reverse_proxy $app-server:8080'));
        expect(site, contains('/@*'), reason: 'the profile pages');
        // What is the instance's own network's alone never passes.
        expect(site, isNot(contains('/instance')));
      });
    });
  }

  test("the sidecars hand their app's server settings it reads", () {
    for (final (file, app, settings) in [
      ('languagetool.yaml', 'halkyon', {'LANGUAGETOOL_URL'}),
      ('jellyfin.yaml', 'halkyon', {'JELLYFIN_URL'}),
      ('halkyon-web.yaml', 'halkyon', {'WEB_APP_ORIGIN'}),
      ('myrmex-web.yaml', 'myrmex', {'WEB_APP_ORIGIN'}),
      (
        'maps.yaml',
        'taygete',
        {'MAP_TILES_URL', 'SERVERPOD_PASSWORD_mapKeySecret'},
      ),
      ('routing.yaml', 'taygete', {'BROUTER_URL'}),
      ('taygete-places.yaml', 'taygete', {'PHOTON_URL'}),
      ('myrmex-places.yaml', 'myrmex', {'PHOTON_URL'}),
      ('enhydra-library.yaml', 'enhydra', {'MEDITATE_LIBRARY_DIR'}),
    ]) {
      expect(
        _environmentOf(_servicesOf('$kit/$file'), '$app-server').keys.toSet(),
        settings,
        reason: file,
      );
    }
  });

  group("an instance that ran halkyond isn't written over (ADR 0084, D11)", () {
    late Directory folder;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('halkyone-kit');
      File('$kit/update.sh').copySync('${folder.path}/update.sh');
      // Stand-ins that do nothing: no forge asked, no container started.
      final bin = Directory('${folder.path}/bin')..createSync();
      for (final tool in ['docker', 'curl', 'gpg']) {
        final file = File('${bin.path}/$tool')
          ..writeAsStringSync('#!/bin/sh\nexit 1\n');
        Process.runSync('chmod', ['+x', file.path]);
      }
    });
    tearDown(() => folder.deleteSync(recursive: true));

    ProcessResult update(String env, [List<String> arguments = const []]) {
      File('${folder.path}/.env').writeAsStringSync(env);
      return Process.runSync(
        'sh',
        ['update.sh', ...arguments],
        workingDirectory: folder.path,
        environment: {'PATH': '${folder.path}/bin:${_path()}'},
      );
    }

    test('an app whose network is still in .env stops ./update.sh before '
        'anything, naming the README', () {
      final result = update(
        'COMPOSE_FILE=compose.yaml:halkyon.yaml:myrmex.yaml\n'
        'MYRMEX_SYNC_TREE_PORT=1101\n',
      );
      expect(result.exitCode, isNot(0));
      expect('${result.stderr}', contains('myrmex runs on halkyond'));
      expect(
        File('$kit/README.md').readAsStringSync(),
        contains('\n## From halkyond\n'),
      );
      expect(File('${folder.path}/images.env').existsSync(), isFalse);
    });

    test('one without, or not enabled, is no reason to stop', () {
      final result = update(
        'COMPOSE_FILE=compose.yaml:halkyon.yaml\nMYRMEX_SYNC_TREE_PORT=1101\n',
      );
      expect('${result.stderr}', isNot(contains('halkyond')));
    });

    test("the database step refuses halkyond's own database, by its "
        "migrations' table", () {
      final step = File('$kit/databases.sh').readAsStringSync();
      expect(step, contains("to_regclass('public.goose_db_version')"));
    });
  }, testOn: '!windows');

  group('./update.sh finds the releases on GitHub (ADR 0086, D16)', () {
    late Directory folder;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('halkyone-kit');
      File('$kit/update.sh').copySync('${folder.path}/update.sh');
      final bin = Directory('${folder.path}/bin')..createSync();
      // GitHub's API as curl gets it: pretty-printed, a space after each
      // colon, newest first, and an empty list past the last page. Every
      // address asked is noted.
      final curl = File('${bin.path}/curl')
        ..writeAsStringSync(r"""
#!/bin/sh
for argument; do last=$argument; done
echo "$last" >>"$(dirname "$0")/asked"
case $last in
  https://api.github.com/repos/halkyon-days/halkyon/releases\?*page=1*|https://api.github.com/repos/halkyon-days/halkyon/releases\?per_page=20)
    cat <<'JSON'
[
  {
    "url": "https://api.github.com/repos/halkyon-days/halkyon/releases/3",
    "tag_name": "myrmex-v0.3.0",
    "name": "Myrmex 0.3.0"
  },
  {
    "tag_name": "halkyon-v0.25.1",
    "name": "Halkyon 0.25.1"
  },
  {
    "tag_name": "halkyon-v0.9.0",
    "name": "Halkyon 0.9.0"
  }
]
JSON
    ;;
  https://api.github.com/*) echo '[]' ;;
  *) exit 22 ;;
esac
""");
      Process.runSync('chmod', ['+x', curl.path]);
    });
    tearDown(() => folder.deleteSync(recursive: true));

    ProcessResult released(String app) => Process.runSync(
      'sh',
      ['update.sh', '--released', app],
      workingDirectory: folder.path,
      environment: {'PATH': '${folder.path}/bin:${_path()}'},
    );

    List<String> asked() => File('${folder.path}/bin/asked').readAsLinesSync();

    test("an app's newest release, by version, from GitHub's API", () {
      final result = released('halkyon');
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect('${result.stdout}'.trim(), 'halkyon-v0.25.1');
      expect(
        asked().first,
        'https://api.github.com/repos/halkyon-days/halkyon/releases'
        '?per_page=50&page=1',
      );
    });

    test('nothing for an app without a release, after the last page', () {
      final result = released('taygete');
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect('${result.stdout}'.trim(), isEmpty);
      expect(asked(), hasLength(2));
      expect(asked().last, endsWith('?per_page=50&page=2'));
    });

    test("a release's files come from its page on github.com", () {
      final script = File('$kit/update.sh').readAsStringSync();
      expect(script, contains(r'FORGE=${HALKYONE_FORGE:-https://github.com}'));
      expect(script, contains(r'"$FORGE/$REPOSITORY/releases/download/$1/$2"'));
      expect(script, isNot(contains('code.halkyon.app')));
      expect(script, isNot(contains('/api/v1/')));
    });
  }, testOn: '!windows');

  test("the map's refresher may take what cutting Europe out of Protomaps' "
      'build takes, beyond the 512 MB its pmtiles was killed at (14 and 15 Dec '
      "2026); the tiles' server keeps its 512 MB", () {
    final services =
        (loadYaml(File('$kit/maps.yaml').readAsStringSync()) as Map)['services']
            as Map;
    int megabytes(String service) {
      final limit = (services[service] as Map)['mem_limit'] as String;
      final [_, amount, unit] = RegExp(r'^(\d+)([mg])$')
          .firstMatch(limit)!
          .groups([0, 1, 2]);
      return int.parse(amount!) * (unit == 'g' ? 1024 : 1);
    }

    expect(megabytes('taygete-maps-refresh'), greaterThanOrEqualTo(1536));
    expect(megabytes('taygete-maps'), 512);
  });
}

/// The services of the compose file at [path].
Map<dynamic, dynamic> _servicesOf(String path) =>
    (loadYaml(File(path).readAsStringSync()) as Map)['services'] as Map;

/// [service]'s environment in [services], Compose's `<<` merges taken in, as
/// the yaml package leaves them a key of their own.
Map<String, String> _environmentOf(
  Map<dynamic, dynamic> services,
  String service,
) {
  Map<String, String> flat(Map<dynamic, dynamic> map) => {
    for (final MapEntry(:key, :value) in map.entries)
      if (key == '<<') ...flat(value as Map) else key as String: '$value',
  };
  return flat((services[service] as Map)['environment'] as Map);
}

String _path() => Platform.environment['PATH'] ?? '/usr/bin:/bin';
