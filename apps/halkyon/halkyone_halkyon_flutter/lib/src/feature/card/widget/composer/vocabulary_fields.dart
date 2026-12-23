import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/card/model/jmdict_tags.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/language_tags.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A word's reading and meanings, the main meaning first: plain one-line
/// fields, as readings and meanings are short. A word with senses (from a
/// dictionary) shows them instead: each numbered with its grammar codes,
/// its translations to write. Its own text is the truth while it shows;
/// give it a key per card, so another card starts afresh.
class const VocabularyFields({
  /// The reading.
  required final String reading,

  /// The meanings.
  required final List<String> meanings,

  /// Called with the reading after every change.
  required final ValueChanged<String> onReadingChanged,

  /// Called with all meanings after every change, blank rows included.
  required final ValueChanged<List<String>> onMeaningsChanged,

  /// The word's senses; empty for a word of meanings alone.
  final List<VocabularySense> senses = const [],

  /// Called with all senses after every change, blank glosses included.
  final ValueChanged<List<VocabularySense>>? onSensesChanged,
  super.key,
}) extends StatefulWidget {
  @override
  State<VocabularyFields> createState() => _VocabularyFieldsState();
}

class _VocabularyFieldsState() extends State<VocabularyFields> {
  late final _reading = TextEditingController(text: widget.reading);
  late final _meanings = [
    for (final meaning in widget.meanings.isEmpty ? [''] : widget.meanings)
      TextEditingController(text: meaning),
  ];

  @override
  void dispose() {
    _reading.dispose();
    for (final meaning in _meanings) {
      meaning.dispose();
    }
    super.dispose();
  }

  void _emitMeanings() =>
      widget.onMeaningsChanged([for (final meaning in _meanings) meaning.text]);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.labelMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.vocabularyReading, style: labelStyle),
        const SizedBox(height: 8),
        TextField(
          readOnly: StudysetAccess.of(context).viewOnly,
          maxLength: TextLimits.phrase,
          buildCounter: nearLimitCounter,
          controller: _reading,
          decoration: InputDecoration(
            // What a word's reading is in its language: Japanese's kana,
            // Chinese's pinyin, elsewhere how it is said.
            hintText: switch (primaryLanguageOf(
              ContentLanguages.of(context).front,
            )) {
              '' || 'ja' => l10n.vocabularyReadingHint,
              'zh' => l10n.vocabularyReadingHintPinyin,
              _ => l10n.vocabularyReadingHintPronunciation,
            },
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          onChanged: widget.onReadingChanged,
        ),
        const SizedBox(height: 24),
        Text(l10n.vocabularyMeanings, style: labelStyle),
        const SizedBox(height: 8),
        if (widget.senses.isNotEmpty)
          _SenseFields(
            senses: widget.senses,
            onChanged: widget.onSensesChanged ?? (_) {},
          )
        else ...[
          for (final (i, meaning) in _meanings.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      readOnly: StudysetAccess.of(context).viewOnly,
                      maxLength: TextLimits.phrase,
                      buildCounter: nearLimitCounter,
                      controller: meaning,
                      decoration: InputDecoration(
                        hintText: i == 0
                            ? l10n.vocabularyPrimaryMeaningHint
                            : l10n.vocabularyMeaningHint,
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (_) => _emitMeanings(),
                    ),
                  ),
                  if (_meanings.length > 1)
                    IconButton(
                      tooltip: l10n.vocabularyRemoveMeaning,
                      icon: const Icon(LucideIcons.x, size: 18),
                      onPressed: () {
                        setState(() => _meanings.removeAt(i).dispose());
                        _emitMeanings();
                      },
                    ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(
                () => _meanings.add(TextEditingController()),
              ),
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(l10n.vocabularyAddMeaning),
            ),
          ),
        ],
      ],
    );
  }
}

/// A word's senses to write: each numbered, its grammar codes beside the
/// number and a way to remove it, its translations below, and a way to add
/// a translation or a sense. The codes come from the dictionary and stay as
/// they are.
class const _SenseFields({
  required final List<VocabularySense> senses,
  required final ValueChanged<List<VocabularySense>> onChanged,
}) extends StatefulWidget {
  @override
  State<_SenseFields> createState() => _SenseFieldsState();
}

class _SenseFieldsState() extends State<_SenseFields> {
  late final _senses = [...widget.senses];
  late final _glosses = [
    for (final sense in widget.senses)
      [
        for (final gloss in sense.glosses.isEmpty ? [''] : sense.glosses)
          TextEditingController(text: gloss),
      ],
  ];

  @override
  void dispose() {
    for (final glosses in _glosses) {
      for (final gloss in glosses) {
        gloss.dispose();
      }
    }
    super.dispose();
  }

  void _emit() => widget.onChanged([
    for (final (i, sense) in _senses.indexed)
      VocabularySense(
        glosses: [for (final gloss in _glosses[i]) gloss.text],
        label: sense.label,
        pos: sense.pos,
        misc: sense.misc,
        field: sense.field,
        dialect: sense.dialect,
      ),
  ]);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, sense) in _senses.indexed) ...[
          Row(
            children: [
              Text(
                '${i + 1}.',
                style: theme.textTheme.titleSmall?.copyWith(color: muted),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  [for (final code in sense.tags) jmdictTag(code).abbr].join(
                    ', ',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: muted,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.vocabularyRemoveSense,
                icon: const Icon(LucideIcons.trash2, size: 18),
                onPressed: () {
                  setState(() {
                    _senses.removeAt(i);
                    for (final gloss in _glosses.removeAt(i)) {
                      gloss.dispose();
                    }
                  });
                  _emit();
                },
              ),
            ],
          ),
          for (final (g, gloss) in _glosses[i].indexed)
            Padding(
              padding: const EdgeInsets.only(left: 24, bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      readOnly: StudysetAccess.of(context).viewOnly,
                      maxLength: TextLimits.phrase,
                      buildCounter: nearLimitCounter,
                      controller: gloss,
                      decoration: InputDecoration(
                        hintText: l10n.vocabularyGlossHint,
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (_) => _emit(),
                    ),
                  ),
                  if (_glosses[i].length > 1)
                    IconButton(
                      tooltip: l10n.vocabularyRemoveGloss,
                      icon: const Icon(LucideIcons.x, size: 18),
                      onPressed: () {
                        setState(() => _glosses[i].removeAt(g).dispose());
                        _emit();
                      },
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () =>
                    setState(() => _glosses[i].add(TextEditingController())),
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l10n.vocabularyAddGloss),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() {
              _senses.add(const VocabularySense(glosses: []));
              _glosses.add([TextEditingController()]);
            }),
            icon: const Icon(LucideIcons.plus, size: 18),
            label: Text(l10n.vocabularyAddSense),
          ),
        ),
      ],
    );
  }
}
