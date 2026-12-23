import 'dart:developer';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/content_key_gateway.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/content_key_id.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy_ledger.dart';

/// The person's data keys on this device (ADR 0019): each private
/// studyset's and their personal key, sealed to their account and synced,
/// opened here with the account's keys. Without those keys on the device (an
/// account signed in without its password here, or one that has none yet,
/// D8) nothing opens and nothing new is made private.
///
/// What a key is for is its sealed ID's to say ([ContentKeyId]), never its
/// row's: so the keys that open are also the signed facts about which
/// studysets are private ([ledger] keeps the latest seen of each), and the
/// instance can neither relabel a key nor make one up (the reading of 22
/// Oct).
class ContentKeys(
  final ContentKeyGateway _gateway,

  /// Seals and opens with the keys; [ContentKeys] owns it.
  final ContentCipher cipher,

  /// The account's keys on this device; null where none are.
  final Future<UnlockedAccountKeys?> Function() _accountKeys, {

  /// Whether the register says the account has keys (a password); null
  /// where it can't be asked. Without it, the keys kept are the clue.
  final Future<bool?> Function()? registerHasKeys,

  /// What this device has seen of the person's privacy; one in memory
  /// unless given.
  PrivacyLedger? seen,
}) {
  /// What this device has seen of the person's privacy, kept in their
  /// folder.
  final PrivacyLedger ledger =
      seen ?? PrivacyLedger(MemoryPrivacyLedgerStore());

  var _unlocked = false;
  var _rows = const <ContentKeyRow>[];

  /// The rows whose key wouldn't open, by row: a forged row never shadows
  /// the real key of the same ID, and keys not open yet are tried again.
  final _refusedRows = <String>{};

  /// The personal keys open here, by their IDs.
  final _personal = <ContentKeyId>[];

  late final _refreshing = CoalescingRunner(
    _refresh,
    onError: (error, st) =>
        log('Opening data keys failed', name: 'Privacy', error: error),
  );

  /// How many keys were opened here so far: rows that didn't open may with
  /// more.
  int opened = 0;

  /// Whether this device holds the account's keys, so new content can be
  /// made private; known once [refresh] ran.
  bool get canEncrypt => _unlocked;

  /// Whether the person has keys at all. A device without the account's
  /// keys on such an account writes nothing that would be private (the
  /// reading of 22 Oct).
  ///
  /// Any sign is enough, and none is taken back (the final reading of 22
  /// Oct): the keys open here, the register saying so (once it said yes),
  /// key rows kept, records or sealed tags and settings this device saw. The
  /// register's answer comes through the instance unsigned, so its "no"
  /// never outweighs the rest, and it is asked again until it says yes: a
  /// password set on another device later counts here too. Rows the instance
  /// plants on an account without keys only make this device refuse to
  /// write, never write readable.
  bool get accountHasKeys =>
      _unlocked ||
      ledger.registerHasKeys == true ||
      _rows.isNotEmpty ||
      ledger.keysSeen ||
      ledger.studysetsWithFacts.isNotEmpty ||
      ledger.personalSealed;

  /// Opens the keys kept that aren't open yet: as the person's data opens,
  /// and once a sync may have brought more.
  Future<void> refresh() => _refreshing.run();

  Future<void> _refresh() async {
    if (!_unlocked) {
      final account = await _accountKeys();
      if (account != null) {
        await cipher.unlock(account);
        _unlocked = true;
      }
    }
    // Asked only while nothing else says the account has keys: its yes
    // would change nothing then, and every read refreshes, so reads waited
    // on the instance, minutes on a poor connection (10 Nov 2026).
    if (!accountHasKeys && registerHasKeys != null) {
      try {
        // Kept only once it says yes; a no is asked again next time.
        if (await registerHasKeys!() == true) {
          ledger.registerHasKeys = true;
        }
      } on Object catch (error) {
        log(
          'Asking whether the account has keys failed',
          name: 'Privacy',
          error: error.runtimeType,
        );
      }
    }
    _rows = await _gateway.all();
    // Remembered, so withholding them later changes nothing here.
    if (_rows.isNotEmpty) {
      ledger.keysSeen = true;
    }
    if (!_unlocked) {
      return;
    }
    for (final row in _rows) {
      if (_refusedRows.contains(row.id)) {
        continue;
      }
      final id = ContentKeyId.parse(row.dataKeyId);
      if (!cipher.has(row.dataKeyId)) {
        if (!cipher.openKey(row.dataKeyId, row.sealedKey)) {
          _refusedRows.add(row.id);
          continue;
        }
        opened++;
      }
      if (id != null) {
        _learn(id);
      }
    }
    // The signed records are back: a damaged ledger is whole again.
    ledger.damaged = false;
  }

  /// Keeps what the open key [id] says: a studyset made private or
  /// readable, or the person's key.
  void _learn(ContentKeyId id) {
    switch (id.scope) {
      case ContentKeyScope.studyset:
        ledger.learnFact(id.studysetId!, (at: id.madeAt, keyId: id.value));
      case ContentKeyScope.readable:
        ledger.learnFact(id.studysetId!, (at: id.madeAt, keyId: null));
      case ContentKeyScope.personal:
        if (!_personal.contains(id)) {
          _personal.add(id);
        }
    }
  }

  /// Whether the key [keyId] is open here.
  bool canOpen(String keyId) => cipher.has(keyId);

  /// A new key for the private studyset [studysetId], kept and synced, and
  /// the fact that it is private from now on; its ID. Throws a
  /// [StateError] where this device can't encrypt.
  Future<String> newStudysetKey(String studysetId) => _newKey(
    ContentKeyId.next(
      ContentKeyScope.studyset,
      studysetId: studysetId,
      after: ledger.factOf(studysetId)?.at,
    ),
  );

  /// Keeps and syncs the signed record that [studysetId] is readable from
  /// now on, which ends its earlier keys. Throws a [StateError] where this
  /// device can't encrypt.
  Future<void> recordReadable(String studysetId) async {
    await _newKey(
      ContentKeyId.next(
        ContentKeyScope.readable,
        studysetId: studysetId,
        after: ledger.factOf(studysetId)?.at,
      ),
    );
  }

  /// The person's key for their tags and settings, made the first time;
  /// null where this device can't encrypt. Two devices making one at once
  /// each keep theirs, every device opening both; the oldest is written
  /// with, by when its sealed ID says it was made.
  Future<String?> personalKey() async {
    if (!_unlocked) {
      return null;
    }
    if (_personal.isEmpty) {
      return await _newKey(ContentKeyId.next(ContentKeyScope.personal));
    }
    final oldest = [..._personal]
      ..sort(
        (a, b) => a.madeAt != b.madeAt
            ? a.madeAt.compareTo(b.madeAt)
            : a.value.compareTo(b.value),
      );
    return oldest.first.value;
  }

  /// Whether a personal key is open here, or this device saw one: from
  /// then on, a readable tag or settings row is no longer trusted.
  bool get hasPersonalKey => _personal.isNotEmpty || ledger.personalSealed;

  Future<String> _newKey(ContentKeyId id) async {
    if (!_unlocked) {
      throw StateError('The account keys are not on this device');
    }
    final createdAt = DateTime.fromMillisecondsSinceEpoch(
      id.madeAt,
      isUtc: true,
    );
    final sealedKey = cipher.newKey(id.value);
    opened++;
    final kind = switch (id.scope) {
      ContentKeyScope.studyset => ContentKeyKind.studyset,
      ContentKeyScope.personal => ContentKeyKind.personal,
      ContentKeyScope.readable => ContentKeyKind.readable,
    };
    await _gateway.insert(
      dataKeyId: id.value,
      kind: kind,
      studysetId: id.studysetId,
      sealedKey: sealedKey,
      createdAt: createdAt,
    );
    _rows = [
      ..._rows,
      (
        id: id.value,
        dataKeyId: id.value,
        kind: kind,
        studysetId: id.studysetId,
        sealedKey: sealedKey,
        createdAt: createdAt,
      ),
    ];
    _learn(id);
    return id.value;
  }

  /// Wipes the keys kept open here, and writes what the device saw.
  Future<void> dispose() async {
    cipher.dispose();
    await ledger.flush();
  }
}
