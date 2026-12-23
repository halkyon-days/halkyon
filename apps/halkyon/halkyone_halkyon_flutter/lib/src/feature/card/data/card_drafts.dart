import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/kept_card.dart';

/// The cards the composer holds that aren't stored yet, kept on this device
/// alone, as a JSON document on the person's shelf (`card_drafts.json`, ADR
/// 0064), as open as the local database beside it.
class CardDrafts(final StoredDocument _document) {
  /// How long after the last change it is written.
  static const writeAfter = Duration(seconds: 1);

  /// By [KeptCard.key], the first kept first.
  final _kept = <String, KeptCard>{};

  /// What another version of the app kept and this one can't read: written
  /// back as it was.
  final _unread = <Object?>[];

  /// Those on their way into the database, as they go there.
  final _saving = <String, KeptCard>{};

  final _writes = SerialQueue();
  StreamSubscription<void>? _checks;
  Timer? _timer;
  var _changed = false;

  /// Reads what is kept.
  Future<void> open() async {
    try {
      final text = await _document.read();
      if (text == null) {
        return;
      }
      if (jsonDecode(text) case {'cards': final List<Object?> cards}) {
        for (final json in cards) {
          try {
            final card = _cardOf(json);
            _kept[card.key] = card;
          } on FormatException catch (error) {
            log("A kept card can't be read", name: 'Composer', error: error);
            _unread.add(json);
          }
        }
      }
    } on Object catch (error) {
      log('The kept cards are unreadable', name: 'Composer', error: error);
    }
  }

  /// Whether nothing is kept.
  bool get isEmpty => _kept.isEmpty;

  /// The new cards kept of the studyset [studysetId], newest first; those
  /// being saved come as stored cards.
  List<KeptCard> newIn(String studysetId) => [
    for (final card in _kept.values.toList().reversed)
      if (card.cardId == null &&
          card.studysetId == studysetId &&
          !_isSaving(card))
        card,
  ];

  /// The edit kept of the stored card [cardId], unless it is being saved.
  KeptCard? editOf(String cardId) => switch (_kept[cardId]) {
    final card? when card.cardId != null && !_isSaving(card) => card,
    _ => null,
  };

  bool _isSaving(KeptCard card) => _saving[card.key] == card;

  /// Keeps [card] in place of what was kept of it.
  void keep(KeptCard card) {
    if (_kept[card.key] == card) {
      return;
    }
    _kept[card.key] = card;
    _write();
  }

  /// Keeps what is kept under [key] no longer.
  void drop(String key) {
    if (_kept.remove(key) != null) {
      _write();
    }
  }

  /// [card] is on its way into the database: kept until it is there, but
  /// not offered again.
  void saving(KeptCard card) => _saving[card.key] = card;

  /// [card] is stored: it is kept no longer, unless it was written on since.
  void saved(KeptCard card) {
    notSaved(card);
    if (_kept[card.key] == card) {
      drop(card.key);
      unawaited(flush());
    }
  }

  /// [card] couldn't be stored.
  void notSaved(KeptCard card) {
    if (_isSaving(card)) {
      _saving.remove(card.key);
    }
  }

  /// Keeps nothing any longer of what is gone, whenever [checks] fires (a
  /// sync that went through: what the device has is whole then).
  void forgetGoneOn(
    Stream<void> checks, {
    required Future<Set<String>> Function() studysets,
    required Future<Set<String>> Function() cards,
  }) {
    _checks = checks.listen((_) async {
      if (isEmpty) {
        return;
      }
      try {
        // Those kept before reading alone: a card stored meanwhile isn't
        // among the ids.
        final among = {..._kept.values};
        forgetGone(
          studysets: await studysets(),
          cards: await cards(),
          among: among,
        );
      } on Object catch (error) {
        log('Checking the kept cards failed', name: 'Composer', error: error);
      }
    });
  }

  /// Stops checking, and writes what isn't written yet.
  Future<void> dispose() async {
    await _checks?.cancel();
    await flush();
  }

  /// Keeps nothing any longer of what isn't among the studysets and the
  /// cards on the device, deleted here or elsewhere, looking [among] what is
  /// kept. Before a first sync there is none of either, and nothing goes.
  void forgetGone({
    required Set<String> studysets,
    required Set<String> cards,
    Set<KeptCard>? among,
  }) {
    if (studysets.isEmpty) {
      return;
    }
    for (final card in _kept.values.toList()) {
      final gone = switch (card.cardId) {
        final id? => !cards.contains(id),
        null => !studysets.contains(card.studysetId),
      };
      if (gone && (among?.contains(card) ?? true)) {
        drop(card.key);
      }
    }
  }

  void _write() {
    _changed = true;
    _timer?.cancel();
    _timer = Timer(writeAfter, () => unawaited(flush()));
  }

  /// Writes what changed now; whether everything kept is written.
  Future<bool> flush() {
    _timer?.cancel();
    return _writes.run(_writeNow);
  }

  Future<bool> _writeNow() async {
    if (!_changed) {
      return true;
    }
    _changed = false;
    try {
      await _document.write(
        jsonEncode({
          'cards': [..._unread, ..._kept.values.map(_jsonOf)],
        }),
      );
      return true;
    } on Object catch (error) {
      log('Keeping cards failed', name: 'Composer', error: error);
      _changed = true;
      return false;
    }
  }

  static Map<String, Object?> _jsonOf(KeptCard card) => {
    'id': card.id,
    'studyset': card.studysetId,
    'card': ?card.cardId,
    // As a revision's payload says it, which newer versions read too.
    'content': jsonDecode(
      utf8.decode(Uint8List.sublistView(encodeCardPayload(card.content))),
    ),
    'base': [...card.base],
    'tags': [...card.tagIds],
    'savedTags': [...card.savedTagIds],
    'newTags': card.newTagNames,
    'resolved': [for (final field in card.resolved) field.name],
  };

  static KeptCard _cardOf(Object? json) {
    if (json case {
      'id': final String id,
      'studyset': final String studyset,
      'content': final Map<String, Object?> content,
      'base': final List<Object?> base,
      'tags': final List<Object?> tags,
      'savedTags': final List<Object?> savedTags,
      'newTags': final List<Object?> newTags,
      'resolved': final List<Object?> resolved,
    }) {
      return KeptCard(
        id: id,
        studysetId: studyset,
        cardId: switch (json['card']) {
          final String id => id,
          _ => null,
        },
        content: decodeCardPayload(
          ByteData.sublistView(utf8.encode(jsonEncode(content))),
        ),
        base: base.whereType<String>().toSet(),
        tagIds: tags.whereType<String>().toSet(),
        savedTagIds: savedTags.whereType<String>().toSet(),
        newTagNames: newTags.whereType<String>().toList(),
        resolved: {
          for (final field in CardField.values)
            if (resolved.contains(field.name)) field,
        },
      );
    }
    throw const FormatException('Not a kept card.');
  }
}
