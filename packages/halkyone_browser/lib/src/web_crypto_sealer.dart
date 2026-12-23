import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:halkyone_browser/src/sealed_document.dart';
import 'package:web/web.dart' as web;

/// Seals with the browser's own key (ADR 0046, D14): AES-GCM of 256 bits,
/// made by WebCrypto as not extractable and kept as itself in the IndexedDB
/// database it is opened on, so that no script ever reads its bytes. Made
/// at the first sealing; each sealing takes a fresh IV of 12 bytes, and the
/// name is bound in as additional data.
class WebCryptoSealer._(final web.IDBDatabase _database, web.CryptoKey? _key)
    implements TextSealer {
  web.CryptoKey? _key = _key;

  /// The sealer of the database [name], made on first use.
  static Future<WebCryptoSealer> load(String name) async {
    final request = web.window.indexedDB.open(name, 1);
    request.onupgradeneeded = ((web.Event _) {
      final database = request.result! as web.IDBDatabase;
      if (!database.objectStoreNames.contains(_store)) {
        database.createObjectStore(_store);
      }
    }).toJS;
    final database = (await _completion(request))! as web.IDBDatabase;
    final kept = await _completion(
      database.transaction(_store.toJS).objectStore(_store).get(_entry.toJS),
    );
    return WebCryptoSealer._(
      database,
      kept.isUndefinedOrNull ? null : kept! as web.CryptoKey,
    );
  }

  static const _store = 'keys';
  static const _entry = 'keeping';
  static const _version = 1;

  /// The key, once made: for the test that it isn't extractable alone.
  web.CryptoKey? get keyForTests => _key;

  @override
  Future<String> seal(String name, String text) async {
    final key = _key ??= await _made();
    // Filled on the JavaScript side, then read: under dart2wasm `toJS`
    // copies a Uint8List, so filling its copy would leave the IV all zeros.
    final random = JSUint8Array.withLength(12);
    web.window.crypto.getRandomValues(random);
    final iv = random.toDart;
    final data = await web.window.crypto.subtle
        .encrypt(_algorithm(iv, name), key, utf8.encode(text).toJS)
        .toDart;
    return jsonEncode({
      'v': _version,
      'iv': base64Encode(iv),
      'data': base64Encode((data! as JSArrayBuffer).toDart.asUint8List()),
    });
  }

  @override
  Future<String?> open(String name, String sealed) async {
    final key = _key;
    if (key == null) {
      return null;
    }
    try {
      if (jsonDecode(sealed)
          case {
            'v': final int version,
            'iv': final String iv,
            'data': final String data,
          }
          when version == _version) {
        final text = await web.window.crypto.subtle
            .decrypt(
              _algorithm(base64Decode(iv), name),
              key,
              base64Decode(data).toJS,
            )
            .toDart;
        return utf8.decode((text! as JSArrayBuffer).toDart.asUint8List());
      }
      return null;
    } on Object {
      // Not sealed text, another name or key, or altered: AES-GCM refuses
      // what it didn't seal as it is.
      return null;
    }
  }

  @override
  Future<void> forget() async {
    _key = null;
    await _written((store) => store.delete(_entry.toJS));
  }

  Future<web.CryptoKey> _made() async {
    final key =
        (await web.window.crypto.subtle
                .generateKey(
                  {'name': 'AES-GCM', 'length': 256}.jsify()!,
                  false,
                  ['encrypt'.toJS, 'decrypt'.toJS].toJS,
                )
                .toDart)!
            as web.CryptoKey;
    // Kept as itself: IndexedDB stores the key object, not its bytes.
    await _written((store) => store.put(key, _entry.toJS));
    return key;
  }

  static JSObject _algorithm(Uint8List iv, String name) =>
      {
            'name': 'AES-GCM',
            'iv': iv.toJS,
            'additionalData': utf8.encode(name).toJS,
          }.jsify()!
          as JSObject;

  Future<void> _written(
    web.IDBRequest Function(web.IDBObjectStore store) change,
  ) {
    final transaction = _database.transaction(_store.toJS, 'readwrite');
    final done = Completer<void>();
    transaction
      ..oncomplete = ((web.Event _) => done.complete()).toJS
      ..onerror = ((web.Event _) => done.completeError(
        StateError(
          "IndexedDB couldn't keep the key: "
          '${transaction.error?.message}',
        ),
      )).toJS;
    change(transaction.objectStore(_store));
    return done.future;
  }

  static Future<JSAny?> _completion(web.IDBRequest request) {
    final done = Completer<JSAny?>();
    request
      ..onsuccess = ((web.Event _) => done.complete(request.result)).toJS
      ..onerror = ((web.Event _) => done.completeError(
        StateError('IndexedDB: ${request.error?.message}'),
      )).toJS;
    return done.future;
  }
}
