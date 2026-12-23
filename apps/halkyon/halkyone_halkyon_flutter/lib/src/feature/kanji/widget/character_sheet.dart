import 'dart:async';

import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/character_strokes.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/character_readings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/stroke_order_view.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// What there is to know of a character, besides how it is written: its
/// meanings (a kana's romaji), its on and kun readings, and marks such as
/// its level and school grade.
typedef CharacterFacts = ({
  List<String> meanings,
  List<String> onReadings,
  List<String> kunReadings,
  List<String> marks,
});

/// Shows how [character] is written in [language] (its strokes played in
/// order, in its shapes: a Chinese character as Chinese writes it), with
/// [facts] named as the language names them, its stroke count and the
/// characters it is built from. A sheet is a route of its own, beyond the
/// studyset's language scope, so the language comes along.
Future<void> showCharacterSheet(
  BuildContext context,
  String character, {
  CharacterFacts facts = (
    meanings: const [],
    onReadings: const [],
    kunReadings: const [],
    marks: const [],
  ),
  String? language,
}) => showAdaptiveSheet<void>(
  context,
  builder: (context) => _CharacterSheet(
    character: character,
    facts: facts,
    language: language,
  ),
);

class const _CharacterSheet({
  required final String character,
  required final CharacterFacts facts,
  final String? language,
}) extends StatefulWidget {
  @override
  State<_CharacterSheet> createState() => _CharacterSheetState();
}

class _CharacterSheetState() extends State<_CharacterSheet> {
  CharacterStrokes? _strokes;
  var _loading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading && _strokes == null) {
      final strokes = Dependencies.of(context).strokes;
      _strokes = strokes.read(widget.character, language: widget.language);
      if (_strokes != null) {
        _loading = false;
      } else {
        unawaited(
          _load(
            strokes.strokesOf(widget.character, language: widget.language),
          ),
        );
      }
    }
  }

  Future<void> _load(Future<CharacterStrokes?> strokes) async {
    final found = await strokes;
    if (mounted) {
      setState(() {
        _strokes = found;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final facts = widget.facts;
    final strokes = _strokes;
    final names = characterReadingNames(l10n, widget.language);
    final meanings = facts.meanings
        .where((meaning) => meaning.trim().isNotEmpty)
        .join(', ');
    Widget readings(String name, List<String> readings) => Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$name  ',
            style: theme.textTheme.labelLarge?.copyWith(color: muted),
          ),
          TextSpan(
            text: joinReadings(readings, widget.language),
            style: theme.textTheme.titleMedium,
          ),
        ],
      ),
      textAlign: TextAlign.center,
    );
    return SheetScaffold(
      title: widget.character,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Center(
            child: switch ((strokes, _loading)) {
              (final strokes?, _) => StrokeOrderView(strokes: strokes),
              (null, true) => const SizedBox.square(
                dimension: 200,
                child: Center(child: AppLoadingIndicator()),
              ),
              (null, false) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  l10n.kanjiNoStrokes,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
              ),
            },
          ),
          if (strokes != null)
            Text(
              l10n.dictionaryStrokes(strokes.paths.length),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
          if (meanings.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              meanings,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
          ],
          if (facts.onReadings.isNotEmpty || facts.kunReadings.isNotEmpty)
            const SizedBox(height: 12),
          if (facts.onReadings.isNotEmpty) readings(names.on, facts.onReadings),
          if (facts.kunReadings.isNotEmpty) ...[
            const SizedBox(height: 4),
            readings(names.kun ?? l10n.characterKun, facts.kunReadings),
          ],
          if (facts.marks.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              facts.marks.join(' · '),
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ],
          if (strokes != null && strokes.components.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(l10n.kanjiComponents, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final component in strokes.components)
                  ActionChip(
                    label: Text(
                      component,
                      style: theme.textTheme.titleMedium,
                    ),
                    tooltip: l10n.kanjiStrokeOrder,
                    onPressed: () => showCharacterSheet(
                      context,
                      component,
                      language: widget.language,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
