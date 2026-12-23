import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_app/src/auth/data/account_wait_store.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/keeping/sign_in_keeping.dart';
import 'package:halkyone_app/src/password/data/account_key_store.dart';
import 'package:halkyone_browser/halkyone_browser.dart';
import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:serverpod_auth_core_flutter/serverpod_auth_core_flutter.dart';

/// [SignInKeeping] in a browser (ADR 0046, D14, D15): the session
/// ([session]), the account's keys ([accountKeys]) and its wait ([waits])
/// are held in memory, and while kept, also on [_shelf], sealed by
/// [_sealer] (`WebCryptoSealer`), with a plain mark saying that they are. A
/// page loaded anew finds them there; one not kept has nothing to find. The
/// choice belongs to the session it was made for: signing out
/// ([ClientAuthSuccessStorage.set] with null) or the wait ending
/// ([AccountWaitStore.keep] with null) ends it. An app keeps texts of its
/// own beside them ([text]).
final class BrowserSignInKeeping(
  final DocumentShelf _shelf,
  final TextSealer _sealer,
) implements SignInKeeping {
  final _queue = SerialQueue();

  /// The box of the sign-in under way ([choose]).
  bool? _chosen;

  late final _session = _Held<AuthSuccess>(
    SealedDocument(_shelf.document('session.sealed'), 'session', _sealer),
    encode: (session) => session.toJson(),
    decode: (json) => AuthSuccess.fromJson(json! as Map<String, dynamic>),
  );

  late final _wait = _Held<AccountWait>(
    SealedDocument(
      _shelf.document('account_wait.sealed'),
      'account_wait',
      _sealer,
    ),
    encode: (wait) => wait.toJson(),
    decode: AccountWait.fromJson,
  );

  /// One person's keys, the last kept: a browser holds one person at a time
  /// (D11).
  late final _keys = _Held<(String, UnlockedAccountKeys)>(
    SealedDocument(
      _shelf.document('account_keys.sealed'),
      'account_keys',
      _sealer,
    ),
    encode: (kept) => {'person': kept.$1, 'keys': kept.$2.toJson()},
    decode: (json) => switch (json) {
      {
        'person': final String person,
        'keys': final Map<String, Object?> keys,
      } =>
        (person, UnlockedAccountKeys.fromJson(keys)),
      _ => throw const FormatException('Not account keys'),
    },
  );

  /// The app's own texts ([text]), by name.
  final _texts = <String, _Held<String>>{};

  List<_Held<Object>> get _held => [_session, _wait, _keys, ..._texts.values];

  /// A text of the app's own kept as the session is (D16: Halkyon's
  /// Jellyfin sign-in): in memory, and while kept sealed as
  /// `<name>.sealed`; ended with it. One [KeptText] per name.
  KeptText text(String name) => _KeptText(
    this,
    _texts[name] ??= _Held<String>(
      SealedDocument(_shelf.document('$name.sealed'), name, _sealer),
      encode: (text) => text,
      decode: (json) => json! as String,
    ),
  );

  /// Where Serverpod keeps the session on this page.
  late final ClientAuthSuccessStorage session = _KeptSession(this);

  /// Where the account's keys are kept on this page (ADR 0017).
  late final AccountKeyStore accountKeys = _KeptAccountKeys(this);

  /// Where an account's wait is kept on this page (Halkyon's ADR
  /// 0021, D31).
  late final AccountWaitStore waits = _KeptWait(this);

  StoredDocument get _mark => _shelf.document('keep_signed_in.json');

  @override
  bool get offered => true;

  @override
  Future<bool> kept() => _queue.run(_isKept);

  Future<bool> _isKept() async => await _mark.read() != null;

  @override
  Future<void> keep({required bool kept}) =>
      _queue.run(() => _keepNow(kept: kept));

  @override
  void choose({required bool? kept}) => _chosen = kept;

  /// The sign-in's choice, taken as a session or a wait is set, before
  /// anything queued: a sheet closing after its sign-in takes nothing back.
  bool? _takeChoice() {
    final chosen = _chosen;
    _chosen = null;
    return chosen;
  }

  Future<void> _keepNow({required bool kept}) async {
    if (!kept) {
      await _forget();
      return;
    }
    for (final held in _held) {
      await held.load();
    }
    await _mark.write('{"kept":true}');
    for (final held in _held) {
      await held.write();
    }
  }

  /// Deletes what is kept and forgets the key; memory keeps what it holds.
  Future<void> _forget() async {
    await _mark.delete();
    for (final held in _held) {
      await held.deleteKept();
    }
    await _sealer.forget();
  }

  /// After [held] was set to something: the sign-in's choice applied, or
  /// it kept where keeping is on. A browser refusing is logged alone: the
  /// session or the wait holds in memory all the same.
  Future<void> _afterSet(_Held<Object> held, {required bool? chosen}) async {
    try {
      if (chosen != null) {
        await _keepNow(kept: chosen);
      } else if (await _isKept()) {
        await held.write();
      }
    } on Object catch (error) {
      // Its type only: never what was kept.
      log('Keeping failed: ${error.runtimeType}', name: 'Keeping');
    }
  }
}

/// A value held in memory, and its sealed copy in [_document] while kept.
final class _Held<T extends Object>(
  final StoredDocument _document, {
  required final Object? Function(T value) encode,
  required final T Function(Object? json) decode,
}) {
  T? value;
  bool _read = false;

  /// Takes the sealed copy into memory, once, where memory holds nothing.
  Future<void> load() async {
    if (_read) {
      return;
    }
    _read = true;
    final kept = await _document.read();
    if (kept == null || value != null) {
      return;
    }
    try {
      value = decode(jsonDecode(kept));
    } on Object catch (error) {
      // Its type only: never what was kept.
      log('Unreadable kept value: ${error.runtimeType}', name: 'Keeping');
    }
  }

  /// [value] in memory alone, the sealed copy to follow.
  void hold(T? value) {
    this.value = value;
    _read = true;
  }

  /// Seals what memory holds, or deletes the copy where it holds nothing.
  Future<void> write() async => switch (value) {
    final value? => await _document.write(jsonEncode(encode(value))),
    null => await _document.delete(),
  };

  Future<void> deleteKept() => _document.delete();
}

/// A text [BrowserSignInKeeping.text] keeps.
abstract interface class KeptText() {
  /// What was kept; null for nothing.
  Future<String?> read();

  /// Keeps [text] in place of what was kept; null keeps nothing.
  Future<void> write(String? text);
}

final class _KeptText(
  final BrowserSignInKeeping _keeping,
  final _Held<String> _held,
) implements KeptText {
  @override
  Future<String?> read() => _keeping._queue.run(() async {
    await _held.load();
    return _held.value;
  });

  @override
  Future<void> write(String? text) => _keeping._queue.run(() async {
    _held.hold(text);
    if (await _keeping._isKept()) {
      await _held.write();
    }
  });
}

final class _KeptSession(final BrowserSignInKeeping _keeping)
    implements ClientAuthSuccessStorage {
  @override
  Future<AuthSuccess?> get() => _keeping._queue.run(() async {
    await _keeping._session.load();
    return _keeping._session.value;
  });

  @override
  Future<void> set(AuthSuccess? data) {
    final chosen = _keeping._takeChoice();
    return _keeping._queue.run(() async {
      _keeping._session.hold(data);
      if (data == null) {
        await _keeping._forget();
      } else {
        await _keeping._afterSet(_keeping._session, chosen: chosen);
      }
    });
  }
}

final class _KeptWait(final BrowserSignInKeeping _keeping)
    implements AccountWaitStore {
  @override
  Future<AccountWait?> read() => _keeping._queue.run(() async {
    await _keeping._wait.load();
    return _keeping._wait.value;
  });

  @override
  Future<void> keep(AccountWait? wait) {
    final chosen = _keeping._takeChoice();
    return _keeping._queue.run(() async {
      _keeping._wait.hold(wait);
      if (wait == null) {
        await _keeping._forget();
      } else {
        await _keeping._afterSet(_keeping._wait, chosen: chosen);
      }
    });
  }
}

final class _KeptAccountKeys(final BrowserSignInKeeping _keeping)
    implements AccountKeyStore {
  @override
  Future<void> keep(String person, UnlockedAccountKeys keys) =>
      _keeping._queue.run(() async {
        _keeping._keys.hold((person, keys));
        if (await _keeping._isKept()) {
          await _keeping._keys.write();
        }
      });

  @override
  Future<UnlockedAccountKeys?> read(String person) =>
      _keeping._queue.run(() async {
        await _keeping._keys.load();
        return switch (_keeping._keys.value) {
          (final kept, final keys) when kept == person => keys,
          _ => null,
        };
      });

  @override
  Future<void> forgetAllBut(String? person) => _keeping._queue.run(() async {
    await _keeping._keys.load();
    if (_keeping._keys.value case (final kept, _) when kept != person) {
      _keeping._keys.hold(null);
      await _keeping._keys.write();
    }
  });
}
