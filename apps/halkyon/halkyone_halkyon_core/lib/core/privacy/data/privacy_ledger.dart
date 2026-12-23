import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:math' show Random;

import 'package:halkyone_core/halkyone_core.dart'
    show DocumentShelf, DocumentStorageException, StoredDocument;

/// The latest signed fact this device has seen about a studyset's privacy
/// (ADR 0019, the reading of 22 Oct): private with `keyId` since `at`, or
/// made readable at `at` (`keyId` null).
typedef TreeFact = ({int at, String? keyId});

/// A rewrite of a tree to another key that hasn't finished on this device:
/// the studyset at its top, the key it goes to (null: readable), and whether
/// it takes in readable rows nobody signed (only where the person made a
/// readable tree private; never a sweep's, the final reading of 22 Oct), as
/// it was begun, so a resumed one does no more than it was asked.
typedef PendingRewrite = ({String studysetId, String? keyId, bool adopt});

/// Where the device keeps what it has seen of the person's privacy: in their
/// folder, never synced, so the instance can't take it back by withholding
/// or replaying rows. A fake in tests.
abstract interface class PrivacyLedgerStore() {
  /// What was kept; null when nothing is, or it can't be read.
  Future<Map<String, Object?>?> read();

  /// Keeps [ledger] in place of what was kept.
  Future<void> write(Map<String, Object?> ledger);
}

/// [PrivacyLedgerStore] as `privacy.json` on the person's shelf. A ledger
/// that can't be read is set aside as `privacy.json.damaged-<ms>` and refused
/// with a [FormatException], never read as none: what it held may be all that
/// stands between a replayed row and a readable write. Set aside by writing
/// it under that name and deleting it after, as documents have no rename: a
/// crash between the two leaves both, and the next read sets it aside again.
class DocumentPrivacyLedgerStore(
  final DocumentShelf _shelf, {

  /// The time a damaged ledger is set aside at, in milliseconds.
  final int Function() now = _millisecondsNow,
}) implements PrivacyLedgerStore {
  static const _name = 'privacy.json';

  StoredDocument get _document => _shelf.document(_name);

  @override
  Future<Map<String, Object?>?> read() async {
    final String? text;
    try {
      text = await _document.read();
    } on DocumentStorageException {
      return null;
    }
    if (text == null) {
      return null;
    }
    try {
      return jsonDecode(text) as Map<String, Object?>;
    } on Object catch (error) {
      log(
        'What the device saw of privacy is unreadable',
        name: 'Privacy',
        error: error.runtimeType,
      );
      await _shelf.document('$_name.damaged-${now()}').write(text);
      await _document.delete();
      throw const FormatException('privacy.json is damaged');
    }
  }

  @override
  Future<void> write(Map<String, Object?> ledger) =>
      _document.write(jsonEncode(ledger));

  static int _millisecondsNow() => DateTime.now().millisecondsSinceEpoch;
}

/// [PrivacyLedgerStore] in memory, for tests.
class MemoryPrivacyLedgerStore() implements PrivacyLedgerStore {
  /// What is kept.
  Map<String, Object?>? kept;

  @override
  Future<Map<String, Object?>?> read() async => kept;

  @override
  Future<void> write(Map<String, Object?> ledger) async =>
      kept = jsonDecode(jsonEncode(ledger)) as Map<String, Object?>;
}

/// What this device has seen of the person's privacy (ADR 0019, the reading
/// of 22 Oct), which the instance can't take back: the latest signed fact
/// about each studyset's privacy, the key each item was last seen sealed
/// with, whether its tags and settings were sealed once, the highest
/// settings counter seen, and the rewrites still to finish. Only ever moves
/// forward, but by this device's own changes.
class PrivacyLedger(final PrivacyLedgerStore _store) {
  final _facts = <String, TreeFact>{};
  final _items = <String, String>{};
  final _pending = <PendingRewrite>[];
  var _personalSealed = false;
  final _settingsFrontier = <String, Map<String, int>>{};
  final _foldedSettings = <String>{};
  String? _deviceId;
  bool? _registerHasKeys;
  var _keysSeen = false;

  /// Whether what was kept couldn't be read: until the keys are opened
  /// again, which brings the signed records back, this device writes
  /// nothing private (the short reading of 22 Oct).
  bool damaged = false;

  Future<void>? _saving;
  var _dirty = false;

  /// Reads what was kept; once, before anything else.
  Future<void> open() async {
    final Map<String, Object?>? kept;
    try {
      kept = await _store.read();
    } on FormatException {
      damaged = true;
      return;
    }
    if (kept == null) {
      return;
    }
    if (kept['facts'] case final Map<String, Object?> facts) {
      for (final MapEntry(:key, :value) in facts.entries) {
        if (value case {'at': final int at, 'key': final String? keyId}) {
          _facts[key] = (at: at, keyId: keyId);
        }
      }
    }
    if (kept['items'] case final Map<String, Object?> items) {
      for (final MapEntry(:key, :value) in items.entries) {
        if (value case final String keyId) {
          _items[key] = keyId;
        }
      }
    }
    if (kept['pending'] case final List<Object?> pending) {
      for (final item in pending) {
        if (item case {'studyset': final String id, 'key': final String? key}) {
          _pending.add((
            studysetId: id,
            keyId: key,
            adopt: item['adopt'] == true,
          ));
        }
      }
    }
    _personalSealed = kept['personalSealed'] == true;
    Map<String, int> vectorOf(Map<String, Object?> vector) => {
      for (final MapEntry(:key, :value) in vector.entries)
        if (value case final int counter) key: counter,
    };
    if (kept['settingsFrontier'] case final Map<String, Object?> rows) {
      for (final MapEntry(key: row, :value) in rows.entries) {
        if (value case final Map<String, Object?> vector) {
          _settingsFrontier[row] = vectorOf(vector);
        }
      }
    }
    if (kept['foldedSettings'] case final List<Object?> folded) {
      _foldedSettings.addAll(folded.whereType<String>());
    }
    _deviceId = kept['device'] as String?;
    // A no kept by an earlier version is asked again.
    _registerHasKeys = kept['registerHasKeys'] == true ? true : null;
    _keysSeen = kept['keysSeen'] == true;
  }

  /// The latest signed fact seen about [studysetId]'s privacy.
  TreeFact? factOf(String studysetId) => _facts[studysetId];

  /// Keeps [fact] about [studysetId] if it is later than the one kept;
  /// whether it was.
  bool learnFact(String studysetId, TreeFact fact) {
    final known = _facts[studysetId];
    if (known != null && known.at >= fact.at) {
      return false;
    }
    _facts[studysetId] = fact;
    _changed();
    return true;
  }

  /// Every studyset a fact is kept about.
  Iterable<String> get studysetsWithFacts => _facts.keys;

  /// The key [item] (`card:<id>`, `studyset:<id>`, …) was last seen sealed
  /// with; null for one never seen sealed, or released.
  String? keyOfItem(String item) => _items[item];

  /// Keeps that [item] was seen sealed with [keyId].
  void sealedWith(String item, String keyId) {
    if (_items[item] != keyId) {
      _items[item] = keyId;
      _changed();
    }
  }

  /// Forgets [item]'s key: this device made it readable, or a signed
  /// record ended its key.
  void release(String item) {
    if (_items.remove(item) != null) {
      _changed();
    }
  }

  /// Forgets every item kept under one of [keyIds]: a signed record made
  /// their tree readable.
  void releaseKeys(Set<String> keyIds) {
    final before = _items.length;
    _items.removeWhere((_, keyId) => keyIds.contains(keyId));
    if (_items.length != before) {
      _changed();
    }
  }

  /// Whether this device sealed the person's readable tags and settings
  /// once their personal key existed, after which a readable one is no
  /// longer trusted.
  bool get personalSealed => _personalSealed;

  set personalSealed(bool sealed) {
    if (_personalSealed != sealed) {
      _personalSealed = sealed;
      _changed();
    }
  }

  /// This device's own name in the settings' version vectors: random, made
  /// once.
  String get deviceId {
    if (_deviceId case final id?) {
      return id;
    }
    final random = Random.secure();
    _deviceId = base64Url
        .encode([for (var i = 0; i < 9; i++) random.nextInt(256)])
        .replaceAll('=', '');
    _changed();
    return _deviceId!;
  }

  /// The newest versions of the person's settings this device has seen (the
  /// final reading of 22 Oct): each row's vector (each device's count of
  /// writes) that no other seen vector is newer than. Two rows written at
  /// once on two devices are both here; a row folded into another, or
  /// written over, is not.
  Map<String, Map<String, int>> get settingsFrontier => {
    for (final MapEntry(:key, :value) in _settingsFrontier.entries)
      key: Map.unmodifiable(value),
  };

  /// Keeps that the settings row [rowId] was seen at [vector]: it joins the
  /// newest, and every vector it is newer than leaves them.
  void sawSettingsVersion(String rowId, Map<String, int> vector) {
    final own = _settingsFrontier[rowId];
    if (own != null && _sameVector(own, vector)) {
      return;
    }
    _settingsFrontier
      ..removeWhere((_, seen) => isOlderVersion(seen, than: vector))
      ..[rowId] = {...vector};
    _changed();
  }

  /// Whether [vector] is older than [than]: no count higher, and one lower.
  static bool isOlderVersion(
    Map<String, int> vector, {
    required Map<String, int> than,
  }) {
    final devices = {...vector.keys, ...than.keys};
    return devices.every((d) => (vector[d] ?? 0) <= (than[d] ?? 0)) &&
        devices.any((d) => (vector[d] ?? 0) < (than[d] ?? 0));
  }

  static bool _sameVector(Map<String, int> a, Map<String, int> b) {
    final devices = {...a.keys, ...b.keys};
    return devices.every((d) => (a[d] ?? 0) == (b[d] ?? 0));
  }

  /// Whether the settings row [rowId] was folded away here, so never read
  /// again, whatever the instance hands back (the final reading of 22 Oct).
  bool foldedSettings(String rowId) => _foldedSettings.contains(rowId);

  /// Keeps that the settings row [rowId] was folded away here.
  void foldSettings(String rowId) {
    if (_foldedSettings.add(rowId)) {
      _changed();
    }
  }

  /// True once the register said the account has keys; null until then (a
  /// no is never kept, the final reading of 22 Oct).
  bool? get registerHasKeys => _registerHasKeys;

  set registerHasKeys(bool? has) {
    if (has != _registerHasKeys) {
      _registerHasKeys = has;
      _changed();
    }
  }

  /// Whether this device ever saw the person's key rows: from then on the
  /// account has keys here, whatever the instance withholds later (the
  /// final reading of 22 Oct).
  bool get keysSeen => _keysSeen;

  set keysSeen(bool seen) {
    if (seen && !_keysSeen) {
      _keysSeen = true;
      _changed();
    }
  }

  /// The rewrites still to finish here, oldest first.
  List<PendingRewrite> get pending => List.unmodifiable(_pending);

  /// Keeps that [rewrite] is under way, in place of any for its studyset.
  void begin(PendingRewrite rewrite) {
    _pending
      ..removeWhere((p) => p.studysetId == rewrite.studysetId)
      ..add(rewrite);
    _changed();
  }

  /// Forgets [rewrite]: it finished.
  void finish(PendingRewrite rewrite) {
    if (_pending.remove(rewrite)) {
      _changed();
    }
  }

  /// Writes what changed, if anything did; done after each change anyway,
  /// one write at a time.
  Future<void> flush() async {
    while (_saving != null) {
      await _saving;
    }
    if (_dirty) {
      await _save();
    }
  }

  void _changed() {
    _dirty = true;
    _saving ??= _save().whenComplete(() => _saving = null);
  }

  Future<void> _save() async {
    // Changes made while writing are written next.
    while (_dirty) {
      _dirty = false;
      try {
        await _store.write({
          'facts': {
            for (final MapEntry(:key, :value) in _facts.entries)
              key: {'at': value.at, 'key': value.keyId},
          },
          'items': _items,
          'pending': [
            for (final p in _pending)
              {'studyset': p.studysetId, 'key': p.keyId, 'adopt': p.adopt},
          ],
          'personalSealed': _personalSealed,
          'settingsFrontier': _settingsFrontier,
          'foldedSettings': [..._foldedSettings],
          'device': ?_deviceId,
          'registerHasKeys': ?_registerHasKeys,
          'keysSeen': _keysSeen,
        });
      } on Object catch (error) {
        log(
          'What the device saw of privacy was not kept',
          name: 'Privacy',
          error: error.runtimeType,
        );
        // Written with the next change, or the next flush (the final
        // reading of 22 Oct).
        _dirty = true;
        return;
      }
    }
  }
}
