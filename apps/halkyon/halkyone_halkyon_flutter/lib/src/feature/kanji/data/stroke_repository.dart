import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/language_tags.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/character_strokes.dart';

/// Which of the bundled stroke files holds [character]: one for every 256
/// code points, named by the code point's upper bits in hexadecimal (食,
/// U+98DF, in `098`), as halkyone_halkyon_curator writes them.
String strokeFileOf(String character) =>
    (character.runes.first >> 8).toRadixString(16).padLeft(3, '0');

/// A set of stroke files the app bundles, in its folder under `assets/`:
/// KanjiVG's kanji and kana (Japanese's shapes and order), Make Me a
/// Hanzi's Chinese characters (`assets/makemeahanzi/ATTRIBUTION.md`), and
/// the Hangul letters the curator draws itself.
enum StrokeSet(final String folder) {
  kanjivg('kanjivg'),
  makemeahanzi('makemeahanzi'),
  hangul('hangul');

  /// The sets [language] (a BCP 47 tag) draws its characters from, in the
  /// order they are looked in: Japanese, and text of no language, KanjiVG
  /// alone; Chinese Make Me a Hanzi first, its own shapes and order, then
  /// KanjiVG for what it lacks; Korean its letters, then KanjiVG, whose
  /// order of the traditional characters Hanja are is Korea's more often
  /// than the mainland's, then Make Me a Hanzi.
  static List<StrokeSet> of(String? language) =>
      switch (primaryLanguageOf(language)) {
        'zh' => const [makemeahanzi, kanjivg],
        'ko' => const [hangul, kanjivg, makemeahanzi],
        _ => const [kanjivg],
      };
}

/// How characters are written, from the stroke files the app bundles
/// ([StrokeSet], each with its notice in its folder): a file is read the
/// first time a character of it is asked for, and kept; from [_bundle],
/// the app's own unless a test gives one.
class StrokeRepository([final AssetBundle? _bundle]) {
  // The characters themselves, not the futures that read them: a completed
  // future kept for later would complete what waits for it in the zone it
  // was made in, which a widget test's fake clock never reaches (AGENTS.md,
  // Testing).
  final _files = <String, Map<String, CharacterStrokes>>{};

  /// The stroke files there are, as the asset manifest lists them.
  Set<String>? _bundled;

  /// How [character] is written in [language] ([StrokeSet.of]); null for
  /// one no set draws, or for anything but one character.
  Future<CharacterStrokes?> strokesOf(
    String character, {
    String? language,
  }) async {
    final one = character.trim();
    if (one.runes.length != 1) {
      return null;
    }
    final name = strokeFileOf(one);
    for (final set in StrokeSet.of(language)) {
      final key = '${set.folder}/$name';
      final file = _files[key] ??= await _read(set, name);
      if (file[one] case final strokes?) {
        return strokes;
      }
    }
    return null;
  }

  /// How [character] is written in [language], if its files were read
  /// already.
  CharacterStrokes? read(String character, {String? language}) {
    final one = character.trim();
    if (one.runes.length != 1) {
      return null;
    }
    final name = strokeFileOf(one);
    for (final set in StrokeSet.of(language)) {
      final file = _files['${set.folder}/$name'];
      if (file == null) {
        // Not read yet: whether a set before it draws the character is
        // unknown.
        return null;
      }
      if (file[one] case final strokes?) {
        return strokes;
      }
    }
    return null;
  }

  Future<Map<String, CharacterStrokes>> _read(
    StrokeSet set,
    String name,
  ) async {
    final bundle = _bundle ?? rootBundle;
    final asset = 'assets/${set.folder}/$name.json.gz';
    final bundled = _bundled ??= {
      for (final asset in (await AssetManifest.loadFromAssetBundle(
        bundle,
      )).listAssets())
        if (asset.endsWith('.json.gz')) asset,
    };
    if (!bundled.contains(asset)) {
      // The set draws none of these code points.
      return const {};
    }
    final bytes = await bundle.load(asset);
    final json = jsonDecode(
      utf8.decode(
        gzip.decode(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
        ),
      ),
    );
    // A file's `notice` (how it was changed, as its licence asks) is no
    // character.
    return {
      if (json is Map<String, Object?>)
        for (final MapEntry(key: character, :value) in json.entries)
          if (value case {'s': final List<Object?> strokes})
            character: CharacterStrokes(
              character: character,
              paths: strokes.whereType<String>().toList(),
              components: switch (value['c']) {
                final List<Object?> components =>
                  components.whereType<String>().toList(),
                _ => const [],
              },
            ),
    };
  }
}
