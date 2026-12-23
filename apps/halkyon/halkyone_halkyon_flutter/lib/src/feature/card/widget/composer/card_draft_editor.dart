import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/studyset_files.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_host.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/language_tags.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/conflict_versions.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_composer_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/answers_editor.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/card_face.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/character_fields.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/field_label.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/matching_fields.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/vocabulary_fields.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/made_by_assistant_mark.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/dictionary_lookup_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/studyset_dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/geo_map_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/geo_map.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/widget/map_of.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/widget/region_names.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/widget/region_picker.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_chip.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_picker_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tags_pill.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What kind of card the composer writes, as its type switch offers them: a
/// flashcard is a front/back card with one answer and a multiple-choice card
/// with more.
enum CardKind() {
  /// A front/back or multiple-choice card.
  flashcard,

  /// A word.
  vocabulary,

  /// Items to sort.
  matching,

  /// A region to point at on a map: a multiple-choice card drawn on it.
  map,

  /// A kanji or a kana.
  character;

  /// The kind of [content].
  static CardKind of(CardContent content) => switch (content.type) {
    CardType.multipleChoice when content.map != null => map,
    CardType.frontBack || CardType.multipleChoice => flashcard,
    CardType.vocabulary => vocabulary,
    CardType.matching => matching,
    CardType.character => character,
  };

  /// [content] as this kind, every field kept for switching back but the
  /// map, which makes a map question.
  CardContent apply(CardContent content) {
    final plain = content.withField(CardField.map, null);
    return switch (this) {
      flashcard => plain.copyWith(
        type: content.answers.length > 1
            ? CardType.multipleChoice
            : CardType.frontBack,
      ),
      vocabulary => plain.copyWith(type: CardType.vocabulary),
      matching => plain.copyWith(type: CardType.matching),
      character => plain.copyWith(type: CardType.character),
      // Only an answer naming a region is one on a map.
      map => content.copyWith(
        type: CardType.multipleChoice,
        map: content.map ?? worldMapId,
        answers: [
          for (final answer in content.answers)
            if (answer.region != null) answer,
        ],
      ),
    };
  }
}

/// The answers of a flashcard: a front/back card's back as its one right
/// answer.
List<CardAnswer> answersOf(CardContent content) =>
    content.type == CardType.multipleChoice && content.answers.length > 1
    ? content.answers
    : [CardAnswer(content: content.back, correct: true)];

/// [content] with [answers]: one makes a front/back card of it, more a
/// multiple-choice card.
CardContent withAnswers(CardContent content, List<CardAnswer> answers) =>
    answers.length == 1
    ? content
          .copyWith(type: CardType.frontBack, back: answers.single.content)
          .withField(CardField.answers, const <CardAnswer>[])
    : content.copyWith(type: CardType.multipleChoice, answers: answers);

/// How tall a hint's or the explanation's editor opens at least: lower than
/// the question's and the answer's, as they are mostly a line or two.
const extraEditorHeight = 200.0;

/// The composer's editor pane for [draft]: its tags and actions on top, its
/// type, the front, and below a line its answer side as its type has it.
/// Fields devices changed differently come first, each with its versions.
class const CardDraftEditor({
  /// The card being written.
  required final CardDraft draft,

  /// What is pinned for the next card.
  required final Set<CardPin> pins,

  /// The person's tags.
  required final Tagging tagging,

  /// The regions the studyset's map questions point at, which a map opens
  /// around.
  required final Set<String> mapRegions,

  /// Whether the front opens as an editor, for a card just added.
  required final bool focusFront,

  /// Copies the card into a new one.
  required final VoidCallback onDuplicate,

  /// Deletes the card, asking where it matters.
  required final VoidCallback onDelete,

  /// Suggests the card as it is to the author of the published studyset it
  /// came from; null for a card of the person's own.
  final VoidCallback? onSuggest,

  /// Around it all: less in a narrow place, beside a PDF.
  final EdgeInsetsGeometry padding = const EdgeInsets.all(24),
  super.key,
}) extends StatefulWidget {
  @override
  State<CardDraftEditor> createState() => _CardDraftEditorState();
}

class _CardDraftEditorState() extends State<CardDraftEditor> {
  /// The content this pane last reported. Content that differs arrived from
  /// elsewhere (cleared, a version chosen, another device), and the fields
  /// start afresh with it.
  late var _sent = widget.draft.content;
  var _revision = 0;

  /// A Viewer's card as they would have it, while they suggest a change
  /// (Halkyon's ADR 0044, D44): it goes nowhere until sent as a suggestion.
  CardContent? _suggested;

  /// Whether a Viewer is suggesting a change; a card a Viewer writes anew
  /// is a suggestion from the start (Halkyon's ADR 0044, D48).
  late var _suggesting = _isNew && StudysetAccess.viewOnlyNow(context);

  /// Whether the card is a new one, not written yet.
  bool get _isNew => widget.draft.cardId == null;

  /// The card as this pane shows it.
  CardContent get _current => _suggested ?? _sent;

  @override
  void didUpdateWidget(CardDraftEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.draft.id != oldWidget.draft.id ||
        widget.draft.content != _sent) {
      _sent = widget.draft.content;
      _revision++;
    }
  }

  void _change(CardContent content) {
    // A Viewer's changes go nowhere (Halkyon's ADR 0044, D35), but into
    // the suggestion they write (D44).
    if (StudysetAccess.viewOnlyNow(context)) {
      if (_suggesting) {
        setState(() => _suggested = content);
      }
      return;
    }
    _sent = content;
    context.read<CardComposerBloc>().add(
      CardComposerEventChanged(widget.draft.id, content),
    );
  }

  /// Looks the word or character on the front up in [dictionary], and
  /// writes the card with the entry chosen: a word's headword, reading and
  /// senses, a character's meanings and readings, where it is from, and
  /// its tags as the dictionary screen gives them. Hints, an explanation
  /// and the person's tags stay.
  Future<void> _lookUp(Dictionary dictionary) async {
    // The words other cards of the studyset were made from show as such.
    final made = {
      for (final draft in context.read<CardComposerBloc>().state.items)
        if (draft.id != widget.draft.id) ?draft.content.entry,
    };
    final item = await lookUp(
      context,
      dictionary,
      query: _sent.front.plainText.trim(),
      inStudyset: made,
    );
    if (item == null || !mounted) {
      return;
    }
    final filled = switch (item) {
      // A German or Greek noun with its article, as adding it would.
      DictionaryWord() => _sent.copyWith(
        front: RichContent.plain(item.front),
        reading: item.reading ?? '',
        senses: item.senses,
        // Its sentences as hints, unless the card has hints of its own.
        hints: _sent.hints.isEmpty ? item.exampleHints : null,
        entry: item.ref,
        entryVersion: item.version,
      ),
      DictionaryCharacter() => _sent.copyWith(
        front: RichContent.plain(item.headword),
        meanings: item.meaningsShown,
        onReadings: item.onReadings,
        kunReadings: item.kunReadings,
        entry: item.ref,
        entryVersion: item.version,
      ),
    }.normalized;
    // The fields start afresh with it, as with content from elsewhere.
    setState(() => _revision++);
    _sent = filled;
    _send(CardComposerEventLookedUp(widget.draft.id, filled, item.tagNames));
  }

  void _send(CardComposerEvent event) =>
      context.read<CardComposerBloc>().add(event);

  /// The hint added last, to open as an editor.
  int? _newHint;

  /// Whether the explanation was just added, to open as an editor.
  var _newExplanation = false;

  @override
  void initState() {
    super.initState();
    // Ahead of the editors, which would take the keys for themselves.
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  /// Ctrl+Alt+H adds a hint, Ctrl+Alt+E the explanation, while this card is
  /// the one written and nothing covers it.
  bool _onKey(KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    if (event is! KeyDownEvent ||
        !keyboard.isControlPressed ||
        !keyboard.isAltPressed ||
        !mounted ||
        !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return false;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyH) {
      _addHint();
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyE) {
      _addExplanation();
      return true;
    }
    return false;
  }

  void _addHint() {
    final hints = _current.hints;
    if (hints.length >= CardContent.maxHints) {
      return;
    }
    setState(() => _newHint = hints.length);
    _change(_current.copyWith(hints: [...hints, RichContent.empty()]));
  }

  void _addExplanation() {
    if (_current.explanation != null) {
      return;
    }
    setState(() => _newExplanation = true);
    _change(_current.withField(CardField.explanation, RichContent.empty()));
  }

  /// Leaves suggesting, the fields as the card is; a new card suggested,
  /// or not after all, leaves the composer.
  void _stopSuggesting() {
    if (_isNew) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _suggesting = false;
      _suggested = null;
      _revision++;
    });
  }

  /// Sends the card as the Viewer would have it as a suggestion, asking
  /// why; leaves suggesting once it went.
  Future<void> _sendSuggestion() async {
    final studysetId = context.read<CardComposerBloc>().studysetId;
    final cardId = widget.draft.cardId;
    final content = _current;
    if (await suggestInSpace(
      context,
      send: (feedback, body) => feedback.suggestCardInSpace(
        content.normalized,
        studysetId: studysetId,
        cardId: cardId,
        body: body,
      ),
    )) {
      if (mounted) {
        _stopSuggesting();
      }
    }
  }

  Key _key(String field) => ValueKey('${widget.draft.id}-$field-$_revision');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final draft = widget.draft;
    final content = _suggested ?? draft.content;
    final kind = CardKind.of(content);
    final access = StudysetAccess.of(context);
    final chosenTags = [
      for (final tag in widget.tagging.all)
        if (draft.tagIds.contains(tag.id)) tag,
      // Made once the card is saved; shown as they will be.
      for (final name in draft.newTagNames)
        Tag(id: '', name: name, colorName: defaultTagColorName),
    ];
    final frontLabel = switch (kind) {
      CardKind.flashcard => l10n.composerLabelFront,
      CardKind.vocabulary => l10n.composerLabelExpression,
      CardKind.matching => l10n.composerLabelPrompt,
      CardKind.map => l10n.composerLabelQuestion,
      CardKind.character => l10n.composerLabelCharacter,
    };
    // While a Viewer suggests a change, the fields below write as for an
    // editor, into the suggestion alone ([_change]), the files they add
    // their own until it takes them along (ADR 0071, A43).
    return suggestionFiles(
      context,
      viewOnly: access.viewOnly,
      child: StudysetAccess(
        shared: access.shared,
        viewOnly: access.viewOnly && !_suggesting,
        child: Padding(
          padding: widget.padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (access.viewOnly)
                SuggestBar(
                  suggesting: _suggesting,
                  isNew: _isNew,
                  onStart: () => setState(() => _suggesting = true),
                  onCancel: _stopSuggesting,
                  onSend: () => unawaited(_sendSuggestion()),
                ),
              Row(
                children: [
                  TagsPill(
                    hasTags: chosenTags.isNotEmpty,
                    pinned: widget.pins.contains(CardPin.tags),
                    onTagsPressed: () => showTagPicker(
                      context,
                      within: context.read<CardComposerBloc>().studysetId,
                      selected: draft.tagIds,
                      onChanged: (tagIds) =>
                          _send(CardComposerEventTagsChanged(draft.id, tagIds)),
                    ),
                    onPinPressed: () =>
                        _send(const CardComposerEventPinToggled(CardPin.tags)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 8,
                        children: [
                          for (final tag in chosenTags)
                            TagChip(key: ValueKey(tag.name), tag: tag),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Until the person changes it: then it is theirs.
                  if (draft.madeByAssistant && !draft.isDirty) ...[
                    const MadeByAssistantMark(size: 18),
                    const SizedBox(width: 8),
                  ],
                  if (!StudysetAccess.of(context).viewOnly)
                    _Actions(
                      onAddHint: content.hints.length < CardContent.maxHints
                          ? _addHint
                          : null,
                      onAddExplanation: content.explanation == null
                          ? _addExplanation
                          : null,
                      onDuplicate: widget.onDuplicate,
                      onClear: () => _send(CardComposerEventCleared(draft.id)),
                      onDelete: widget.onDelete,
                      onSuggest: widget.onSuggest,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              // Chips rather than segments, which would break their names on a
              // phone; one row, scrolling sideways where it doesn't fit.
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 8,
                  children: [
                    for (final (choice, name) in [
                      (CardKind.flashcard, l10n.composerKindFlashcard),
                      (CardKind.vocabulary, l10n.composerKindVocabulary),
                      (CardKind.matching, l10n.composerKindMatching),
                      (CardKind.map, l10n.composerKindMap),
                      (CardKind.character, l10n.composerKindCharacter),
                    ])
                      ChoiceChip(
                        label: Text(name),
                        selected: choice == kind,
                        showCheckmark: false,
                        onSelected: (_) {
                          if (choice != kind) {
                            _change(choice.apply(content));
                          }
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (draft.status == CardDraftStatus.unfinished) ...[
                        _Unfinished(draft: draft, frontLabel: frontLabel),
                        const SizedBox(height: 16),
                      ],
                      if (draft.unresolved.isNotEmpty) ...[
                        _Conflicts(draft: draft),
                        const SizedBox(height: 24),
                      ],
                      CardFieldLabel(
                        label: frontLabel,
                        pinned: widget.pins.contains(CardPin.front),
                        onPinPressed: () => _send(
                          const CardComposerEventPinToggled(CardPin.front),
                        ),
                        // A word or a character, from the dictionary of the
                        // studyset's language where the instance has one.
                        action:
                            kind == CardKind.vocabulary ||
                                kind == CardKind.character
                            ? StudysetDictionary(
                                kind: kind == CardKind.character
                                    ? DictionaryKind.characters
                                    : DictionaryKind.words,
                                builder: (context, dictionary) =>
                                    switch (dictionary) {
                                      null => const SizedBox.shrink(),
                                      final dictionary => IconButton(
                                        tooltip: l10n.dictionaryLookUp,
                                        icon: const Icon(
                                          LucideIcons.bookSearch,
                                          size: 18,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _lookUp(dictionary),
                                      ),
                                    },
                              )
                            : null,
                      ),
                      const SizedBox(height: 8),
                      CardFace(
                        key: _key('front'),
                        content: content.front,
                        title: frontLabel,
                        placeholder: switch (kind) {
                          CardKind.flashcard => l10n.composerPlaceholderFront,
                          CardKind.vocabulary =>
                            l10n.composerPlaceholderExpression,
                          CardKind.matching => l10n.composerPlaceholderPrompt,
                          CardKind.map => l10n.composerPlaceholderQuestion,
                          CardKind.character => switch (primaryLanguageOf(
                            ContentLanguages.of(context).front,
                          )) {
                            'zh' => l10n.composerPlaceholderCharacterChinese,
                            'ko' => l10n.composerPlaceholderCharacterKorean,
                            'el' => l10n.composerPlaceholderCharacterGreek,
                            _ => l10n.composerPlaceholderCharacter,
                          },
                        },
                        startExpanded: widget.focusFront,
                        // A character alone is no text to check.
                        grammar: kind == CardKind.character
                            ? null
                            : GrammarLanguage.front,
                        onChanged: (front) =>
                            _change(_sent.copyWith(front: front)),
                      ),
                      if (content.hints.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        _Hints(
                          hints: content.hints,
                          fieldKey: (index) => _key('hint-$index'),
                          opened: _newHint,
                          onChanged: (hints) =>
                              _change(_sent.copyWith(hints: hints)),
                          onRemove: (index) {
                            // The fields are by place: they start afresh.
                            setState(() {
                              _revision++;
                              _newHint = null;
                            });
                            _change(
                              _sent.copyWith(
                                hints: [..._sent.hints]..removeAt(index),
                              ),
                            );
                          },
                          onAdd: content.hints.length < CardContent.maxHints
                              ? _addHint
                              : null,
                        ),
                      ],
                      const SizedBox(height: 24),
                      const Divider(height: 1),
                      const SizedBox(height: 24),
                      if (kind == CardKind.flashcard)
                        CardFieldLabel(
                          label: answersOf(content).length > 1
                              ? l10n.composerLabelAnswers
                              : l10n.composerLabelBack,
                          pinned: widget.pins.contains(CardPin.answer),
                          onPinPressed: () => _send(
                            const CardComposerEventPinToggled(CardPin.answer),
                          ),
                        ),
                      const SizedBox(height: 8),
                      switch (kind) {
                        CardKind.flashcard => AnswersEditor(
                          key: _key('answers'),
                          answers: answersOf(content),
                          onChanged: (answers) =>
                              _change(withAnswers(_sent, answers)),
                        ),
                        CardKind.vocabulary => VocabularyFields(
                          key: _key('vocabulary'),
                          reading: content.reading,
                          meanings: content.meanings,
                          onReadingChanged: (reading) =>
                              _change(_sent.copyWith(reading: reading)),
                          onMeaningsChanged: (meanings) =>
                              _change(_sent.copyWith(meanings: meanings)),
                          senses: content.senses,
                          onSensesChanged: (senses) =>
                              _change(_sent.copyWith(senses: senses)),
                        ),
                        CardKind.character => CharacterFields(
                          key: _key('character'),
                          meanings: content.meanings,
                          onReadings: content.onReadings,
                          kunReadings: content.kunReadings,
                          onMeaningsChanged: (meanings) =>
                              _change(_sent.copyWith(meanings: meanings)),
                          onOnReadingsChanged: (readings) =>
                              _change(_sent.copyWith(onReadings: readings)),
                          onKunReadingsChanged: (readings) =>
                              _change(_sent.copyWith(kunReadings: readings)),
                        ),
                        CardKind.matching => MatchingFields(
                          key: _key('matching'),
                          matching: content.matching,
                          onChanged: (matching) =>
                              _change(_sent.copyWith(matching: matching)),
                        ),
                        CardKind.map => _MapAnswer(
                          content: content,
                          around: widget.mapRegions,
                          onPicked: (map, region) => _change(
                            _sent.copyWith(
                              map: map.id,
                              answers: [
                                CardAnswer(
                                  content: RichContent.plain(
                                    regionName(context, region),
                                  ),
                                  correct: true,
                                  region: region.code,
                                ),
                              ],
                            ),
                          ),
                        ),
                      },
                      if (content.explanation case final explanation?) ...[
                        const SizedBox(height: 24),
                        const Divider(height: 1),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.cardExplanation,
                                style: theme.textTheme.labelLarge,
                              ),
                            ),
                            IconButton(
                              tooltip: l10n.cardRemoveExplanation,
                              icon: const Icon(LucideIcons.x, size: 18),
                              onPressed: () => _change(
                                _sent.withField(CardField.explanation, null),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        CardFace(
                          key: _key('explanation'),
                          content: explanation,
                          placeholder: l10n.cardAddExplanation,
                          title: l10n.cardExplanation,
                          startExpanded: _newExplanation,
                          minEditorHeight: extraEditorHeight,
                          // Written in either of the studyset's languages.
                          grammar: GrammarLanguage.recognised,
                          onChanged: (explanation) => _change(
                            _sent.withField(CardField.explanation, explanation),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (draft.status == CardDraftStatus.failed) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.composerSaveFailedInline,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _send(CardComposerEventLeft(draft.id)),
                      icon: const Icon(LucideIcons.rotateCcw),
                      label: Text(l10n.composerRetry),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A map question's answer: the region to point at, as a field that opens
/// the maps as one in the whole window ([pickRegion]), from the region
/// picked or the layer the studyset's other map questions share.
class const _MapAnswer({
  required final CardContent content,
  required final Set<String> around,

  /// Called with the region picked and the map it is on.
  required final void Function(GeoMap map, MapRegion region) onPicked,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final picked = content.answers.firstOrNull?.region;
    return MapOf(
      builder: (context, atlas) => ChevronField(
        label: l10n.composerLabelRegion,
        value: pickedRegionName(context, atlas, picked),
        placeholder: l10n.composerRegionPick,
        maxLines: 1,
        onTap: () async {
          if (await pickRegion(context, initial: picked, around: around)
              case final code? when code != picked) {
            onPicked(atlas.mapOf(code)!, atlas.region(code)!);
          }
        },
      ),
    );
  }
}

/// The card's actions: add a hint or the explanation (null while it can't),
/// duplicate, clear its fields, delete; for a card of a copy, suggest it to
/// the author.
class const _Actions({
  required final VoidCallback? onAddHint,
  required final VoidCallback? onAddExplanation,
  required final VoidCallback onDuplicate,
  required final VoidCallback onClear,
  required final VoidCallback onDelete,
  required final VoidCallback? onSuggest,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.lightbulb),
          onPressed: onAddHint,
          child: Text(l10n.cardAddHint),
        ),
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.bookOpen),
          onPressed: onAddExplanation,
          child: Text(l10n.cardAddExplanation),
        ),
        if (onSuggest != null) ...[
          const Divider(height: 1),
          MenuItemButton(
            leadingIcon: const Icon(LucideIcons.pencilLine),
            onPressed: onSuggest,
            child: Text(l10n.suggestToAuthor),
          ),
        ],
        const Divider(height: 1),
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.copy),
          onPressed: onDuplicate,
          child: Text(l10n.composerDuplicate),
        ),
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.eraser),
          onPressed: onClear,
          child: Text(l10n.composerClearFields),
        ),
        MenuItemButton(
          leadingIcon: Icon(
            LucideIcons.trash2,
            color: Theme.of(context).colorScheme.error,
          ),
          onPressed: onDelete,
          child: Text(
            l10n.composerDelete,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
      builder: (context, menu, _) => IconButton(
        tooltip: l10n.composerMoreActions,
        icon: const Icon(LucideIcons.ellipsisVertical),
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}

/// That [draft] is kept on this device alone, and what it lacks to be saved
/// (ADR 0064); [frontLabel] is what its front is called.
class const _Unfinished({
  required final CardDraft draft,
  required final String frontLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final reason = switch (draft.content.gap) {
      CardGap.front => l10n.composerGapField(frontLabel),
      CardGap.back => l10n.composerGapField(l10n.composerLabelBack),
      CardGap.answers => l10n.composerGapAnswers,
      CardGap.emptyAnswer => l10n.composerGapEmptyAnswer,
      CardGap.rightAnswer => l10n.composerGapRightAnswer,
      CardGap.region => l10n.composerGapRegion,
      CardGap.meaning => l10n.composerGapMeaning,
      CardGap.matching => l10n.composerGapMatching,
      CardGap.recall => l10n.composerGapRecall,
      null => l10n.composerGapConflict,
    };
    return Semantics(
      liveRegion: true,
      child: Text(
        l10n.composerUnfinished(reason),
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }
}

/// The fields devices changed differently, each with every version and a
/// way to keep one.
class const _Conflicts({required final CardDraft draft})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.composerConflict,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
        // What the person wrote in place of the versions comes first, so
        // that choosing one of those never takes it unseen.
        if (draft.written.isNotEmpty)
          ConflictVersions<CardField>(
            versions: {
              for (final MapEntry(key: field, value: content)
                  in draft.written.entries)
                field: [content],
            },
            nameOf: (field) => l10n.composerWritten(_fieldName(l10n, field)),
            show: (version) => _Version(version: version),
            onKept: (field, version) => _keep(context, field, version),
            keepLabel: l10n.composerKeepWritten,
            outlined: true,
          ),
        ConflictVersions<CardField>(
          versions: {
            for (final field in draft.unresolved)
              field: draft.conflicts[field]!,
          },
          nameOf: (field) => _fieldName(l10n, field),
          show: (version) => _Version(version: version),
          onKept: (field, version) => _keep(context, field, version),
          keepLabel: l10n.composerKeepThis,
          outlined: true,
        ),
      ],
    );
  }

  void _keep(BuildContext context, CardField field, Object? version) =>
      context.read<CardComposerBloc>().add(
        CardComposerEventVersionChosen(draft.id, field, version),
      );

  String _fieldName(AppLocalizations l10n, CardField field) => switch (field) {
    CardField.type => l10n.composerKindFlashcard,
    CardField.front => l10n.composerLabelFront,
    CardField.back => l10n.composerLabelBack,
    CardField.answers => l10n.composerLabelAnswers,
    CardField.reading => l10n.vocabularyReading,
    CardField.meanings => l10n.vocabularyMeanings,
    CardField.matching => l10n.composerKindMatching,
    CardField.map => l10n.composerKindMap,
    CardField.source => l10n.pdfPageField,
    CardField.web => l10n.webPassageField,
    CardField.hints => l10n.cardHints,
    CardField.explanation => l10n.cardExplanation,
    CardField.report => l10n.cardReport,
    CardField.senses => l10n.cardSenses,
    CardField.entry => l10n.cardDictionaryEntry,
    CardField.onReadings => l10n.characterOnReadings,
    CardField.kunReadings => l10n.characterKunReadings,
    CardField.entryVersion => l10n.cardDictionaryVersion,
    CardField.published => l10n.publishedField,
  };
}

/// One version of a field in conflict, as plain as it can be shown.
class const _Version({required final Object? version}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (version) {
    final RichContent content => HalkyonContentView(content: content),
    final List<CardAnswer> answers => Text(
      [
        for (final answer in answers)
          '${answer.correct ? '✓' : '✗'} ${answer.content.plainText}',
      ].join('\n'),
    ),
    final List<String> meanings => Text(meanings.join('; ')),
    final List<RichContent> hints => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final hint in hints) HalkyonContentView(content: hint)],
    ),
    final List<VocabularySense> senses => Text(
      [
        for (final (i, sense) in senses.indexed)
          '${i + 1}. ${sense.glosses.join('; ')}',
      ].join('\n'),
    ),
    final CardReport report => Text(
      [
        report.category.name,
        report.note,
      ].where((part) => part.isNotEmpty).join(': '),
    ),
    final Matching matching => Text(
      [
        for (final (t, target) in matching.targets.indexed)
          '$target: ${[
            for (final item in matching.items)
              if (item.target == t) item.text,
          ].join(', ')}',
      ].join('\n'),
    ),
    final CardType type => Text(type.name),
    (pdfId: _, page: final int page) => Text(
      AppLocalizations.of(context).pdfPageShort(page),
    ),
    (source: final String source, id: final String id) => Text('$source $id'),
    (webId: _, address: _, quote: final String quote) => Text(quote),
    PublishedRef(:final version) => Text(
      AppLocalizations.of(context).publishedVersion(version),
    ),
    _ => Text('${version ?? ''}'),
  };
}

/// A card's hints, numbered, each to write and to remove, and a way to add
/// one more while there may be.
class const _Hints({
  required final List<RichContent> hints,
  required final Key Function(int index) fieldKey,
  required final int? opened,
  required final ValueChanged<List<RichContent>> onChanged,
  required final ValueChanged<int> onRemove,
  required final VoidCallback? onAdd,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.cardHints, style: theme.textTheme.labelLarge),
        for (final (index, hint) in hints.indexed) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.cardHint(index + 1),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.cardRemoveHint,
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: () => onRemove(index),
              ),
            ],
          ),
          CardFace(
            key: fieldKey(index),
            content: hint,
            placeholder: l10n.cardAddHint,
            title: l10n.cardHint(index + 1),
            startExpanded: index == opened,
            minEditorHeight: extraEditorHeight,
            grammar: GrammarLanguage.recognised,
            onChanged: (changed) => onChanged([...hints]..[index] = changed),
          ),
        ],
        if (onAdd case final onAdd?)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextButton.icon(
                onPressed: onAdd,
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l10n.cardAddHint),
              ),
            ),
          ),
      ],
    );
  }
}
