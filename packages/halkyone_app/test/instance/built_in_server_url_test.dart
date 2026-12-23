import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';

void main() {
  // SERVER_URL is never defined in tests, so these read the config file, as
  // an app built without `--dart-define=SERVER_URL` does.
  group('builtInServerUrl', () {
    // flutter_test reports Android unless told otherwise: a desktop here.
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.linux);
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('takes apiUrl from assets/config.json', () async {
      final asked = <String>[];
      final url = await builtInServerUrl(
        load: (key) async {
          asked.add(key);
          return '{"apiUrl": "https://halkyon.li"}';
        },
      );
      expect(url, 'https://halkyon.li');
      expect(asked, ['assets/config.json']);
    });

    test('falls back to port 8080 on this machine without apiUrl', () async {
      expect(
        await builtInServerUrl(load: (_) async => '{}'),
        'http://localhost:8080/',
      );
    });

    test('falls back to port 8080 when the file is missing', () async {
      expect(
        await builtInServerUrl(load: (_) => Future.error(Exception('none'))),
        'http://localhost:8080/',
      );
    });

    test('falls back to port 8080 when the file is no JSON object', () async {
      expect(
        await builtInServerUrl(load: (_) async => '[1, 2'),
        'http://localhost:8080/',
      );
    });

    test(
      "names the emulator's host on Android, as Serverpod's did",
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        expect(
          await builtInServerUrl(load: (_) async => '{}'),
          'http://10.0.2.2:8080/',
        );
      },
    );
  });
}
