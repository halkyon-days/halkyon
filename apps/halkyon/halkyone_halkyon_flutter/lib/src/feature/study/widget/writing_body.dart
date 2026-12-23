import 'dart:async';
import 'dart:math' as math;

import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_languages.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/character_strokes.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/hangul.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/stroke_check.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/character_readings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/character_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/writing_canvas.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/rating_row.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_card_body.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
// Material's Card widget would clash with the domain's Card.
import 'package:material_ui/material_ui.dart' hide Card;

/// A character, or a word, written by hand: what it means (and how a
/// kanji or the word is read) on top, a square to write it in, character
/// by character, each stroke checked as it ends; a hint a tap away, and
/// below the card a way to give up and see it. Characters there is no
/// stroke order for are written for the person. Once written, or seen,
/// how many mistakes there were, and the ratings with the one they
/// suggest outlined ([suggestedRating]; any given up on, Again).
class const WritingBody({
  required final Card card,

  /// The row above the card's content.
  required final Widget header,
  required final bool checked,

  /// Shows the answer: called once the card is written, or given up on.
  required final VoidCallback onCheck,

  /// The ratings, the suggested one outlined.
  required final Widget Function(Rating suggested) ratings,

  /// Whether the last rating of the card couldn't be kept.
  final bool ratingFailed = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<WritingBody> createState() => _WritingBodyState();
}

/// The widest the square to write in grows.
const _largest = 360;

class _WritingBodyState() extends State<WritingBody> {
  /// The characters to write, in order, each with how it is written (null
  /// for one without a stroke order); null while they are read.
  List<(String, CharacterStrokes?)>? _characters;

  /// Which of [_characters] is being written.
  var _at = 0;
  var _mistakes = 0;
  var _hinting = false;
  var _gaveUp = false;

  /// What the last stroke that didn't count was, said for a moment.
  StrokeVerdict? _said;
  Timer? _saying;

  String get _text => widget.card.content.front.plainText.trim();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_characters == null) {
      unawaited(_read());
    }
  }

  @override
  void dispose() {
    _saying?.cancel();
    super.dispose();
  }

  Future<void> _read() async {
    final strokes = Dependencies.of(context).strokes;
    final language = ContentLanguages.of(context).front;
    // A Hangul syllable is written letter by letter (닭: ㄷ, ㅏ, ㄺ).
    final characters = [
      for (final rune in _text.runes)
        if (String.fromCharCode(rune).trim().isNotEmpty)
          ...hangulLetters(String.fromCharCode(rune)),
    ];
    final read = [
      for (final character in characters)
        (
          character,
          strokes.read(character, language: language) ??
              await strokes.strokesOf(character, language: language),
        ),
    ];
    if (!mounted) {
      return;
    }
    setState(() {
      _characters = read;
      _at = _nextFrom(0);
    });
    if (_at >= read.length) {
      // Nothing to write here: the answer shows at once.
      widget.onCheck();
    }
  }

  /// The first character from [index] on that has strokes to write.
  int _nextFrom(int index) {
    final characters = _characters!;
    var at = index;
    while (at < characters.length && characters[at].$2 == null) {
      at++;
    }
    return at;
  }

  void _onStroke(StrokeVerdict verdict) {
    if (verdict == StrokeVerdict.right) {
      return;
    }
    _saying?.cancel();
    setState(() {
      _mistakes++;
      _said = verdict;
    });
    _saying = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _said = null);
      }
    });
  }

  void _onWritten() {
    setState(() {
      _hinting = false;
      _at = _nextFrom(_at + 1);
    });
    if (_at >= _characters!.length) {
      widget.onCheck();
    }
  }

  /// A hint counts as a mistake.
  void _hint() => setState(() {
    _hinting = true;
    _mistakes++;
  });

  void _giveUp() {
    setState(() => _gaveUp = true);
    widget.onCheck();
  }

  Rating get _suggested => _gaveUp ? Rating.again : suggestedRating(_mistakes);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final content = widget.card.content;
    final characters = _characters;
    final writable =
        characters?.any((character) => character.$2 != null) ?? true;
    final current = characters != null && _at < characters.length
        ? characters[_at]
        : null;
    final checked = widget.checked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SectionCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                widget.header,
                const SizedBox(height: 16),
                _Prompt(content: content),
                if (characters != null && characters.length > 1) ...[
                  const SizedBox(height: 12),
                  _Slots(
                    characters: [
                      for (final (character, _) in characters) character,
                    ],
                    at: checked ? characters.length : _at,
                  ),
                ],
                const SizedBox(height: 12),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = math
                          .min(
                            constraints.maxWidth,
                            constraints.maxHeight,
                          )
                          .clamp(0, _largest)
                          .toDouble();
                      return Center(
                        child: switch ((characters, current)) {
                          (null, _) => const AppLoadingIndicator(),
                          (_, (_, final strokes?)) => WritingCanvas(
                            key: ValueKey(_at),
                            strokes: strokes,
                            size: size,
                            hinting: _hinting,
                            revealed: _gaveUp,
                            onStroke: _onStroke,
                            onWritten: _onWritten,
                          ),
                          _ when !writable => Text(
                            l10n.writingNoStrokes,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: muted,
                            ),
                          ),
                          // Written: the character, or the word, as it is.
                          _ => Text(
                            _text,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.displayLarge,
                          ),
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        switch (checked ? null : _said) {
                          StrokeVerdict.wrongOrder => l10n.writingWrongOrder,
                          StrokeVerdict.wrong => l10n.writingWrong,
                          _ => l10n.writingMistakes(_mistakes),
                        },
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: checked || _said == null
                              ? muted
                              : theme.colorScheme.error,
                        ),
                      ),
                    ),
                    if (!checked && current != null)
                      TextButton.icon(
                        onPressed: _hinting ? null : _hint,
                        icon: const Icon(LucideIcons.lightbulb, size: 18),
                        label: Text(l10n.writingHint),
                      )
                    else if (checked && content.type == CardType.character)
                      TextButton.icon(
                        onPressed: () => showCharacterSheet(
                          context,
                          _text,
                          facts: (
                            meanings: content.meanings,
                            onReadings: content.onReadings,
                            kunReadings: content.kunReadings,
                            marks: const [],
                          ),
                          language: ContentLanguages.of(context).front,
                        ),
                        icon: const Icon(LucideIcons.brush, size: 18),
                        label: Text(l10n.kanjiStrokeOrder),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (widget.ratingFailed) ...[
          const RatingFailedBanner(),
          const SizedBox(height: 12),
        ],
        if (checked) ...[
          Text(
            l10n.writingSuggested(ratingLabel(l10n, _suggested)),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: 8),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: widget.ratings(_suggested),
            ),
          ),
        ] else
          FilledButton.tonal(
            onPressed: current == null ? null : _giveUp,
            child: Text(l10n.writingShow),
          ),
      ],
    );
  }
}

/// What to write: a character's meanings (a kana's romaji) and its on and
/// kun readings; a word's reading and meanings.
class const _Prompt({required final CardContent content})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final meanings = [
      if (content.senses.isEmpty)
        ...content.meanings
      else
        for (final sense in content.senses) ...sense.glosses,
    ].where((meaning) => meaning.trim().isNotEmpty).take(4).join(', ');
    final language = ContentLanguages.of(context).front;
    final names = characterReadingNames(l10n, language);
    final readings = switch (content.type) {
      CardType.character => [
        if (content.onReadings.isNotEmpty)
          '${names.on}  ${joinReadings(content.onReadings, language)}',
        if (content.kunReadings.isNotEmpty)
          [
            names.kun ?? l10n.characterKun,
            joinReadings(content.kunReadings, language),
          ].join('  '),
      ],
      _ => [if (content.reading.trim().isNotEmpty) content.reading.trim()],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          meanings,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        for (final line in readings) ...[
          const SizedBox(height: 4),
          Text(
            line,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(color: muted),
          ),
        ],
      ],
    );
  }
}

/// A word's characters as boxes in a row: those before [at] written, the
/// one at [at] being written, the rest empty.
class const _Slots({
  required final List<String> characters,
  required final int at,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (i, character) in characters.indexed)
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: i == at ? colors.primary : colors.outlineVariant,
                width: i == at ? 2 : 1,
              ),
            ),
            child: Text(
              i < at ? character : '',
              style: theme.textTheme.titleLarge,
            ),
          ),
      ],
    );
  }
}
