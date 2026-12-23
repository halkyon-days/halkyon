import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_keys/halkyone_keys.dart' show PublicKeys;

/// The public keys a device first saw for a person, whether their safety
/// code was compared, and the signing keys pinned for them before (Halkyon's
/// ADR 0044, D18, D20).
final class const PinnedKeys({
  required final PublicKeys keys,
  final bool verified = false,

  /// The signing keys pinned for the person before [keys], each trusted
  /// still for what it signed then: a reset leaves what they wrote readable.
  final List<Uint8List> earlierSigning = const [],
}) {
  /// From what [toJson] wrote; null for anything else.
  static PinnedKeys? fromJson(Object? json) => switch (json) {
    {
      'encryption': final String encryption,
      'signing': final String signing,
      'verified': final bool verified,
      'earlierSigning': final List<Object?> earlier,
    } =>
      _decoded(encryption, signing, verified, earlier),
    _ => null,
  };

  static PinnedKeys? _decoded(
    String encryption,
    String signing,
    bool verified,
    List<Object?> earlier,
  ) {
    try {
      return PinnedKeys(
        keys: (
          encryption: base64Decode(encryption),
          signing: base64Decode(signing),
        ),
        verified: verified,
        earlierSigning: [
          for (final key in earlier)
            if (key is String)
              base64Decode(key)
            else
              throw const FormatException(),
        ],
      );
    } on FormatException {
      return null;
    }
  }

  Map<String, Object?> toJson() => {
    'encryption': base64Encode(keys.encryption),
    'signing': base64Encode(keys.signing),
    'verified': verified,
    'earlierSigning': [for (final key in earlierSigning) base64Encode(key)],
  };
}

/// What a device keeps of other people's keys: the keys pinned for each
/// person (an account's ID), and who it saw in each space (its ID).
typedef PinBook = ({
  Map<String, PinnedKeys> pins,
  Map<String, Set<String>> spaces,
});

/// Where a device keeps its [PinBook].
abstract interface class KeyPinStore() {
  Future<PinBook> read();

  Future<void> write(PinBook book);
}

/// [KeyPinStore] as a JSON document on the person's shelf (`key_pins.json`);
/// a document that doesn't hold one counts as none.
class DocumentKeyPinStore(final StoredDocument _document)
    implements KeyPinStore {
  @override
  Future<PinBook> read() async {
    try {
      final text = await _document.read();
      if (text == null) {
        return _empty();
      }
      final json = jsonDecode(text);
      return (
        pins: <String, PinnedKeys>{
          if (json case {'pins': final Map<String, Object?> pins})
            for (final MapEntry(:key, :value) in pins.entries)
              key: ?PinnedKeys.fromJson(value),
        },
        spaces: <String, Set<String>>{
          if (json case {'spaces': final Map<String, Object?> spaces})
            for (final MapEntry(:key, :value) in spaces.entries)
              if (value case final List<Object?> people)
                key: {...people.whereType<String>()},
        },
      );
    } on FormatException {
      return _empty();
    }
  }

  @override
  Future<void> write(PinBook book) => _document.write(
    jsonEncode({
      'pins': {
        for (final MapEntry(:key, :value) in book.pins.entries)
          key: value.toJson(),
      },
      'spaces': {
        for (final MapEntry(:key, :value) in book.spaces.entries)
          key: value.toList()..sort(),
      },
    }),
  );

  static PinBook _empty() => (pins: {}, spaces: {});
}

/// How a person's keys compare with those pinned for them.
enum PinCheck() {
  /// Seen for the first time, and pinned now.
  firstSeen,

  /// The same as pinned.
  same,

  /// Other than pinned: the instance swapped them, or the person's keys
  /// were reset. Nothing is sealed to them or taken from them until the
  /// person trusts the new keys ([KeyPins.trustAnew]).
  changed,
}

/// The keys a device pinned for each person (ADR 0044, D18), as Signal and
/// SSH pin them: the first seen are kept, a change refused until trusted
/// anew; and who it saw in each space, whose signatures it takes there
/// (D20).
class KeyPins(final KeyPinStore _store) {
  PinBook? _book;

  Future<PinBook> _read() async => _book ??= await _store.read();

  /// How [keys] compare with those pinned for [person], pinning them when
  /// none are.
  Future<PinCheck> check(String person, PublicKeys keys) async {
    final book = await _read();
    final pinned = book.pins[person];
    if (pinned == null) {
      book.pins[person] = PinnedKeys(keys: keys);
      await _store.write(book);
      return PinCheck.firstSeen;
    }
    return sameKeys(pinned.keys, keys) ? PinCheck.same : PinCheck.changed;
  }

  /// The keys pinned for [person]; null for none.
  Future<PinnedKeys?> of(String person) async => (await _read()).pins[person];

  /// Marks [person]'s pinned keys compared, by their safety code.
  Future<void> markVerified(String person) async {
    final book = await _read();
    if (book.pins[person] case final pinned?) {
      book.pins[person] = PinnedKeys(
        keys: pinned.keys,
        verified: true,
        earlierSigning: pinned.earlierSigning,
      );
      await _store.write(book);
    }
  }

  /// Pins [keys] for [person] in place of those before, not compared: the
  /// person said their keys changed for a reason of their own. The signing
  /// key before stays trusted for what it signed.
  Future<void> trustAnew(String person, PublicKeys keys) async {
    final book = await _read();
    final before = book.pins[person];
    book.pins[person] = PinnedKeys(
      keys: keys,
      earlierSigning: [
        ...?before?.earlierSigning,
        if (before != null && !_bytesEqual(before.keys.signing, keys.signing))
          before.keys.signing,
      ],
    );
    await _store.write(book);
  }

  /// Keeps that [people] were seen as members of [space].
  Future<void> sawIn(String space, Iterable<String> people) async {
    final book = await _read();
    final seen = book.spaces[space] ??= {};
    if (!seen.containsAll(people)) {
      seen.addAll(people);
      await _store.write(book);
    }
  }

  /// [person]'s signing keys whose signatures count in [space]: every one
  /// pinned for them, now or before, where they were seen there (D20);
  /// none where they weren't. A comment's writer's (Myrmex's ADR 0052, D8).
  Future<List<Uint8List>> signersOf(String space, String person) async {
    final book = await _read();
    if (!(book.spaces[space]?.contains(person) ?? false)) {
      return const [];
    }
    return switch (book.pins[person]) {
      final pinned? => [pinned.keys.signing, ...pinned.earlierSigning],
      null => const [],
    };
  }

  /// The signing keys whose signatures count in [space] (D20): every key
  /// pinned, now or before, for anyone ever seen there.
  Future<List<Uint8List>> signersIn(String space) async {
    final book = await _read();
    return [
      for (final person in book.spaces[space] ?? const <String>{})
        if (book.pins[person] case final pinned?) ...[
          pinned.keys.signing,
          ...pinned.earlierSigning,
        ],
    ];
  }
}

/// Whether [a] and [b] are the same keys, compared in constant time.
bool sameKeys(PublicKeys a, PublicKeys b) =>
    _bytesEqual(a.encryption, b.encryption) &&
    _bytesEqual(a.signing, b.signing);

bool _bytesEqual(Uint8List a, Uint8List b) {
  if (a.length != b.length) {
    return false;
  }
  var difference = 0;
  for (var i = 0; i < a.length; i++) {
    difference |= a[i] ^ b[i];
  }
  return difference == 0;
}
