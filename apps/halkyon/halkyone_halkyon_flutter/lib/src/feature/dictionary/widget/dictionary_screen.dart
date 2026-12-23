import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/language_tags.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/bloc/dictionary_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_adder.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/add_destination_button.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/dictionary_lookup_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/dictionary_word_tile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/studyset_dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/hangul.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/model/radical.dart';
import 'package:halkyone_halkyon_flutter/src/feature/kanji/widget/character_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The dictionary of the studyset [studysetId], to add words from as
/// flashcards: one by one from a search, or a whole level at once; beside
/// it, where the instance has one, the dictionary of its characters, kanji
/// and kana, in a tab of its own, and the radicals in another, each
/// listing the kanji written with it. Each with its credits at its foot,
/// as its licence asks.
class const DictionaryScreen({required final String studysetId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => StudysetDictionary(
    missing: (context, status, retry) => TopGradient(
      background: Theme.of(context).colorScheme.surface,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          title: Text(AppLocalizations.of(context).dictionaryTitle),
        ),
        body: Center(
          child: switch (status) {
            DictionaryStatus.finding ||
            DictionaryStatus.found => const AppLoadingIndicator(),
            DictionaryStatus.none => Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                AppLocalizations.of(context).dictionaryNone,
                textAlign: TextAlign.center,
              ),
            ),
            DictionaryStatus.unreachable => _Unreachable(onRetry: retry),
          },
        ),
      ),
    ),
    builder: (context, words) => StudysetDictionary(
      kind: DictionaryKind.characters,
      builder: (context, characters) {
        final l10n = AppLocalizations.of(context);
        return switch ((words, characters)) {
          (null, _) => TopGradient(
            background: Theme.of(context).colorScheme.surface,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                systemOverlayStyle: TopGradient.overlayStyle(context),
                title: Text(l10n.dictionaryTitle),
              ),
              body: const Center(child: AppLoadingIndicator()),
            ),
          ),
          (final words?, null) => TopGradient(
            background: Theme.of(context).colorScheme.surface,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                systemOverlayStyle: TopGradient.overlayStyle(context),
                title: Text(dictionaryNameOf(l10n, words)),
                actions: [
                  AddDestinationButton(studysetId: studysetId),
                  const SizedBox(width: 8),
                ],
              ),
              body: _Dictionary(
                dictionary: words,
                studysetId: studysetId,
                child: _DictionaryView(dictionary: words),
              ),
            ),
          ),
          (final words?, final characters?) => DefaultTabController(
            length: hasRadicals(characters.language) ? 3 : 2,
            child: TopGradient(
              background: Theme.of(context).colorScheme.surface,
              child: Scaffold(
                backgroundColor: Colors.transparent,
                appBar: AppBar(
                  backgroundColor: Colors.transparent,
                  systemOverlayStyle: TopGradient.overlayStyle(context),
                  title: Text(dictionaryNameOf(l10n, words)),
                  actions: [
                    AddDestinationButton(studysetId: studysetId),
                    const SizedBox(width: 8),
                  ],
                  bottom: TabBar(
                    tabs: [
                      Tab(text: l10n.dictionaryTabWords),
                      Tab(text: charactersTabName(l10n, characters)),
                      if (hasRadicals(characters.language))
                        Tab(text: l10n.dictionaryTabRadicals),
                    ],
                  ),
                ),
                // The characters and the radicals share one bloc: a kanji
                // added from its radical shows as added in a search too.
                body: _Dictionary(
                  dictionary: characters,
                  studysetId: studysetId,
                  child: TabBarView(
                    children: [
                      _Dictionary(
                        dictionary: words,
                        studysetId: studysetId,
                        child: _DictionaryView(dictionary: words),
                      ),
                      _DictionaryView(dictionary: characters),
                      if (hasRadicals(characters.language))
                        _Radicals(dictionary: characters),
                    ],
                  ),
                ),
              ),
            ),
          ),
        };
      },
    ),
  );
}

/// One dictionary to search and add from, for [child], which says what
/// adding came to.
class const _Dictionary({
  required final Dictionary dictionary,
  required final String studysetId,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      final person = PersonDependencies.of(context);
      return DictionaryBloc(
        Dependencies.of(context).dictionaries,
        DictionaryAdder(
          person.cards,
          person.tags,
          person.studysets,
          person.settings,
        ),
        dictionary,
        studysetId,
      )..add(const DictionaryEventStarted());
    },
    child: BlocListener<DictionaryBloc, DictionaryState>(
      listenWhen: (before, now) => now.outcome != null || now.failed,
      listener: (context, state) {
        final l10n = AppLocalizations.of(context);
        final outcome = state.outcome;
        if (outcome == null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l10n.dictionaryAddFailed)));
          return;
        }
        final (:added, :word) = outcome;
        final message = word != null && added.added == 1
            ? l10n.dictionaryAdded(word)
            : [
                if (dictionary.kind == DictionaryKind.characters)
                  l10n.dictionaryCharactersAdded(added.added)
                else
                  l10n.dictionaryWordsAdded(added.added),
                if (added.skipped > 0)
                  l10n.dictionaryWordsSkipped(added.skipped),
              ].join(' ');
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      },
      child: child,
    ),
  );
}

class const _DictionaryView({required final Dictionary dictionary})
    extends StatefulWidget {
  @override
  State<_DictionaryView> createState() => _DictionaryViewState();
}

/// Kept alive while the other tab shows, with what was searched.
class _DictionaryViewState()
    extends State<_DictionaryView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final _query = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  /// Searches a moment after the typing stops, not at every letter.
  void _search(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        context.read<DictionaryBloc>().add(DictionaryEventQueryChanged(query));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final characters = widget.dictionary.kind == DictionaryKind.characters;
    return _Page(
      dictionary: widget.dictionary,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: ListSearchBar(
            controller: _query,
            autofocus: true,
            hintText: characters
                ? characterSearchHint(l10n, widget.dictionary)
                : wordSearchHint(l10n, widget.dictionary),
            onChanged: _search,
            onSubmitted: (query) => context.read<DictionaryBloc>().add(
              DictionaryEventQueryChanged(query),
            ),
          ),
        ),
        Expanded(
          child: BlocBuilder<DictionaryBloc, DictionaryState>(
            builder: (context, state) => state.query.isEmpty
                ? _Levels(dictionary: widget.dictionary, state: state)
                : _Results(state: state),
          ),
        ),
      ],
    );
  }
}

/// A dictionary's page: [children] above, its credits at its foot, within
/// a readable width.
class const _Page({
  required final Dictionary dictionary,
  required final List<Widget> children,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...children,
            const Divider(height: 1),
            DictionarySources(dictionary: dictionary),
          ],
        ),
      ),
    );
  }
}

/// What a search found: each word to add, or marked as in the studyset.
class const _Results({required final DictionaryState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (state.unreachable && state.results.isEmpty) {
      return _Unreachable(
        onRetry: () => context.read<DictionaryBloc>().add(
          DictionaryEventQueryChanged(state.query),
        ),
      );
    }
    if (state.results.isEmpty) {
      return state.searching
          ? const Center(child: AppLoadingIndicator())
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                l10n.dictionaryNothingFound(state.query),
                textAlign: TextAlign.center,
              ),
            );
    }
    return _Items(items: state.results, state: state);
  }
}

/// [items] to add, or marked as in the studyset; a character shows how it
/// is written when tapped, but for a letter of an alphabet (Greek's),
/// which has no strokes drawn.
class const _Items({
  required final List<DictionaryItem> items,
  required final DictionaryState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (context, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final word = items[index];
        return dictionaryItemTile(
          word,
          onTap: switch (word) {
            final DictionaryCharacter character
                when hasDrawnScript(character.headword) =>
              () => showCharacterSheet(
                context,
                character.headword,
                facts: (
                  meanings: character.meaningsShown,
                  onReadings: character.onReadings,
                  kunReadings: character.kunReadings,
                  marks: characterMarks(l10n, character),
                ),
                language: character.language,
              ),
            // A letter of an alphabet (Greek's) has no strokes drawn.
            DictionaryCharacter() || DictionaryWord() => null,
          },
          trailing: state.inStudyset.contains(word.ref)
              ? Tooltip(
                  message: l10n.dictionaryInStudyset,
                  child: Icon(
                    LucideIcons.check,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                )
              : TextButton(
                  onPressed: () => context.read<DictionaryBloc>().add(
                    DictionaryEventWordAdded(word),
                  ),
                  child: Text(l10n.dictionaryAdd),
                ),
        );
      },
    );
  }
}

/// The levels, each with how many words it has, to add one whole.
class const _Levels({
  required final Dictionary dictionary,
  required final DictionaryState state,
}) extends StatelessWidget {
  Future<void> _add(BuildContext context, int count) async {
    final l10n = AppLocalizations.of(context);
    final bloc = context.read<DictionaryBloc>();
    // Many cards at once are asked about first.
    if (count > 500 &&
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(
                  dictionary.kind == DictionaryKind.characters
                      ? l10n.dictionaryConfirmCharactersTitle(count)
                      : l10n.dictionaryConfirmTitle(count),
                ),
                content: Text(l10n.dictionaryConfirmMessage),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(l10n.commonCancel),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(l10n.dictionaryConfirmAdd),
                  ),
                ],
              ),
            ) !=
            true) {
      return;
    }
    bloc.add(const DictionaryEventLevelAdded());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (state.unreachable && state.levelCounts.isEmpty) {
      return _Unreachable(
        onRetry: () =>
            context.read<DictionaryBloc>().add(const DictionaryEventStarted()),
      );
    }
    final level = state.level;
    final count = state.levelCounts[level] ?? 0;
    final adding = state.adding;
    final characters = dictionary.kind == DictionaryKind.characters;
    Widget chips(Iterable<String> labels) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final label in labels)
          if ((state.levelCounts[label] ?? 0) > 0)
            ChoiceChip(
              label: Text(
                levelName(l10n, label, characters: characters),
              ),
              selected: label == level,
              onSelected: adding != null
                  ? null
                  : (_) => context.read<DictionaryBloc>().add(
                      DictionaryEventLevelChosen(label),
                    ),
            ),
      ],
    );
    // A dictionary's characters come in groups, each under its name: the
    // kana, the JLPT levels, the school grades; the HSK levels; Hangul.
    final groups = characters
        ? [
            for (final (:group, :labels) in characterGroupsOf(dictionary))
              (name: characterGroupName(l10n, group), labels: labels),
          ]
        : [(name: null, labels: levelLabelsOf(dictionary))];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(l10n.dictionaryLevels, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          characters
              ? l10n.dictionaryCharacterLevelsHint
              : l10n.dictionaryLevelsHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        if (state.levelCounts.isEmpty)
          const Center(child: AppLoadingIndicator())
        else ...[
          for (final (index, (:name, :labels)) in groups.indexed)
            if (labels.any((label) => (state.levelCounts[label] ?? 0) > 0)) ...[
              if (index > 0) const SizedBox(height: 12),
              if (name != null) ...[
                Text(name, style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
              ],
              chips(labels),
            ],
          const SizedBox(height: 16),
          if (adding case (:final done, count: final total)) ...[
            // Every word come, the cards take a moment more to be made.
            LinearProgressIndicator(
              value: total == 0 || done >= total ? null : done / total,
            ),
            const SizedBox(height: 8),
            Text(
              done >= total
                  ? l10n.dictionaryMakingCards
                  : l10n.dictionaryAddingLevel(done, total),
            ),
          ] else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.icon(
                onPressed: count == 0 ? null : () => _add(context, count),
                icon: const Icon(LucideIcons.plus),
                label: Text(
                  characters
                      ? l10n.dictionaryAddCharacters(count)
                      : l10n.dictionaryAddLevel(count),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

/// The 214 radicals by their strokes, each opening the kanji written with
/// it (KANJIDIC2's classical radical), to add or see how one is written.
class const _Radicals({required final Dictionary dictionary})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<DictionaryBloc, DictionaryState>(
        builder: (context, state) => _Page(
          dictionary: dictionary,
          children: [
            Expanded(
              child: switch (state.radical) {
                final number? => _RadicalKanji(
                  radical: radicalsIn(dictionary.language)[number - 1],
                  state: state,
                ),
                null => _RadicalList(
                  radicals: radicalsIn(dictionary.language),
                ),
              },
            ),
          ],
        ),
      );
}

/// Every radical, under its stroke count, with the forms it takes in the
/// dictionary's language.
class const _RadicalList({required final List<Radical> radicals})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final byStrokes = <int, List<Radical>>{};
    for (final radical in radicals) {
      (byStrokes[radical.strokes] ??= []).add(radical);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(
          l10n.dictionaryRadicalsHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        for (final MapEntry(key: strokes, value: group)
            in byStrokes.entries) ...[
          const SizedBox(height: 16),
          Text(
            l10n.dictionaryStrokes(strokes),
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final radical in group)
                _RadicalTile(
                  radical: radical,
                  onTap: () => context.read<DictionaryBloc>().add(
                    DictionaryEventRadicalChosen(radical.number),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// A radical as the list shows it: its form, its number below, and the
/// forms it takes inside kanji in a corner.
class const _RadicalTile({
  required final Radical radical,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: radical.name,
      child: Material(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          // Every tile the same size, so the rows line up: the forms the
          // radical takes inside kanji go small in a corner.
          child: SizedBox.square(
            dimension: 56,
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        radical.character,
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        '${radical.number}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (radical.variants.isNotEmpty)
                  PositionedDirectional(
                    top: 3,
                    end: 5,
                    child: Text(
                      radical.variants.join(),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A radical's form in [style], the forms it takes inside kanji beside it
/// a little smaller.
class const _RadicalForms({
  required final Radical radical,
  required final TextStyle? style,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: radical.character, style: style),
        for (final variant in radical.variants)
          TextSpan(
            text: ' $variant',
            style: style?.copyWith(
              fontSize: (style?.fontSize ?? 22) * 0.75,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    ),
  );
}

/// The kanji written with [radical], in the dictionary's order, and a way
/// back to every radical.
class const _RadicalKanji({
  required final Radical radical,
  required final DictionaryState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final kanji = state.radicalKanji;
    void choose(int? number) => context.read<DictionaryBloc>().add(
      DictionaryEventRadicalChosen(number),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
          child: Row(
            children: [
              IconButton(
                tooltip: l10n.dictionaryAllRadicals,
                onPressed: () => choose(null),
                icon: const Icon(LucideIcons.arrowLeft),
              ),
              const SizedBox(width: 4),
              _RadicalForms(
                radical: radical,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(radical.name, style: theme.textTheme.titleMedium),
                    Text(
                      [
                        l10n.dictionaryRadicalNumber(radical.number),
                        l10n.dictionaryStrokes(radical.strokes),
                        if (kanji != null && kanji.isNotEmpty)
                          l10n.dictionaryRadicalKanjiCount(kanji.length),
                      ].join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: switch (kanji) {
            null when state.radicalFailed => _Unreachable(
              onRetry: () => choose(radical.number),
            ),
            null => const Center(child: AppLoadingIndicator()),
            [] => Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                l10n.dictionaryRadicalNone,
                textAlign: TextAlign.center,
              ),
            ),
            final kanji => _Items(items: kanji, state: state),
          },
        ),
      ],
    );
  }
}

/// A level's name: `N5` for a JLPT level, `HSK 1` for an HSK level (`HSK
/// 7–9` for the advanced ones), "Common" for the common words, "Grade 1"
/// for a school grade, and the kana's scripts by their names.
String levelName(
  AppLocalizations l10n,
  String label, {
  bool characters = false,
}) => switch (label) {
  'common' when characters => l10n.dictionaryLabelCommonCharacters,
  'common' => l10n.dictionaryLabelCommon,
  'hiragana' => l10n.dictionaryLabelHiragana,
  'katakana' => l10n.dictionaryLabelKatakana,
  'hangul' => l10n.dictionaryLabelHangul,
  'education' => l10n.dictionaryLabelEducationHanja,
  'greek' => l10n.dictionaryLabelGreek,
  _ when koreanLevelLabels.contains(label) => koreanLevelTagName(
    koreanLevelLabels.indexOf(label) + 1,
  ),
  'grade:secondary' => l10n.dictionaryLabelSecondary,
  _ when label.startsWith('grade:') => switch (int.tryParse(
    label.substring(6),
  )) {
    final grade? => l10n.dictionaryGrade(grade),
    null => label,
  },
  _ when label.startsWith('jlpt:') => label.substring(5).toUpperCase(),
  'hsk:7' => 'HSK 7–9',
  _ when label.startsWith('hsk:') => 'HSK ${label.substring(4)}',
  _ => label,
};

/// What [dictionary]'s tab of characters is called in its language:
/// Japanese's kanji and kana, Chinese's hanzi, Korean's Hangul and Hanja,
/// Greek's alphabet.
String charactersTabName(AppLocalizations l10n, Dictionary dictionary) =>
    switch (primaryLanguageOf(dictionary.language)) {
      'zh' => l10n.dictionaryTabCharactersChinese,
      'ko' => l10n.dictionaryTabCharactersKorean,
      'el' => l10n.dictionaryTabCharactersGreek,
      _ => l10n.dictionaryTabCharacters,
    };

/// The name of a group of characters to add.
String characterGroupName(AppLocalizations l10n, CharacterGroup group) =>
    switch (group) {
      CharacterGroup.kana => l10n.dictionaryGroupKana,
      CharacterGroup.jlpt => l10n.dictionaryGroupJlpt,
      CharacterGroup.grades => l10n.dictionaryGroupGrades,
      CharacterGroup.hsk => l10n.dictionaryGroupHsk,
      CharacterGroup.common => l10n.dictionaryGroupCommonCharacters,
      CharacterGroup.hongKongGrades => l10n.dictionaryGroupHongKongGrades,
      CharacterGroup.hangul => l10n.dictionaryGroupHangul,
      CharacterGroup.educationHanja => l10n.dictionaryGroupEducationHanja,
      CharacterGroup.greek => l10n.dictionaryGroupGreek,
    };

/// The dictionary can't be reached, and a way to try again.
class const _Unreachable({required final VoidCallback onRetry})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.dictionaryUnreachable, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: onRetry,
            child: Text(l10n.dictionaryRetry),
          ),
        ],
      ),
    );
  }
}
