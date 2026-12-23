import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

// The `instance` command of every server's image (ADR 0057, D3, D4): what
// it does without a database.

void main() {
  group('secrets', () {
    test("are the app's .env lines, each with its prefix, every one set", () {
      final lines = newSecrets('HALKYON');

      expect(
        [for (final line in lines) line.split('=').first],
        [
          'HALKYON_POSTGRES_PASSWORD',
          'HALKYON_SESSION_KEY_HASH_PEPPER',
          'HALKYON_EMAIL_SIGN_IN_PEPPER',
          'HALKYON_TOTP_KEY',
          'HALKYON_RECOVERY_CODE_KEY',
          'HALKYON_SIGN_IN_DECOY_KEY',
          'HALKYON_PUSH_VAPID_PRIVATE_KEY',
        ],
      );
      for (final line in lines) {
        final value = line.substring(line.indexOf('=') + 1);
        // Nothing .env or a shell would read otherwise.
        expect(value, matches(RegExp(r'^[A-Za-z0-9_-]+$')), reason: line);
      }
    });

    test('are 32 random bytes each, at least the 32 characters the keys '
        'need, and the VAPID key one the push takes', () {
      final values = {
        for (final line in newSecrets('MYRMEX'))
          line.split('=').first: line.substring(line.indexOf('=') + 1),
      };

      for (final MapEntry(:key, :value) in values.entries) {
        if (key == 'MYRMEX_PUSH_VAPID_PRIVATE_KEY') {
          // A P-256 private key, 32 bytes in base64url, as
          // pushVapidPrivateKey takes it.
          final private = base64Url.decode(base64Url.normalize(value));
          expect(private, hasLength(32));
          expect(
            vapidKeysOf(Uint8List.fromList(private)).public,
            hasLength(65),
          );
        } else {
          expect(value, matches(RegExp(r'^[0-9a-f]{64}$')), reason: key);
        }
      }
    });

    test('are new every time, and none twice', () {
      final first = newSecrets('TAYGETE');
      final second = newSecrets('TAYGETE');

      final values = [
        for (final line in [...first, ...second])
          line.substring(line.indexOf('=') + 1),
      ];
      expect(values.toSet(), hasLength(values.length));
    });
  });

  group('the quiet pod', () {
    final configured = ServerpodConfig(
      apiServer: ServerConfig(
        port: 8080,
        publicScheme: 'https',
        publicHost: 'halkyon.example.org',
        publicPort: 443,
      ),
      webServer: ServerConfig(
        port: 8082,
        publicScheme: 'https',
        publicHost: 'halkyon.example.org',
        publicPort: 443,
      ),
      insightsServer: ServerConfig(
        port: 8081,
        publicScheme: 'https',
        publicHost: 'halkyon.example.org',
        publicPort: 443,
      ),
      runMode: 'production',
      applyMigrations: true,
      applyRepairMigration: true,
      database: DatabaseConfig(
        host: 'postgres',
        port: 5432,
        user: 'halkyon',
        password: 'secret',
        name: 'halkyon',
      ),
    );

    test('serves nothing reachable: its API on a port the system picks, no '
        'web or insights server', () {
      final quiet = quietConfig(configured);

      expect(quiet.apiServer.port, 0);
      expect(quiet.webServer, isNull);
      expect(quiet.insightsServer, isNull);
    });

    test('runs no scheduled call, no migration and no maintenance', () {
      final quiet = quietConfig(configured);

      expect(quiet.futureCallExecutionEnabled, isFalse);
      expect(quiet.applyMigrations, isFalse);
      expect(quiet.applyRepairMigration, isFalse);
      // Not maintenance, which runs the scheduled calls once and exits.
      expect(quiet.role.name, 'monolith');
    });

    test("keeps the server's database and mode", () {
      final quiet = quietConfig(configured);

      expect(quiet.database?.host, 'postgres');
      expect(quiet.database?.name, 'halkyon');
      expect(quiet.database?.password, 'secret');
      expect(quiet.runMode, 'production');
    });
  });

  group('the command line', () {
    Future<(int, String, String)> run(List<String> args) async {
      final out = StringBuffer();
      final err = StringBuffer();
      final code = await runInstanceCommand(
        args,
        prefix: 'ENHYDRA',
        buildPod: (_, _) => fail('no pod for ${args.join(' ')}'),
        out: out,
        err: err,
      );
      return (code, out.toString(), err.toString());
    }

    test('secrets prints the lines and needs no pod', () async {
      final (code, out, err) = await run(['secrets']);

      expect(code, 0);
      expect(
        const LineSplitter().convert(out.trim()),
        everyElement(startsWith('ENHYDRA_')),
      );
      expect(err, isEmpty);
    });

    for (final args in [
      <String>[],
      ['unknown'],
      ['operator'],
      ['operator', '--remove'],
      ['operator', 'a@example.org', 'b@example.org'],
      ['operators', 'extra'],
      ['approve'],
      ['approve', 'a@example.org', 'b@example.org'],
      ['waiting', 'extra'],
      ['secrets', 'extra'],
    ]) {
      test(
        'refuses "${args.join(' ')}" with its usage, starting nothing',
        () async {
          final (code, out, err) = await run(args);

          expect(code, 64);
          expect(out, isEmpty);
          expect(err, contains('instance operator <address>'));
        },
      );
    }
  });
}
