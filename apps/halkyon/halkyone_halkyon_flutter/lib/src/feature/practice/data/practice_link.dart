import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:halkyone_core/halkyone_core.dart'
    show SerialQueue, StoredDocument;
import 'package:halkyone_halkyon_core/core/log/report_error.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/loopback_host.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/practice_desk.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';

/// An editor paired with the app on this device, by [id].
final class const PairedEditor({
  required final String id,

  /// The editor's name as it gave it, such as VSCodium.
  required final String name,
  required final DateTime pairedAt,
}) with Equatable {
  @override
  List<Object?> get props => [id, name, pairedAt];
}

/// The editors paired, and whether the app can be reached by them.
final class const PracticeLinkState({
  /// Null until they are read.
  final List<PairedEditor>? editors,

  /// Whether it should listen and can't: every port taken.
  final bool unreachable = false,
}) with Equatable {
  @override
  List<Object?> get props => [editors, unreachable];
}

/// The person's side of practising in an editor (ADR 0082, D7): the editors
/// paired by a code, kept on this device, and the answers to what they ask,
/// each opened and sealed with its pairing's key. It listens only while an
/// editor is paired or a code is offered.
class PracticeLink(
  final PracticeDesk _desk,
  final StoredDocument _kept,
  final LoopbackHost _host,
) {
  final _states = StreamController<PracticeLinkState>.broadcast();

  /// One change of the pairings, or of listening, at a time.
  final _changes = SerialQueue();
  var _state = const PracticeLinkState();
  var _pairings = const <_Pairing>[];
  _Offer? _offer;
  var _listening = false;
  var _disposed = false;

  /// When each request of the last minutes was made, by its nonce, so that
  /// none is answered twice.
  final _seen = <String, DateTime>{};

  /// As things stand.
  PracticeLinkState get state => _state;

  /// Every change of [state].
  Stream<PracticeLinkState> get states => _states.stream;

  /// Reads the pairings and listens if there are any.
  Future<void> start() => _changes.run(() async {
    _pairings = await _read();
    await _settle();
  });

  /// Offers a new code to pair an editor with, in place of one offered
  /// before, and listens: its `paired` completes with the editor once one used
  /// it, or with null once it is [withdraw]n.
  Future<({PairingCode code, Future<PairedEditor?> paired})> offer() =>
      _changes.run(() async {
        _offer?.paired.complete(null);
        final offer = _offer = _Offer(PairingCode.random());
        await _settle();
        return (code: offer.code, paired: offer.paired.future);
      });

  /// Takes the code [code] offered back, if it wasn't used.
  Future<void> withdraw(PairingCode code) => _changes.run(() async {
    final offer = _offer;
    if (offer != null && identical(offer.code, code)) {
      _offer = null;
      offer.paired.complete(null);
      await _settle();
    }
  });

  /// Ends the pairing [id]: that editor is answered no more.
  Future<void> unpair(String id) => _changes.run(() async {
    await _keep([
      for (final pairing in _pairings)
        if (pairing.editor.id != id) pairing,
    ]);
  });

  /// Listens no more.
  Future<void> dispose() => _changes.run(() async {
    _disposed = true;
    _offer?.paired.complete(null);
    _offer = null;
    await _host.close();
    await _states.close();
  });

  /// Listens while there is anyone to listen for, and tells [states].
  Future<void> _settle() async {
    if (_disposed) {
      return;
    }
    final wanted = _pairings.isNotEmpty || _offer != null;
    if (wanted && !_listening) {
      _listening = await _host.open(_answer);
    } else if (!wanted && _listening) {
      await _host.close();
      _listening = false;
    }
    final state = PracticeLinkState(
      editors: [for (final pairing in _pairings) pairing.editor],
      unreachable: wanted && !_listening,
    );
    if (state != _state) {
      _state = state;
      _states.add(state);
    }
  }

  Future<void> _keep(List<_Pairing> pairings) async {
    await _kept.write(
      jsonEncode({
        'format': 1,
        'pairings': [for (final pairing in pairings) pairing.toJson()],
      }),
    );
    _pairings = pairings;
    await _settle();
  }

  Future<List<_Pairing>> _read() async {
    try {
      final text = await _kept.read();
      return switch (text == null ? null : jsonDecode(text)) {
        {'format': 1, 'pairings': final List<Object?> pairings} => [
          for (final pairing in pairings) ?_Pairing.of(pairing),
        ],
        _ => const [],
      };
      // unreadable, the editors are paired anew
    } on Exception catch (error, st) {
      reportError(
        'The paired editors are unreadable',
        name: 'Practice',
        error: error,
        stackTrace: st,
      );
      return const [];
    }
  }

  /// The sealed answer to [request]; null for one of no pairing, changed,
  /// too old or seen before.
  Future<Uint8List?> _answer(Uint8List request) async {
    final id = RequestSeal.idOf(request);
    if (id == null) {
      return null;
    }
    final offer = _offer;
    final offered = offer != null && listEquals(offer.code.id, id);
    final key = offered
        ? offer.code.key
        : _pairings
              .where((pairing) => pairing.editor.id == _hex(id))
              .firstOrNull
              ?.key;
    if (key == null) {
      return null;
    }
    final opened = await RequestSeal.open(request, key: key);
    if (opened == null || !_fresh(opened)) {
      return null;
    }
    final ask = PracticeAsk.of(opened.message);
    if (offered) {
      // a code is used by saying hello, which names the editor
      if (ask is! AskHello || !await _pair(offer, ask.editor)) {
        return null;
      }
    }
    return await AnswerSeal.seal(
      (await _desk.answer(ask)).toJson(),
      key: key,
      request: opened.nonce,
    );
  }

  Future<bool> _pair(_Offer offer, String editor) => _changes.run(() async {
    if (!identical(_offer, offer)) {
      return false;
    }
    final name = editor.trim();
    final pairing = _Pairing(
      PairedEditor(
        id: _hex(offer.code.id),
        name: name.length > _longestName
            ? name.substring(0, _longestName)
            : name,
        // as it is kept, to the millisecond
        pairedAt: DateTime.fromMillisecondsSinceEpoch(
          clock.now().millisecondsSinceEpoch,
          isUtc: true,
        ),
      ),
      offer.code.key,
    );
    _offer = null;
    try {
      await _keep([..._pairings, pairing]);
    } on Object {
      // not kept, not paired: the code still stands
      _offer = offer;
      rethrow;
    }
    offer.paired.complete(pairing.editor);
    return true;
  });

  /// Whether [request] is of now and wasn't seen before.
  bool _fresh(OpenedRequest request) {
    final now = clock.now();
    _seen.removeWhere((_, at) => now.difference(at).abs() > requestLifetime);
    if (now.difference(request.at).abs() > requestLifetime) {
      return false;
    }
    final nonce = _hex(request.nonce);
    if (_seen.containsKey(nonce)) {
      return false;
    }
    _seen[nonce] = request.at;
    return true;
  }

  static const _longestName = 40;
}

/// A code offered, until it is used or withdrawn.
class _Offer(final PairingCode code) {
  final paired = Completer<PairedEditor?>();
}

/// An editor paired, with the key both seal with.
final class const _Pairing(final PairedEditor editor, final Uint8List key) {
  static _Pairing? of(Object? json) {
    if (json case {
      'id': final String id,
      'name': final String name,
      'pairedAt': final int pairedAt,
      'key': final String key,
    }) {
      final bytes = base64Decode(key);
      if (bytes.length == 32) {
        return _Pairing(
          PairedEditor(
            id: id,
            name: name,
            pairedAt: DateTime.fromMillisecondsSinceEpoch(
              pairedAt,
              isUtc: true,
            ),
          ),
          bytes,
        );
      }
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    'id': editor.id,
    'name': editor.name,
    'pairedAt': editor.pairedAt.millisecondsSinceEpoch,
    'key': base64Encode(key),
  };
}

String _hex(List<int> bytes) => [
  for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0'),
].join();
