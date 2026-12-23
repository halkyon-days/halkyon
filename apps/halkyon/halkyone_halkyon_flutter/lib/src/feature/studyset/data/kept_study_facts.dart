import 'dart:convert';

import 'package:halkyone_core/halkyone_core.dart' show StoredDocument;
import 'package:halkyone_halkyon_core/core/log/report_error.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_study_mode.dart';

/// A card's study facts as worked out from its revisions, its heads; none
/// (null) for a card that couldn't be read, which counts nowhere.
typedef KeptFacts = ({Set<String> heads, CardStudyFacts? facts});

/// Each card's study facts as last worked out, by its id (ADR 0081, D3): kept
/// in [_document] across starts, so the progress counts a card it read once
/// without reading it again until its revision changes; in memory alone
/// without a document. What can't be read is as if nothing were kept.
final class KeptStudyFacts(final StoredDocument? _document) {
  /// What is known now, read once.
  Map<String, KeptFacts>? _known;

  /// Each card's facts kept, by its id.
  Future<Map<String, KeptFacts>> read() async => _known ??= await _read();

  /// Keeps [facts] in place of what was kept, the cards gone since left out;
  /// written only where it differs.
  Future<void> keep(Map<String, KeptFacts> facts) async {
    if (_known case final known? when _same(known, facts)) {
      return;
    }
    _known = facts;
    final document = _document;
    if (document == null) {
      return;
    }
    try {
      await document.write(
        jsonEncode({
          'format': 1,
          'cards': {
            for (final MapEntry(key: id, value: kept) in facts.entries)
              id: {
                'heads': [...kept.heads],
                if (kept.facts case final facts?) ...{
                  'type': facts.type.name,
                  'drawn': facts.drawnFront,
                },
              },
          },
        }),
      );
    } on Object catch (error, st) {
      reportError(
        "Keeping the cards' study facts failed",
        name: 'Progress',
        error: error,
        stackTrace: st,
      );
    }
  }

  Future<Map<String, KeptFacts>> _read() async {
    try {
      final text = await _document?.read();
      if (text == null) {
        return {};
      }
      return switch (jsonDecode(text)) {
        {'format': 1, 'cards': final Map<String, Object?> cards} => {
          for (final MapEntry(:key, :value) in cards.entries)
            key: ?_decoded(value),
        },
        _ => {},
      };
    } on Object catch (error, st) {
      reportError(
        "The cards' study facts kept are unreadable",
        name: 'Progress',
        error: error,
        stackTrace: st,
      );
      return {};
    }
  }

  /// One card's facts, null for what this version can't read (a type it
  /// doesn't know): read anew.
  static KeptFacts? _decoded(Object? json) {
    if (json case {'heads': final List<Object?> listed}) {
      final heads = {
        for (final head in listed)
          if (head is String) head,
      };
      if (!(json as Map<String, Object?>).containsKey('type')) {
        return (heads: heads, facts: null);
      }
      final type = CardType.values
          .where((type) => type.name == json['type'])
          .firstOrNull;
      return switch ((type, json['drawn'])) {
        (final type?, final bool drawn) => (
          heads: heads,
          facts: (type: type, drawnFront: drawn),
        ),
        _ => null,
      };
    }
    return null;
  }

  static bool _same(Map<String, KeptFacts> a, Map<String, KeptFacts> b) =>
      a.length == b.length &&
      a.entries.every(
        (entry) => switch (b[entry.key]) {
          final other? =>
            other.facts == entry.value.facts &&
                sameHeads(other.heads, entry.value.heads),
          null => false,
        },
      );
}

/// Whether [a] and [b] name the same revisions.
bool sameHeads(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);
