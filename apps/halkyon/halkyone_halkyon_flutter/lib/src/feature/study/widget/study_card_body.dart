import 'dart:math' as math;

import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/chinese/pinyin_input.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/japanese/kana_input.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/language_tags.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_extras.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/made_by_assistant_mark.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/vocabulary_senses.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/atlas.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/widget/map_of.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/widget/region_map.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/widget/region_names.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/hangul.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/character_readings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/character_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/pdf_page_chip.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/example_word.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/rating_row.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/overflowing_tag_chips_row.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
// Material's Card widget would clash with the domain's Card.
import 'package:material_ui/material_ui.dart' hide Card;

// How each type of card is studied. Every card sits in a section card that
// fills the space above the ratings; front/back and vocabulary cards centre
// their faces in it, and a tap anywhere on them shows or hides the answer.
// Cards answered by picking or sorting have Check below them, and once
// checked, the ratings in its place.

/// The surface a card is studied on: a section card with [header] on top,
/// and [children] below, centred in the height left while they fit,
/// scrolling from the top once they don't. A tap on it calls [onTap].
class const StudyCardSurface({
  /// The row above the card's content (see [StudyCardHeader]).
  required final Widget header,

  /// What the card shows.
  required final List<Widget> children,

  /// Called on a tap anywhere on the card but its buttons.
  final VoidCallback? onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: SectionCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: 16),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                // Clear of the button floating over the card's foot,
                // centred in what it leaves.
                padding: EdgeInsets.only(bottom: StudyButtonRoom.of(context)),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(
                      0,
                      constraints.maxHeight - StudyButtonRoom.of(context),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The room a studied card's text leaves at its foot for what floats over
/// it there ([room]: the study screen's web search button, which stays
/// where it is, the developer's, 19 Dec 2026); none without one.
class const StudyButtonRoom({
  required final double room,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The room below a card's text where [context] is.
  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StudyButtonRoom>()?.room ?? 0;

  @override
  bool updateShouldNotify(StudyButtonRoom oldWidget) => room != oldWidget.room;
}

/// What a card can do while it is studied.
enum _CardAction() {
  tags,
  edit,
  report,
  ask,
  bury,
  delete,
  info,
}

/// The row on top of a studied card: the PDF it was made from, its tags on
/// one line (or a way to add some), and a menu to tag, edit or delete it.
class const StudyCardHeader({
  /// The card.
  required final Card card,

  /// Its tags.
  required final List<Tag> tags,

  /// Opens the tags to choose.
  required final VoidCallback onTags,

  /// Opens the card to edit.
  required final VoidCallback onEdit,

  /// Asks what is wrong with the card, to mark it.
  required final VoidCallback onReport,

  /// Asks about the card in its published studyset's discussions (ADR
  /// 0013); null for a card that isn't from a release.
  final VoidCallback? onAsk,

  /// Sets the card aside until tomorrow.
  required final VoidCallback onBury,

  /// Deletes the card, asking first.
  required final VoidCallback onDelete,

  /// Shows what there is to know about the card.
  required final VoidCallback onInfo,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = Theme.of(context).colorScheme.error;
    // A Viewer changes no card; nobody buries or reports one every member
    // shares (Halkyon's ADR 0044, D35, D36).
    final access = StudysetAccess.of(context);
    PopupMenuItem<_CardAction> item(
      _CardAction action,
      IconData icon,
      String label, {
      Color? color,
    }) => PopupMenuItem(
      value: action,
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(label, style: TextStyle(color: color)),
        contentPadding: EdgeInsets.zero,
        dense: true,
      ),
    );
    return Row(
      children: [
        if (card.content.source case final source?) ...[
          PdfPageChip(key: ValueKey(card.id), source: source),
          const SizedBox(width: 8),
        ],
        if (card.content.web case final passage?) ...[
          WebPassageChip(key: ValueKey(card.id), passage: passage),
          const SizedBox(width: 8),
        ],
        if (tags.isEmpty) ...[
          ActionChip(
            avatar: const Icon(LucideIcons.tag, size: 18),
            label: Text(l10n.cardTagsAdd),
            onPressed: onTags,
          ),
          const Spacer(),
        ] else
          Expanded(
            child: OverflowingTagChipsRow(tags: tags, onPressed: onTags),
          ),
        const SizedBox(width: 4),
        if (card.madeByAssistant) ...[
          const MadeByAssistantMark(size: 18),
          const SizedBox(width: 4),
        ],
        PopupMenuButton<_CardAction>(
          tooltip: l10n.readerCardOptions,
          icon: const Icon(LucideIcons.ellipsisVertical),
          onSelected: (action) => switch (action) {
            _CardAction.tags => onTags(),
            _CardAction.edit => onEdit(),
            _CardAction.report => onReport(),
            _CardAction.ask => onAsk?.call(),
            _CardAction.bury => onBury(),
            _CardAction.delete => onDelete(),
            _CardAction.info => onInfo(),
          },
          itemBuilder: (context) => [
            item(_CardAction.tags, LucideIcons.tag, l10n.cardTagsAdd),
            if (!access.viewOnly)
              item(_CardAction.edit, LucideIcons.pencil, l10n.cardTileEdit),
            if (!access.shared)
              item(_CardAction.report, LucideIcons.flag, l10n.cardReportTitle),
            if (onAsk != null)
              item(
                _CardAction.ask,
                LucideIcons.messageCircleQuestionMark,
                l10n.discussionAskAbout,
              ),
            if (!access.shared)
              item(_CardAction.bury, LucideIcons.moon, l10n.studyBuryCard),
            if (!access.viewOnly)
              item(
                _CardAction.delete,
                LucideIcons.trash2,
                l10n.cardTileDelete,
                color: error,
              ),
            item(_CardAction.info, LucideIcons.info, l10n.moreInfo),
          ],
        ),
      ],
    );
  }
}

/// The hints of a card, under its question: 20 dp below it, centred.
List<Widget> _hintsPart(Card card) => [
  if (card.content.hints.isNotEmpty) ...[
    const SizedBox(height: 20),
    Center(child: HintsButton(hints: card.content.hints)),
  ],
];

/// The answer of a card, once shown: a line with 24 dp on either side, then
/// [answer], and 20 dp below it the card's explanation, if any; until then,
/// "Show answer" 40 dp below the question.
List<Widget> _answerPart(
  BuildContext context, {
  required Card card,
  required bool shown,
  required Widget answer,
  required VoidCallback onShow,
}) => shown
    ? [
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 24),
        answer,
        if (card.content.explanation case final explanation?) ...[
          const SizedBox(height: 20),
          Center(child: ExplanationButton(explanation: explanation)),
        ],
      ]
    : [
        const SizedBox(height: 40),
        Align(
          child: Tooltip(
            message: AppLocalizations.of(
              context,
            ).studyShortcut(AppLocalizations.of(context).studyKeySpace),
            preferBelow: false,
            // Under a mouse alone, as the ratings' keys.
            triggerMode: TooltipTriggerMode.manual,
            waitDuration: keyNameWait,
            exitDuration: keyNameWait,
            child: TextButton(
              onPressed: onShow,
              child: Text(AppLocalizations.of(context).studyShowAnswer),
            ),
          ),
        ),
      ];

/// A front/back card: the question large and centred, and once shown, a
/// line and the answer a size smaller; the other way round when it
/// [asksBack].
class const FrontBackBody({
  required final Card card,

  /// The row above the card's content.
  required final Widget header,
  required final bool asksBack,
  required final bool answerShown,

  /// Shows or hides the answer.
  required final VoidCallback onToggle,

  /// Shows the answer.
  required final VoidCallback onShow,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = card.content;
    final (prompt, answer) = asksBack
        ? (content.back, content.front)
        : (content.front, content.back);
    return StudyCardSurface(
      header: header,
      onTap: onToggle,
      children: [
        HalkyonContentView(
          content: prompt,
          textStyle: theme.textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        ..._hintsPart(card),
        ..._answerPart(
          context,
          card: card,
          shown: answerShown,
          onShow: onShow,
          answer: HalkyonContentView(
            content: answer,
            textStyle: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

/// A word: its expression, large and centred, its reading small above it
/// once the answer shows; then a line and its meanings. Asking its back,
/// the meanings come first.
class const VocabularyBody({
  required final Card card,

  /// The row above the card's content.
  required final Widget header,
  required final bool asksBack,
  required final bool answerShown,

  /// Shows or hides the answer.
  required final VoidCallback onToggle,

  /// Shows the answer.
  required final VoidCallback onShow,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget expression(TextStyle? style, {required bool reading}) =>
        _Expression(card: card, style: style, showReading: reading);
    Widget meanings(TextStyle? style) => card.content.senses.isEmpty
        ? _Meanings(meanings: card.content.meanings, style: style)
        : VocabularySensesView(senses: card.content.senses, style: style);
    return StudyCardSurface(
      header: header,
      onTap: onToggle,
      children: [
        if (asksBack)
          meanings(theme.textTheme.headlineMedium)
        else
          // The reading is part of what is recalled, but for a word usually
          // written in kana: its kanji are rarely seen, so nothing to hide.
          expression(
            theme.textTheme.headlineMedium,
            reading: answerShown || card.content.usuallyKana,
          ),
        ..._hintsPart(card),
        ..._answerPart(
          context,
          card: card,
          shown: answerShown,
          onShow: onShow,
          answer: asksBack
              ? expression(theme.textTheme.headlineSmall, reading: true)
              : meanings(theme.textTheme.headlineSmall),
        ),
      ],
    );
  }
}

/// A character: large and centred, and once shown, a line, its meanings
/// (a kana's romaji), a kanji's on and kun readings, and a way to see how
/// it is written. Asking its back, the meanings come first and the
/// character with its readings answers.
class const CharacterBody({
  required final Card card,

  /// The row above the card's content.
  required final Widget header,
  required final bool asksBack,
  required final bool answerShown,

  /// Shows or hides the answer.
  required final VoidCallback onToggle,

  /// Shows the answer.
  required final VoidCallback onShow,

  /// The studyset's words that use the character, shown with the answer.
  final List<ExampleWord> examples = const [],

  /// Opens a word's card.
  final void Function(ExampleWord word)? onOpenExample,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = card.content;
    final character = Text(
      content.front.plainText.trim(),
      textAlign: TextAlign.center,
      style: theme.textTheme.displayLarge,
    );
    final meanings = Text(
      [
        for (final meaning in content.meanings)
          if (meaning.trim().isNotEmpty) meaning.trim(),
      ].join(', '),
      textAlign: TextAlign.center,
      style: asksBack
          ? theme.textTheme.headlineMedium
          : theme.textTheme.headlineSmall,
    );
    final readings = CharacterReadings(content: content);
    return StudyCardSurface(
      header: header,
      onTap: onToggle,
      children: [
        if (asksBack) meanings else character,
        ..._hintsPart(card),
        ..._answerPart(
          context,
          card: card,
          shown: answerShown,
          onShow: onShow,
          answer: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (asksBack) character else meanings,
              if (content.onReadings.isNotEmpty ||
                  content.kunReadings.isNotEmpty) ...[
                const SizedBox(height: 16),
                readings,
              ],
              if (examples.isNotEmpty) ...[
                const SizedBox(height: 16),
                _ExampleWords(words: examples, onOpen: onOpenExample),
              ],
              // A letter of an alphabet (Greek's) has no strokes drawn.
              if (hasDrawnScript(content.front.plainText)) ...[
                const SizedBox(height: 16),
                Center(
                  child: TextButton.icon(
                    onPressed: () => showCharacterSheet(
                      context,
                      content.front.plainText.trim(),
                      facts: (
                        meanings: content.meanings,
                        onReadings: content.onReadings,
                        kunReadings: content.kunReadings,
                        marks: const [],
                      ),
                      language: ContentLanguages.of(context).front,
                    ),
                    icon: const Icon(LucideIcons.brush, size: 18),
                    label: Text(AppLocalizations.of(context).kanjiStrokeOrder),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A character's words in the studyset, each its writing, reading and
/// first meanings, opening its card.
class const _ExampleWords({
  required final List<ExampleWord> words,
  required final void Function(ExampleWord word)? onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppLocalizations.of(context).kanjiExampleWords,
          textAlign: TextAlign.center,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        for (final word in words)
          InkWell(
            onTap: onOpen == null ? null : () => onOpen!(word),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: word.content.front.plainText.trim(),
                      style: theme.textTheme.titleMedium,
                    ),
                    if (word.content.reading.trim().isNotEmpty)
                      TextSpan(
                        text: '  ${word.content.reading.trim()}',
                        style: muted,
                      ),
                    if (word.content.meanings.isNotEmpty)
                      TextSpan(
                        text: '  ${word.content.meanings.take(2).join(', ')}',
                        style: muted,
                      ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

/// A character's readings, each kind on a line behind its name as the
/// studyset's language names it (a kanji's on and kun, a Chinese
/// character's pinyin, a Hanja's eum and hun), centred.
class const CharacterReadings({required final CardContent content, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final language = ContentLanguages.of(context).front;
    final label = theme.textTheme.labelLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    Widget line(String name, List<String> readings) => Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$name  ', style: label),
          TextSpan(
            text: joinReadings(readings, language),
            style: theme.textTheme.titleMedium,
          ),
        ],
      ),
      textAlign: TextAlign.center,
    );
    final names = characterReadingNames(l10n, language);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        if (content.onReadings.isNotEmpty) line(names.on, content.onReadings),
        if (content.kunReadings.isNotEmpty)
          line(names.kun ?? l10n.characterKun, content.kunReadings),
      ],
    );
  }
}

/// A word whose reading is typed: its expression large and centred, a
/// field for the reading in kana (romaji turn into kana as typed, the
/// device's own Japanese input works too), Check below the card or Enter;
/// once checked, whether it was right, what was typed beside the reading,
/// the word's meanings, and the ratings.
class const TypedReadingBody({
  required final Card card,

  /// The row above the card's content.
  required final Widget header,
  required final bool checked,
  required final VoidCallback onCheck,

  /// The ratings, shown once checked.
  required final Widget ratings,

  /// Whether the last rating of the card couldn't be kept.
  final bool ratingFailed = false,

  /// Asks an assistant why the reading typed, as shown, isn't the card's
  /// (ADR 0021, D54); no Why? without.
  final ValueChanged<String>? onWhy,
  super.key,
}) extends StatefulWidget {
  @override
  State<TypedReadingBody> createState() => _TypedReadingBodyState();
}

class _TypedReadingBodyState() extends State<TypedReadingBody> {
  final _typed = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Check follows whether anything is typed.
    _typed.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  /// Whether the card's reading is pinyin (a studyset in Chinese), else
  /// kana.
  bool get _pinyin => isPinyin(
    widget.card.content.reading,
    language: ContentLanguages.of(context).front,
  );

  /// Whether what was typed is the card's reading, or one of them: kana
  /// read in each way it can be ([typedReadings]); pinyin with its tones
  /// ([pinyinKey]).
  bool get _right => _pinyin
      ? givenPinyin(
          widget.card.content.reading,
        ).contains(pinyinKey(_typed.text))
      : typedReadings(
          _typed.text,
        ).any(givenReadings(widget.card.content.reading).contains);

  void _check() {
    if (_typed.text.trim().isNotEmpty && !widget.checked) {
      widget.onCheck();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final content = widget.card.content;
    final right = _right;
    final mark = right ? theme.extras.success : theme.colorScheme.error;
    // What was typed, as it shows: in kana, or with tone marks.
    final typed = _pinyin
        ? withToneMarks(_typed.text.trim())
        : romajiToHiragana(_typed.text.trim(), finished: true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: StudyCardSurface(
            header: widget.header,
            children: [
              _Expression(
                card: widget.card,
                style: theme.textTheme.headlineMedium,
                showReading: widget.checked,
              ),
              ..._hintsPart(widget.card),
              const SizedBox(height: 24),
              if (!widget.checked)
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: TextField(
                      maxLength: TextLimits.phrase,
                      buildCounter: nearLimitCounter,
                      controller: _typed,
                      autofocus: true,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge,
                      inputFormatters: [
                        if (_pinyin)
                          const PinyinInputFormatter()
                        else
                          const KanaInputFormatter(),
                      ],
                      // Romaji and pinyin as typed: no corrections,
                      // suggestions or curly quotes (n' is ん, xi'an).
                      autocorrect: false,
                      enableSuggestions: false,
                      smartQuotesType: SmartQuotesType.disabled,
                      smartDashesType: SmartDashesType.disabled,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        hintText: _pinyin
                            ? l10n.studyTypedHintPinyin
                            : l10n.studyTypedHint,
                        border: const OutlineInputBorder(),
                      ),
                      // Done with nothing typed keeps the field, and its
                      // keyboard, rather than letting go.
                      onEditingComplete: _check,
                    ),
                  ),
                )
              else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      right ? LucideIcons.circleCheckBig : LucideIcons.circleX,
                      color: mark,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        right
                            ? l10n.studyTypedRight
                            : l10n.studyTypedWrong(typed),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: mark,
                        ),
                      ),
                    ),
                  ],
                ),
                if (widget.onWhy case final onWhy? when !right)
                  Center(
                    child: TextButton.icon(
                      icon: const Icon(LucideIcons.messageCircleQuestion),
                      label: Text(l10n.studyTypedWhy),
                      onPressed: () => onWhy(typed),
                    ),
                  ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 24),
                if (content.senses.isEmpty)
                  _Meanings(
                    meanings: content.meanings,
                    style: theme.textTheme.headlineSmall,
                  )
                else
                  VocabularySensesView(
                    senses: content.senses,
                    style: theme.textTheme.headlineSmall,
                  ),
                if (content.explanation case final explanation?) ...[
                  const SizedBox(height: 20),
                  Center(child: ExplanationButton(explanation: explanation)),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _CheckOrRate(
          checked: widget.checked,
          canCheck: _typed.text.trim().isNotEmpty,
          onCheck: _check,
          ratings: widget.ratings,
          ratingFailed: widget.ratingFailed,
        ),
      ],
    );
  }
}

/// A word's expression in [style], centred, with its reading above it in a
/// little over half the size when [showReading].
class const _Expression({
  required final Card card,
  required final TextStyle? style,
  required final bool showReading,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reading = card.content.reading.trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showReading && reading.isNotEmpty) ...[
          Text(
            shownReading(reading, ContentLanguages.of(context).front),
            textAlign: TextAlign.center,
            style: (style ?? const TextStyle()).copyWith(
              fontSize: (style?.fontSize ?? 16) * 0.55,
              fontWeight: FontWeight.w400,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
        ],
        HalkyonContentView(
          content: card.content.front,
          textStyle: style,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// A word's meanings in [style]: one alone centred, several numbered.
class const _Meanings({
  required final List<String> meanings,
  required final TextStyle? style,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final shown = [
      for (final meaning in meanings)
        if (meaning.trim().isNotEmpty) meaning.trim(),
    ];
    if (shown.length < 2) {
      return Text(shown.join(), textAlign: TextAlign.center, style: style);
    }
    final markerStyle = style?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    // Every number takes the width of the widest, so the meanings line up.
    final markerWidth =
        (TextPainter(
          text: TextSpan(text: '${shown.length}.', style: markerStyle),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout()).width +
        6;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, meaning) in shown.indexed)
          Padding(
            padding: EdgeInsets.only(bottom: i == shown.length - 1 ? 0 : 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: markerWidth,
                  child: Text('${i + 1}.', style: markerStyle, maxLines: 1),
                ),
                Expanded(child: Text(meaning, style: style)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Below a card answered by picking or sorting: Check, full width, once
/// [canCheck]; once [checked], the [ratings] in its place, beneath a word
/// that the last rating wasn't kept when [ratingFailed].
class const _CheckOrRate({
  required final bool checked,
  required final bool canCheck,
  required final VoidCallback onCheck,
  required final Widget ratings,
  required final bool ratingFailed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (ratingFailed) ...[
        const RatingFailedBanner(),
        const SizedBox(height: 12),
      ],
      _button(context),
    ],
  );

  Widget _button(BuildContext context) => checked
      ? Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ratings,
          ),
        )
      : FilledButton(
          onPressed: canCheck ? onCheck : null,
          child: Text(AppLocalizations.of(context).studyCheck),
        );
}

/// A multiple-choice card: the question large and centred, what to pick,
/// and its answers shuffled, picked by tapping (several when several are
/// right); below the card Check, and once checked, the right answers green,
/// wrong picks red, and the ratings.
class const MultipleChoiceBody({
  required final Card card,

  /// The row above the card's content.
  required final Widget header,

  /// What is asked, when not the card's own content: a word quizzed as
  /// multiple choice.
  final CardContent? asked,
  required final bool checked,
  required final VoidCallback onCheck,

  /// The ratings, shown once checked.
  required final Widget ratings,

  /// Whether the last rating of the card couldn't be kept.
  final bool ratingFailed = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<MultipleChoiceBody> createState() => _MultipleChoiceBodyState();
}

class _MultipleChoiceBodyState() extends State<MultipleChoiceBody> {
  CardContent get _content => widget.asked ?? widget.card.content;

  late final List<int> _order = [
    for (var i = 0; i < _content.answers.length; i++) i,
  ]..shuffle(math.Random());
  final _picked = <int>{};

  bool get _several =>
      _content.answers.where((answer) => answer.correct).length > 1;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final answers = _content.answers;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: StudyCardSurface(
            header: widget.header,
            children: [
              HalkyonContentView(
                content: _content.front,
                textStyle: theme.textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              if (widget.card.content.hints.isNotEmpty) ...[
                const SizedBox(height: 16),
                Center(child: HintsButton(hints: widget.card.content.hints)),
              ],
              const SizedBox(height: 20),
              Text(
                _several ? l10n.studySelectAll : l10n.studySelectOne,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              for (final i in _order) ...[
                _Option(
                  answer: answers[i],
                  picked: _picked.contains(i),
                  checked: widget.checked,
                  several: _several,
                  onTap: widget.checked
                      ? null
                      : () => setState(() {
                          if (!_picked.remove(i)) {
                            if (!_several) {
                              _picked.clear();
                            }
                            _picked.add(i);
                          }
                        }),
                ),
                const SizedBox(height: 8),
              ],
              if (widget.checked)
                if (widget.card.content.explanation
                    case final explanation?) ...[
                  const SizedBox(height: 12),
                  Center(child: ExplanationButton(explanation: explanation)),
                ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _CheckOrRate(
          checked: widget.checked,
          canCheck: _picked.isNotEmpty,
          onCheck: widget.onCheck,
          ratings: widget.ratings,
          ratingFailed: widget.ratingFailed,
        ),
      ],
    );
  }
}

/// An answer to pick: a mark before it, a box where [several] are right
/// and a circle where one is; once checked, whether it was right.
class const _Option({
  required final CardAnswer answer,
  required final bool picked,
  required final bool checked,
  required final bool several,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final success = theme.extras.success;
    final (Color border, double width, Color? fill) = switch ((
      checked,
      picked,
    )) {
      (true, _) when answer.correct => (
        success,
        2,
        success.withValues(alpha: 0.08),
      ),
      (true, true) => (colors.error, 2, colors.error.withValues(alpha: 0.08)),
      (false, true) => (
        colors.primary,
        2,
        colors.primary.withValues(alpha: 0.06),
      ),
      _ => (colors.outlineVariant, 1, null),
    };
    final mark = checked
        ? switch ((answer.correct, picked)) {
            (true, true) => Icon(
              LucideIcons.circleCheckBig,
              size: 22,
              color: success,
            ),
            (true, false) => Icon(
              LucideIcons.circleCheck,
              size: 22,
              color: success.withValues(alpha: 0.7),
            ),
            (false, true) => Icon(
              LucideIcons.circleX,
              size: 22,
              color: colors.error,
            ),
            (false, false) => Icon(
              LucideIcons.circle,
              size: 22,
              color: colors.outline,
            ),
          }
        : Icon(
            // Filled marks, which Lucide doesn't draw.
            switch ((several, picked)) {
              (true, true) => Icons.check_box,
              (true, false) => Icons.check_box_outline_blank,
              (false, true) => Icons.check_circle,
              (false, false) => Icons.radio_button_unchecked,
            },
            size: 22,
            color: picked ? colors.primary : colors.outline,
          );
    return Material(
      color: fill ?? colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: border, width: width),
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              mark,
              const SizedBox(width: 12),
              // The text lets taps through to the option: the editor
              // showing it would take them for selecting text.
              Expanded(
                child: IgnorePointer(
                  child: HalkyonContentView(
                    content: answer.content,
                    textStyle: theme.textTheme.bodyLarge,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A matching card: what to sort, then the categories, and below them the
/// items still to place, dragged onto a category, or tapped and then a
/// category; a placed item tapped goes back. Below the card Check once all
/// are placed, then each placement right or wrong and the ratings.
class const MatchingBody({
  required final Card card,
  required final bool checked,
  required final VoidCallback onCheck,

  /// The ratings, shown once checked.
  required final Widget ratings,

  /// Whether the last rating of the card couldn't be kept.
  final bool ratingFailed = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<MatchingBody> createState() => _MatchingBodyState();
}

class _MatchingBodyState() extends State<MatchingBody> {
  late final List<int> _order = [
    for (var i = 0; i < widget.card.content.matching.items.length; i++) i,
  ]..shuffle(math.Random());

  /// Where each placed item went, by item index.
  final _placed = <int, int>{};

  /// The item tapped, to place by tapping a category.
  int? _held;

  void _place(int item, int target) => setState(() {
    _placed[item] = target;
    _held = null;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final matching = widget.card.content.matching;
    final loose = [
      for (final i in _order)
        if (!_placed.containsKey(i)) i,
    ];
    Widget item(int i, {bool? right}) => _Item(
      text: matching.items[i].text,
      index: i,
      held: _held == i,
      right: right,
      onTap: widget.checked
          ? null
          : _placed.containsKey(i)
          // Back to the items still to place.
          ? () => setState(() => _placed.remove(i))
          : () => setState(() => _held = _held == i ? null : i),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SectionCard(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              // Clear of the button floating over the card's foot.
              padding: EdgeInsets.only(bottom: StudyButtonRoom.of(context)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!widget.card.content.front.isBlank) ...[
                    HalkyonContentView(
                      content: widget.card.content.front,
                      textStyle: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (widget.card.content.hints.isNotEmpty) ...[
                    Center(
                      child: HintsButton(hints: widget.card.content.hints),
                    ),
                    const SizedBox(height: 16),
                  ],
                  for (final (t, target) in matching.targets.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DragTarget<int>(
                        onWillAcceptWithDetails: (_) => !widget.checked,
                        onAcceptWithDetails: (details) =>
                            _place(details.data, t),
                        builder: (context, candidates, _) {
                          final hovering =
                              candidates.isNotEmpty ||
                              (_held != null && !widget.checked);
                          final placed = [
                            for (final MapEntry(key: i, value: placedIn)
                                in _placed.entries)
                              if (placedIn == t) i,
                          ]..sort();
                          return InkWell(
                            onTap: _held == null || widget.checked
                                ? null
                                : () => _place(_held!, t),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: hovering
                                    ? colors.primary.withValues(alpha: 0.12)
                                    : colors.surface,
                                border: Border.all(
                                  color: hovering
                                      ? colors.primary
                                      : colors.outlineVariant,
                                  width: hovering ? 2 : 1,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    target,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  if (placed.isEmpty)
                                    Text(
                                      l10n.studyMatchingDropHere,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                            fontStyle: FontStyle.italic,
                                          ),
                                    )
                                  else
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        for (final i in placed)
                                          item(
                                            i,
                                            right: widget.checked
                                                ? matching.items[i].target == t
                                                : null,
                                          ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.studyMatchingInstructions,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (loose.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        l10n.studyMatchingAllPlaced,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [for (final i in loose) item(i)],
                    ),
                  if (widget.checked)
                    if (widget.card.content.explanation
                        case final explanation?) ...[
                      const SizedBox(height: 16),
                      Center(
                        child: ExplanationButton(explanation: explanation),
                      ),
                    ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _CheckOrRate(
          checked: widget.checked,
          canCheck: loose.isEmpty,
          onCheck: widget.onCheck,
          ratings: widget.ratings,
          ratingFailed: widget.ratingFailed,
        ),
      ],
    );
  }
}

/// An item to sort: a chip, draggable until checked, and tappable to hold
/// or to take back; once checked, marked right or wrong.
class const _Item({
  required final String text,
  required final int index,
  required final VoidCallback? onTap,
  final bool held = false,
  final bool? right,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = switch (right) {
      true => theme.extras.success,
      false => colors.error,
      null => held ? colors.primary : null,
    };
    Widget chip({bool lifted = false}) => Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: accent?.withValues(alpha: 0.12) ?? colors.secondaryContainer,
            borderRadius: BorderRadius.circular(8),
            border: accent == null
                ? null
                : Border.all(color: accent, width: 1.5),
            boxShadow: lifted
                ? const [BoxShadow(color: Colors.black26, blurRadius: 4)]
                : null,
          ),
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: accent == null
                  ? colors.onSecondaryContainer
                  : colors.onSurface,
            ),
          ),
        ),
      ),
    );
    if (right != null) {
      return chip();
    }
    return Draggable<int>(
      data: index,
      feedback: chip(lifted: true),
      childWhenDragging: Opacity(opacity: 0.3, child: chip()),
      child: chip(),
    );
  }
}

/// A question on a map: the question, centred, the map filling the card,
/// and below it what is picked; below the card Check, and once checked, the
/// right region green and a wrong pick red, said beneath, and the ratings.
class const MapBody({
  required final Card card,

  /// The regions the session's map questions point at, which the map opens
  /// around.
  required final Set<String> around,

  /// The row above the card's content.
  required final Widget header,
  required final bool checked,
  required final VoidCallback onCheck,

  /// The ratings, shown once checked.
  required final Widget ratings,

  /// Whether the last rating of the card couldn't be kept.
  final bool ratingFailed = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<MapBody> createState() => _MapBodyState();
}

class _MapBodyState() extends State<MapBody> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = widget.card.content;
    final right = content.mapRegion;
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
                HalkyonContentView(
                  content: content.front,
                  textStyle: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                if (content.hints.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Center(child: HintsButton(hints: content.hints)),
                ],
                const SizedBox(height: 12),
                Expanded(
                  child: MapOf(
                    mapId: content.map!,
                    builder: (context, atlas) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: RegionMap(
                            atlas: atlas,
                            around: widget.around,
                            // A prefecture's question opens Japan at a tap,
                            // a country's picks it.
                            countryTaps: atlas.mapOf(right) == atlas.world
                                ? CountryTaps.pick
                                : CountryTaps.open,
                            // Japan's regions named before the answer would
                            // give it away.
                            namesCountryParts: widget.checked,
                            selected: widget.checked ? null : _picked,
                            right: widget.checked ? right : null,
                            wrong: widget.checked && _picked != right
                                ? _picked
                                : null,
                            onRegionTapped: widget.checked
                                ? null
                                : (code) => setState(() => _picked = code),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _MapCaption(
                          atlas: atlas,
                          picked: _picked,
                          right: right,
                          checked: widget.checked,
                        ),
                        if (widget.checked)
                          if (content.explanation case final explanation?) ...[
                            const SizedBox(height: 12),
                            Center(
                              child: ExplanationButton(
                                explanation: explanation,
                              ),
                            ),
                          ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _CheckOrRate(
          checked: widget.checked,
          canCheck: _picked != null,
          onCheck: widget.onCheck,
          ratings: widget.ratings,
          ratingFailed: widget.ratingFailed,
        ),
      ],
    );
  }
}

/// What is picked on the map, or once checked whether it was right and
/// what was: one centred line.
class const _MapCaption({
  required final Atlas atlas,
  required final String? picked,
  required final String? right,
  required final bool checked,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.labelLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    String? name(String? code) => switch (atlas.region(code)) {
      final region? => switch (regionOtherName(
        context,
        atlas.mapOf(code)!,
        region,
      )) {
        final other? => '${regionName(context, region)} ($other)',
        null => regionName(context, region),
      },
      null => null,
    };
    final (text, style) = switch ((checked, name(picked), name(right))) {
      (false, null, _) => (l10n.studyMapTapPrompt, muted),
      (false, final picked?, _) => (l10n.studyMapSelected(picked), muted),
      (true, _, final answer) when picked == right => (
        answer == null ? l10n.studyCorrect : l10n.studyCorrectLabel(answer),
        theme.textTheme.labelLarge?.copyWith(
          color: theme.extras.success,
          fontWeight: FontWeight.w600,
        ),
      ),
      (true, null, final answer) => (l10n.studyMapAnswer(answer ?? ''), muted),
      (true, final picked?, final answer) => (
        l10n.studyMapPickedAnswer(picked, answer ?? ''),
        muted,
      ),
    };
    return Text(text, textAlign: TextAlign.center, style: style);
  }
}

/// That the card's rating couldn't be kept, on the error colours.
class const RatingFailedBanner({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.circleAlert, color: colors.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              AppLocalizations.of(context).studyRatingFailed,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
