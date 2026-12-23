import 'dart:async';
import 'dart:developer';

import 'package:halkyone_content/src/privacy/content_cipher.dart';
import 'package:halkyone_content/src/shared_space/shared_keys.dart';
import 'package:halkyone_content/src/shared_space/space_key_id.dart';
import 'package:halkyone_core/halkyone_core.dart' show CoalescingRunner;

/// The keys of the shared spaces the person is a member of, on this device
/// (Halkyon's ADR 0044, D3, D20, D22): opened as the members' devices seal
/// them, sealed in turn to newcomers, and the latest of each space, which
/// new writes there take.
class SharedSpaceKeys(
  final SharedKeys _keys,
  final ContentCipher _cipher,

  /// The shared spaces the person is a member of, by the sync engine's
  /// grants.
  final Future<Set<String>> Function() _spaces,
) {
  /// The latest key known of each space, by its ID's time.
  final _latest = <String, SpaceKeyId>{};

  /// Every key opened on this device so far, by its ID.
  final _opened = <String>{};

  final _openedNew = StreamController<void>.broadcast();

  /// Fires after an upkeep that opened a key this device didn't hold:
  /// rows synced before their key came read blank until then, so what
  /// keeps what it read reads them again (the agent read its studysets'
  /// cards as none, 1 Dec 2026).
  Stream<void> get opened => _openedNew.stream;

  StreamSubscription<void>? _syncs;

  late final _upkeep = CoalescingRunner(
    _keepUp,
    onError: (error, st) => log(
      "Keeping shared spaces' keys failed",
      name: 'SharedSpaceKeys',
      error: error,
      stackTrace: st,
    ),
  );

  /// The key new writes in [space] take; null while none is open here.
  SpaceKeyId? latestOf(String space) => _latest[space];

  /// Opens the keys sealed to the person in each of their shared spaces,
  /// seals those this device holds to members who lack them, and makes a
  /// new key where one is due: at the data's opening and after each sync.
  Future<void> upkeep() => _upkeep.run();

  Future<void> _keepUp() async {
    var openedNew = false;
    for (final space in await _spaces()) {
      // One space failing (the instance refusing it, keys that changed)
      // holds back none of the others.
      try {
        final opened = await _keys.openMine(space);
        for (final keyId in opened.opened) {
          _learn(space, keyId);
          openedNew = _opened.add(keyId) || openedNew;
        }
        await _keys.sealForNewcomers(space);
        // A member went: what is written from now on takes a key they
        // never get, which this device makes as one that writes (D22,
        // D33). The instance asks a Viewer's device for none.
        if (await _keys.rollDue(space)) {
          await newKey(space);
        }
      } on Object catch (error, st) {
        log(
          "Keeping a shared space's keys failed",
          name: 'SharedSpaceKeys',
          error: error,
          stackTrace: st,
        );
      }
    }
    if (openedNew && !_openedNew.isClosed) {
      _openedNew.add(null);
    }
  }

  /// A new key for [space], later than any known of it, sealed to its
  /// members and the latest from now on: the space's first, or the one a
  /// roll makes (D22). Throws what [SharedKeys.share] throws.
  Future<SpaceKeyId> newKey(String space) async {
    final id = SpaceKeyId.next(space, after: _latest[space]?.madeAt);
    _cipher.newKey(id.value);
    await _keys.share(space, id.value);
    _learn(space, id.value);
    // Made here: nothing was sealed with it that this device couldn't read.
    _opened.add(id.value);
    return id;
  }

  /// Keeps [keyId] as [space]'s latest where it is later. Only a key whose
  /// ID names [space] counts: the ID is sealed with the key, so the
  /// instance can't hand one space's key out as another's.
  void _learn(String space, String keyId) {
    final id = SpaceKeyId.parse(keyId);
    if (id == null || id.space != space) {
      return;
    }
    final latest = _latest[space];
    if (latest == null ||
        id.madeAt > latest.madeAt ||
        (id.madeAt == latest.madeAt && id.value.compareTo(latest.value) > 0)) {
      _latest[space] = id;
    }
  }

  /// Keeps the keys up now and after each of [syncs].
  void keepUpOn(Stream<void> syncs) {
    unawaited(upkeep());
    _syncs = syncs.listen((_) => unawaited(upkeep()));
  }

  Future<void> dispose() async {
    await _syncs?.cancel();
    await _upkeep.idle;
    await _openedNew.close();
  }
}
