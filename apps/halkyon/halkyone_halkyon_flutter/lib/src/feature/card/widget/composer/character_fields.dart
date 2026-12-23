import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/language_tags.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/character_readings.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A character's meanings, the main one first (a kana's romaji), and a
/// kanji's on and kun readings, each kind on one line as dictionaries list
/// them (`ショク、ジキ`). Its own text is the truth while it shows; give it
/// a key per card, so another card starts afresh.
class const CharacterFields({
  /// The meanings.
  required final List<String> meanings,

  /// The on readings.
  required final List<String> onReadings,

  /// The kun readings.
  required final List<String> kunReadings,

  /// Called with all meanings after every change, blank rows included.
  required final ValueChanged<List<String>> onMeaningsChanged,

  /// Called with the on readings after every change.
  required final ValueChanged<List<String>> onOnReadingsChanged,

  /// Called with the kun readings after every change.
  required final ValueChanged<List<String>> onKunReadingsChanged,
  super.key,
}) extends StatefulWidget {
  @override
  State<CharacterFields> createState() => _CharacterFieldsState();
}

class _CharacterFieldsState() extends State<CharacterFields> {
  late final _meanings = [
    for (final meaning in widget.meanings.isEmpty ? [''] : widget.meanings)
      TextEditingController(text: meaning),
  ];
  late final _language = ContentLanguages.of(context).front;
  late final _on = TextEditingController(
    text: joinReadings(widget.onReadings, _language),
  );
  late final _kun = TextEditingController(
    text: joinReadings(widget.kunReadings, _language),
  );

  @override
  void dispose() {
    for (final meaning in _meanings) {
      meaning.dispose();
    }
    _on.dispose();
    _kun.dispose();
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
    Widget readings(
      String label,
      String hint,
      TextEditingController controller,
      ValueChanged<List<String>> onChanged,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: labelStyle),
        const SizedBox(height: 8),
        TextField(
          readOnly: StudysetAccess.of(context).viewOnly,
          maxLength: TextLimits.phrase,
          buildCounter: nearLimitCounter,
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          onChanged: (text) => onChanged(splitReadings(text)),
        ),
      ],
    );
    final fields = characterReadingFields(l10n, _language);
    final kun = fields.kun;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.vocabularyMeanings, style: labelStyle),
        const SizedBox(height: 8),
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
                      hintText: switch ((i, primaryLanguageOf(_language))) {
                        (> 0, _) => l10n.vocabularyMeaningHint,
                        (_, '' || 'ja') => l10n.characterPrimaryMeaningHint,
                        _ => l10n.characterPrimaryMeaningHintLetter,
                      },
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
            onPressed: () =>
                setState(() => _meanings.add(TextEditingController())),
            icon: const Icon(LucideIcons.plus, size: 18),
            label: Text(l10n.vocabularyAddMeaning),
          ),
        ),
        const SizedBox(height: 24),
        readings(
          fields.on.label,
          fields.on.hint,
          _on,
          widget.onOnReadingsChanged,
        ),
        // Chinese has no native readings: none to write, unless a card
        // brought some.
        if (kun != null || _kun.text.isNotEmpty) ...[
          const SizedBox(height: 24),
          readings(
            kun?.label ?? l10n.characterKunReadings,
            kun?.hint ?? l10n.characterKunReadingsHint,
            _kun,
            widget.onKunReadingsChanged,
          ),
        ],
      ],
    );
  }
}
