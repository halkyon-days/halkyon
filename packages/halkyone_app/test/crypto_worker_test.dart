@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:halkyone_app/src/password/data/account_crypto.dart';
import 'package:halkyone_app/src/password/data/task_account_crypto.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_browser/web_worker.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

/// The account's cryptography in the crypto worker (ADR 0046, D17), in a
/// real browser with sodium.js: `dart test -p firefox -c dart2wasm` (or
/// `-c dart2js`) after `tool/web_sodium.dart` and
/// `tool/web_workers.dart --tests` put the worker and sodium.js beside this
/// test (the README); skipped without them. The steps' results are checked
/// against the register in `register_interop_test.dart`, through the same
/// codecs; here, that the worker runs them at all, under each compiler.
void main() {
  const worker = WebWorkerScript(name: 'crypto_worker', sodium: true);
  final crypto = TaskAccountCrypto(worker);
  late String? missing;

  setUpAll(() async {
    final build = Uri.parse(worker.url).queryParameters['build'] == 'wasm'
        ? 'crypto_worker.wasm'
        : 'crypto_worker.dart.js';
    for (final file in [build, 'sodium.js']) {
      final response = await web.window.fetch(file.toJS).toDart;
      if (!response.ok) {
        missing =
            'no $file: run tool/web_sodium.dart, then '
            'tool/web_workers.dart --tests';
        return;
      }
    }
    missing = null;
  });

  bool skipped() {
    if (missing case final reason?) {
      markTestSkipped(reason);
    }
    return missing != null;
  }

  test("makes an account, and opens its keys with the password's "
      'unlock, each step in a worker of its own', () async {
    if (skipped()) {
      return;
    }
    final watch = Stopwatch()..start();
    final made = await crypto.newAccount('correct horse battery staple');
    final made_ = watch.elapsed;
    final unlock = await crypto.unlock(
      'correct horse battery staple',
      salt: Uint8List.sublistView(made.setup.salt),
      costs: made.setup.costs,
    );
    final unlocked = watch.elapsed - made_;
    final keys = await crypto.openKeys(
      unlock,
      made.setup.passwordKeys,
      encryptionPublicKey: Uint8List.sublistView(
        made.setup.encryptionPublicKey,
      ),
      signingPublicKey: Uint8List.sublistView(made.setup.signingPublicKey),
    );
    final opened = watch.elapsed - made_ - unlocked;
    expect(keys, made.keys);
    expect(made.phrase.split(' '), hasLength(greaterThanOrEqualTo(12)));
    // How long each takes in this browser, its worker's start included,
    // which a worker per call costs (D17).
    // ignore: avoid_print, the times are what this run is read for too.
    print('new account $made_, unlock $unlocked, open keys $opened');
  });

  test("answers SRP's challenge, its proof the register's to check", () async {
    if (skipped()) {
      return;
    }
    final made = await crypto.newAccount('correct horse battery staple');
    final unlock = await crypto.unlock(
      'correct horse battery staple',
      salt: Uint8List.sublistView(made.setup.salt),
      costs: made.setup.costs,
    );
    final answer = await crypto.answer(
      unlock,
      protocol.PasswordChallenge(
        challenge: protocol.UuidValue.fromString(
          '01994a3c-7b2e-7c00-8a1b-0123456789ab',
        ),
        salt: made.setup.salt,
        costs: made.setup.costs,
        // A B of the group's length: the register's own, in its test.
        serverValue: ByteData.sublistView(
          Uint8List(384)..[383] = 2,
        ),
      ),
      instanceUrl: 'https://learn.halkyon.eu/',
    );
    expect(answer.clientValue.lengthInBytes, 384);
    expect(answer.clientProof.lengthInBytes, 32);
    expect(answer.verifiesServer(ByteData(32)), isFalse);
  });

  test('refuses as the step refuses, a PasswordFailed', () async {
    if (skipped()) {
      return;
    }
    await expectLater(
      crypto.newAccount('short'),
      throwsA(
        isA<PasswordFailed>().having(
          (failed) => failed.problem,
          'problem',
          PasswordProblem.passwordTooShort,
        ),
      ),
    );
  });

  test(
    'fails a step whose worker never starts as PasswordProblem.failed',
    () async {
      final AccountCrypto lost = TaskAccountCrypto(
        const WebWorkerScript(name: 'no_such_worker', sodium: true),
      );
      await expectLater(
        lost.newAccount('correct horse battery staple'),
        throwsA(
          isA<PasswordFailed>().having(
            (failed) => failed.problem,
            'problem',
            PasswordProblem.failed,
          ),
        ),
      );
    },
  );
}
