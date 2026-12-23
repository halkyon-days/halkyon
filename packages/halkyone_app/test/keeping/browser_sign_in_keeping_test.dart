import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_browser/halkyone_browser.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:serverpod_auth_core_flutter/serverpod_auth_core_flutter.dart';

/// Seals a text by marking it with its name and the key's generation, and
/// opens only what it marked with the key it holds now; as the browser's,
/// a key forgotten is made anew on the next seal.
class _MarkingSealer() implements TextSealer {
  int _key = 0;
  bool forgotten = false;

  /// Makes what was sealed before unreadable, as another key would.
  void lose() => _key++;

  String _mark(String name) => 'sealed:$_key:$name:';

  @override
  Future<String> seal(String name, String text) async {
    forgotten = false;
    return '${_mark(name)}$text';
  }

  @override
  Future<String?> open(String name, String sealed) async =>
      !forgotten && sealed.startsWith(_mark(name))
      ? sealed.substring(_mark(name).length)
      : null;

  @override
  Future<void> forget() async {
    forgotten = true;
    _key++;
  }
}

AuthSuccess _session(String token) => AuthSuccess(
  authStrategy: 'session',
  token: token,
  authUserId: UuidValue.withValidation('0191f0c4-1111-7000-8000-000000000001'),
  scopeNames: {},
);

AccountWait _wait(String pass) =>
    AccountWait(pass: pass, words: const ['a', 'b', 'c', 'd'], handle: 'anna');

UnlockedAccountKeys _keys(int byte) => UnlockedAccountKeys(
  encryptionPublicKey: Uint8List(32)..fillRange(0, 32, byte),
  encryptionSecretKey: Uint8List(32)..fillRange(0, 32, byte),
  signingPublicKey: Uint8List(32)..fillRange(0, 32, byte),
  signingSecretKey: Uint8List(64)..fillRange(0, 64, byte),
);

/// *Keep me signed in* in the browser (Halkyon's ADR 0046, D12, D14): the
/// session and the account's keys held in memory, and sealed on the
/// device's shelf as well while the person keeps them.
void main() {
  late MemoryDocumentShelf shelf;
  late _MarkingSealer sealer;
  late BrowserSignInKeeping keeping;

  /// The keeping of the page loaded anew: nothing in memory, the shelf and
  /// the browser's key as they were.
  BrowserSignInKeeping reloaded() => BrowserSignInKeeping(shelf, sealer);

  setUp(() {
    shelf = MemoryDocumentShelf();
    sealer = _MarkingSealer();
    keeping = reloaded();
  });

  test('is offered, and not kept to start with', () async {
    expect(keeping.offered, isTrue);
    expect(await keeping.kept(), isFalse);
  });

  group('while not kept', () {
    test('holds the session and the keys for this page alone', () async {
      await keeping.session.set(_session('t1'));
      await keeping.accountKeys.keep('person-1', _keys(1));

      expect((await keeping.session.get())?.token, 't1');
      expect(await keeping.accountKeys.read('person-1'), _keys(1));

      final next = reloaded();
      expect(await next.session.get(), isNull);
      expect(await next.accountKeys.read('person-1'), isNull);
      expect(await next.kept(), isFalse);
    });

    test('writes nothing to the shelf', () async {
      await keeping.session.set(_session('t1'));
      await keeping.accountKeys.keep('person-1', _keys(1));
      await keeping.waits.keep(_wait('p1'));

      for (final name in [
        'keep_signed_in.json',
        'session.sealed',
        'account_keys.sealed',
        'account_wait.sealed',
      ]) {
        expect(await shelf.document(name).read(), isNull, reason: name);
      }
    });
  });

  group('once kept', () {
    test('keeps what memory held, sealed, for the page loaded anew', () async {
      await keeping.session.set(_session('t1'));
      await keeping.accountKeys.keep('person-1', _keys(1));

      await keeping.keep(kept: true);

      expect(
        await shelf.document('session.sealed').read(),
        startsWith('sealed:0:session:'),
      );
      expect(
        await shelf.document('account_keys.sealed').read(),
        startsWith('sealed:0:account_keys:'),
      );
      final next = reloaded();
      expect(await next.kept(), isTrue);
      expect((await next.session.get())?.token, 't1');
      expect(await next.accountKeys.read('person-1'), _keys(1));
    });

    test('keeps what is set later, a refreshed session too', () async {
      await keeping.keep(kept: true);

      await keeping.session.set(_session('t1'));
      await keeping.accountKeys.keep('person-1', _keys(1));
      await keeping.session.set(_session('t2'));

      final next = reloaded();
      expect((await next.session.get())?.token, 't2');
      expect(await next.accountKeys.read('person-1'), _keys(1));
    });

    test("keeps one person's keys, another's taking their place", () async {
      await keeping.keep(kept: true);
      await keeping.accountKeys.keep('person-1', _keys(1));
      await keeping.accountKeys.keep('person-2', _keys(2));

      final next = reloaded();
      expect(await next.accountKeys.read('person-1'), isNull);
      expect(await next.accountKeys.read('person-2'), _keys(2));
    });

    test("forgetting everyone's keys but a person's forgets the kept ones "
        'unless they are theirs', () async {
      await keeping.keep(kept: true);
      await keeping.accountKeys.keep('person-1', _keys(1));

      await keeping.accountKeys.forgetAllBut('person-1');
      expect(await reloaded().accountKeys.read('person-1'), _keys(1));

      await keeping.accountKeys.forgetAllBut('person-2');
      expect(await keeping.accountKeys.read('person-1'), isNull);
      expect(await reloaded().accountKeys.read('person-1'), isNull);
      expect(await shelf.document('account_keys.sealed').read(), isNull);
    });

    test('signing out ends keeping: the sealed copies and the key are '
        'forgotten', () async {
      await keeping.keep(kept: true);
      await keeping.session.set(_session('t1'));
      await keeping.accountKeys.keep('person-1', _keys(1));

      await keeping.session.set(null);

      expect(await keeping.kept(), isFalse);
      expect(sealer.forgotten, isTrue);
      for (final name in [
        'keep_signed_in.json',
        'session.sealed',
        'account_keys.sealed',
      ]) {
        expect(await shelf.document(name).read(), isNull, reason: name);
      }
      expect(await keeping.session.get(), isNull);
    });

    test(
      'a sealed copy that no longer opens is no session and no keys',
      () async {
        await keeping.keep(kept: true);
        await keeping.session.set(_session('t1'));
        await keeping.accountKeys.keep('person-1', _keys(1));
        sealer.lose();

        final next = reloaded();
        expect(await next.session.get(), isNull);
        expect(await next.accountKeys.read('person-1'), isNull);
      },
    );
  });

  test('turned off, deletes the sealed copies and forgets the key, while '
      'this page still holds the session', () async {
    await keeping.keep(kept: true);
    await keeping.session.set(_session('t1'));
    await keeping.accountKeys.keep('person-1', _keys(1));

    await keeping.keep(kept: false);

    expect(await keeping.kept(), isFalse);
    expect(sealer.forgotten, isTrue);
    expect(await shelf.document('session.sealed').read(), isNull);
    expect(await shelf.document('account_keys.sealed').read(), isNull);
    expect((await keeping.session.get())?.token, 't1');
    expect(await keeping.accountKeys.read('person-1'), _keys(1));
    expect(await reloaded().session.get(), isNull);
  });

  test('kept again after being turned off, keeps anew', () async {
    await keeping.keep(kept: true);
    await keeping.keep(kept: false);
    await keeping.session.set(_session('t1'));

    await keeping.keep(kept: true);

    expect((await reloaded().session.get())?.token, 't1');
  });

  group("an account's wait (Halkyon's ADR 0021, D31)", () {
    test('is held for this page alone while not kept', () async {
      await keeping.waits.keep(_wait('p1'));

      expect(await keeping.waits.read(), _wait('p1'));
      expect(await reloaded().waits.read(), isNull);
    });

    test('is kept sealed as the session is, while kept', () async {
      await keeping.keep(kept: true);
      await keeping.waits.keep(_wait('p1'));

      expect(
        await shelf.document('account_wait.sealed').read(),
        startsWith('sealed:0:account_wait:'),
      );
      expect(await reloaded().waits.read(), _wait('p1'));
    });

    test('ending it ends keeping, as signing out does', () async {
      await keeping.keep(kept: true);
      await keeping.waits.keep(_wait('p1'));

      await keeping.waits.keep(null);

      expect(await keeping.kept(), isFalse);
      expect(sealer.forgotten, isTrue);
      expect(await shelf.document('account_wait.sealed').read(), isNull);
    });

    test('a sealed copy that no longer opens is no wait', () async {
      await keeping.keep(kept: true);
      await keeping.waits.keep(_wait('p1'));
      sealer.lose();

      expect(await reloaded().waits.read(), isNull);
    });
  });

  group('the choice made at signing in', () {
    test('ticked, keeps the session once the sign-in sets it, with the keys '
        'kept before', () async {
      keeping.choose(kept: true);
      await keeping.accountKeys.keep('person-1', _keys(1));
      expect(await keeping.kept(), isFalse, reason: 'not before signing in');

      await keeping.session.set(_session('t1'));

      expect(await keeping.kept(), isTrue);
      final next = reloaded();
      expect((await next.session.get())?.token, 't1');
      expect(await next.accountKeys.read('person-1'), _keys(1));
    });

    test(
      'ticked, keeps a wait the sign-in meets in place of a session',
      () async {
        keeping.choose(kept: true);

        await keeping.waits.keep(_wait('p1'));

        expect(await keeping.kept(), isTrue);
        expect(await reloaded().waits.read(), _wait('p1'));
      },
    );

    test('unticked, ends what was kept before', () async {
      await keeping.keep(kept: true);
      await keeping.session.set(_session('t1'));
      keeping.choose(kept: false);

      await keeping.session.set(_session('t2'));

      expect(await keeping.kept(), isFalse);
      expect(await reloaded().session.get(), isNull);
      expect((await keeping.session.get())?.token, 't2');
    });

    test(
      'is applied once: the session refreshed later follows the switch',
      () async {
        keeping.choose(kept: true);
        await keeping.session.set(_session('t1'));
        await keeping.keep(kept: false);

        await keeping.session.set(_session('t2'));

        expect(await keeping.kept(), isFalse);
        expect(await reloaded().session.get(), isNull);
      },
    );

    test(
      'taken back, as a sheet closed without signing in, is no choice',
      () async {
        keeping
          ..choose(kept: true)
          ..choose(kept: null);

        await keeping.session.set(_session('t1'));

        expect(await keeping.kept(), isFalse);
      },
    );

    test("a browser refusing to keep it doesn't fail the sign-in", () async {
      final refusing = BrowserSignInKeeping(_RefusingShelf(), sealer)
        ..choose(kept: true);

      await refusing.session.set(_session('t1'));

      expect((await refusing.session.get())?.token, 't1');
    });
  });

  group("an app's own text, kept as the session is (ADR 0046, D16)", () {
    test('is held for this page alone while not kept', () async {
      await keeping.text('jellyfin').write('token-1');

      expect(await keeping.text('jellyfin').read(), 'token-1');
      expect(await shelf.document('jellyfin.sealed').read(), isNull);
      expect(await reloaded().text('jellyfin').read(), isNull);
    });

    test('is sealed while kept, for the page loaded anew', () async {
      await keeping.text('jellyfin').write('token-1');
      await keeping.keep(kept: true);

      expect(
        await shelf.document('jellyfin.sealed').read(),
        startsWith('sealed:0:jellyfin:'),
      );
      expect(await reloaded().text('jellyfin').read(), 'token-1');

      await keeping.text('jellyfin').write('token-2');
      expect(await reloaded().text('jellyfin').read(), 'token-2');
    });

    test('goes from the shelf as keeping ends, by signing out too', () async {
      await keeping.session.set(_session('t1'));
      await keeping.text('jellyfin').write('token-1');
      await keeping.keep(kept: true);

      await keeping.session.set(null);

      expect(await shelf.document('jellyfin.sealed').read(), isNull);
      expect(await reloaded().text('jellyfin').read(), isNull);
    });
  });
}

/// A shelf whose every write the browser refuses.
final class _RefusingShelf() implements DocumentShelf {
  final _shelf = MemoryDocumentShelf();

  @override
  StoredDocument document(String name) => _Refusing(_shelf.document(name));

  @override
  DocumentShelf shelf(String name) => _shelf.shelf(name);

  @override
  Future<List<String>> shelves() => _shelf.shelves();

  @override
  Future<void> deleteShelf(String name) => _shelf.deleteShelf(name);
}

final class _Refusing(final StoredDocument _document)
    implements StoredDocument {
  @override
  Future<String?> read() => _document.read();

  @override
  Future<void> write(String text) async =>
      throw DocumentStorageException('Refused');

  @override
  Future<void> delete() => _document.delete();
}
