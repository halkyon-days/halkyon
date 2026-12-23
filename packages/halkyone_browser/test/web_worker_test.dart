@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:halkyone_browser/src/worker/plain_js.dart';
import 'package:halkyone_browser/web_worker.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import 'support/test_tasks.dart';

/// Tasks run in a fresh worker each (ADR 0046, D17), the test worker of
/// `support/test_worker.dart` built by `tool/web_workers.dart --tests` and
/// put beside these tests with `dart_worker.js` (see the README); skipped
/// without them. Each compiler's tests start that compiler's build.
void main() {
  const worker = WebWorkerScript(name: 'test_worker');
  late String? missing;

  setUpAll(() async {
    final build = Uri.parse(worker.url).queryParameters['build'] == 'wasm'
        ? 'test_worker.wasm'
        : 'test_worker.dart.js';
    final response = await web.window.fetch(build.toJS).toDart;
    missing = response.ok
        ? null
        : 'no $build: run tool/web_workers.dart --tests';
  });

  group('plain values', () {
    test('cross as JavaScript and back', () {
      final value = {
        'none': null,
        'flag': false,
        'count': 1 << 40,
        'share': 0.25,
        'name': '東京',
        'bytes': Uint8List.fromList([0, 255]),
        'list': [
          1,
          [2],
          {'three': 3},
        ],
      };
      expect(plainFromJS(plainToJS(value)), value);
    });

    test('name each buffer once to be moved, a view copied first', () {
      final shared = Uint8List.fromList([1, 2, 3, 4]);
      final transfer = <JSArrayBuffer>[].toJS;
      final js = plainToJS({
        'whole': shared,
        'again': shared,
        'part': Uint8List.sublistView(shared, 1, 3),
      }, transfer: transfer);
      expect(transfer.length, lessThanOrEqualTo(3));
      expect(plainFromJS(js), {
        'whole': [1, 2, 3, 4],
        'again': [1, 2, 3, 4],
        'part': [2, 3],
      });
    });

    test('refuse anything else', () {
      expect(() => plainToJS(DateTime(2026)), throwsArgumentError);
    });
  });

  // Whether this test is skipped for want of the worker's build.
  bool skipped() {
    if (missing case final reason?) {
      markTestSkipped(reason);
    }
    return missing != null;
  }

  group('a worker', () {
    test('answers with what its task gives', () async {
      if (skipped()) {
        return;
      }
      final value = {
        'name': 'Tokyo',
        'bytes': Uint8List.fromList(List.generate(1000, (i) => i % 256)),
        'nested': [
          {'n': 1},
          null,
          true,
        ],
      };
      expect(await worker.run(echo, value), value);
    });

    test('sends back a view of a buffer as its bytes alone', () async {
      if (skipped()) {
        return;
      }
      final bytes = await worker.run(viewOfBytes, 300);
      expect(bytes, hasLength(300));
      expect(bytes.buffer.lengthInBytes, 300);
      expect(bytes[299], 299 % 256);
    });

    test('runs calls side by side, each its own worker', () async {
      if (skipped()) {
        return;
      }
      final answers = await Future.wait([
        for (var i = 0; i < 4; i++) worker.run(echo, i),
      ]);
      expect(answers, [0, 1, 2, 3]);
    });

    test("throws its task's error by the code it names", () async {
      if (skipped()) {
        return;
      }
      await expectLater(
        worker.run(refuses, 'tooShort'),
        throwsA(isA<Refused>().having((r) => r.reason, 'reason', 'tooShort')),
      );
    });

    test('fails plainly where no code is named, saying nothing of the '
        "error's message", () async {
      if (skipped()) {
        return;
      }
      await expectLater(
        worker.run(crashes, 'the secret'),
        throwsA(
          isA<WorkerFailed>().having(
            (failed) => failed.reason,
            'reason',
            isNot(contains('secret')),
          ),
        ),
      );
    });

    test('fails plainly where its build is missing', () async {
      if (skipped()) {
        return;
      }
      await expectLater(
        const WebWorkerScript(name: 'no_such_worker').run(echo, 1),
        throwsA(isA<WorkerFailed>()),
      );
    });

    test('refuses a name that is no build of its folder', () async {
      if (skipped()) {
        return;
      }
      await expectLater(
        const WebWorkerScript(name: '../elsewhere').run(echo, 1),
        throwsA(isA<WorkerFailed>()),
      );
    });
  });
}
