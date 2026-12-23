import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/vocabulary_senses.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_adder.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/entry_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/word_levels.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/word_links.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/add_destination_button.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/device_dictionary_widgets.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/dictionary_word_tile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/studyset_dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/bloc/watch_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/word_filter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/ambient_glow.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/jellyfin_connect.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/line_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/watch_player.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_language_scope.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Watching a video of the Jellyfin server to learn from, in the whole
/// window (Animelon's way): the video, under it its line of subtitles in
/// the studyset's language with each word's reading above it and the
/// translation beneath, and beside it (below on a phone) the word tapped,
/// to add as a card with its line, or the video's words, the most frequent
/// first, those the studyset holds marked. A line can be played again, the
/// one before or after, and the video pause after each line.
class const WatchScreen({
  required final String studysetId,
  required final String itemId,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => StudysetDictionary(
    missing: (context, status, _) => status == DictionaryStatus.finding
        ? const Scaffold(body: Center(child: AppLoadingIndicator()))
        : _Watch(studysetId: studysetId, itemId: itemId, dictionary: null),
    builder: (context, dictionary) => _Watch(
      studysetId: studysetId,
      itemId: itemId,
      dictionary: dictionary,
    ),
  );
}

class const _Watch({
  required final String studysetId,
  required final String itemId,
  required final Dictionary? dictionary,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final dependencies = Dependencies.of(context);
    final person = PersonDependencies.of(context);
    final languages = StudysetLanguageScope.of(context);
    return BlocProvider(
      create: (context) => WatchCubit(
        dependencies.jellyfin,
        dependencies.mediaPlayers,
        dependencies.dictionaries,
        DictionaryAdder(
          person.cards,
          person.tags,
          person.studysets,
          person.settings,
        ),
        EntryProgress(person.reviews),
        studysetId: studysetId,
        itemId: itemId,
        languages: languages,
        dictionary: dictionary,
      )..start(),
      child: _WatchView(dictionary: dictionary),
    );
  }
}

class const _WatchView({required final Dictionary? dictionary})
    extends StatefulWidget {
  @override
  State<_WatchView> createState() => _WatchViewState();
}

class _WatchViewState() extends State<_WatchView> {
  /// The page of the player's settings shown, if open.
  final _settings = ValueNotifier<WatchSettingsPage?>(null);

  /// The picture's colour now, as the glow last copied it; null until then.
  final _colour = ValueNotifier<Color?>(null);

  @override
  void dispose() {
    _settings.dispose();
    _colour.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dictionary = widget.dictionary;
    WatchCubit cubit() => context.read<WatchCubit>();
    final song = context.select<WatchCubit, bool>(
      (cubit) => cubit.state.song,
    );
    final item = context.select<WatchCubit, JellyfinItem?>(
      (cubit) => cubit.state.item,
    );
    final l10n = AppLocalizations.of(context);
    return CallbackShortcuts(
      // YouTube's keys, and keys for lines (decided 2026-10-13); ? lists
      // them, as there.
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): () =>
            cubit().playOrPause(),
        const SingleActivator(LogicalKeyboardKey.keyK): () =>
            cubit().playOrPause(),
        const SingleActivator(LogicalKeyboardKey.keyJ): () =>
            cubit().seekBy(const Duration(seconds: -10)),
        const SingleActivator(LogicalKeyboardKey.keyL): () =>
            cubit().seekBy(const Duration(seconds: 10)),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            cubit().seekBy(const Duration(seconds: -5)),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            cubit().seekBy(const Duration(seconds: 5)),
        const SingleActivator(LogicalKeyboardKey.arrowLeft, shift: true): () =>
            cubit().previousLine(),
        const SingleActivator(LogicalKeyboardKey.arrowRight, shift: true): () =>
            cubit().nextLine(),
        const SingleActivator(LogicalKeyboardKey.keyP): () =>
            cubit().pauseAtLineEnd(on: !cubit().state.pauseAtLineEnd),
        for (final (n, key) in const [
          LogicalKeyboardKey.digit0,
          LogicalKeyboardKey.digit1,
          LogicalKeyboardKey.digit2,
          LogicalKeyboardKey.digit3,
          LogicalKeyboardKey.digit4,
          LogicalKeyboardKey.digit5,
          LogicalKeyboardKey.digit6,
          LogicalKeyboardKey.digit7,
          LogicalKeyboardKey.digit8,
          LogicalKeyboardKey.digit9,
        ].indexed)
          SingleActivator(key): () => cubit().seekToShare(n / 10),
        const SingleActivator(LogicalKeyboardKey.home): () =>
            cubit().seekTo(Duration.zero),
        const SingleActivator(LogicalKeyboardKey.end): () =>
            cubit().seekToShare(1),
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_settings.value != null) {
            _settings.value = null;
          } else {
            cubit().unselect();
          }
        },
        const CharacterActivator('?'): () => showWatchShortcuts(context),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: item == null
                ? null
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CutText(
                        item.name,
                        maxLines: 1,
                      ),
                      if (item.seriesName case final series?)
                        CutText(
                          [
                            series,
                            if (item.seasonNumber != null &&
                                item.episodeNumber != null)
                              l10n.jellyfinEpisode(
                                item.seasonNumber!,
                                item.episodeNumber!,
                              ),
                          ].join(' · '),
                          maxLines: 1,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
          ),
          body: LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth >= 900
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        // Tab goes through the stage, then the words.
                        child: FocusTraversalGroup(
                          child: song
                              ? _SongStage(
                                  wide: true,
                                  settings: _settings,
                                  colour: _colour,
                                )
                              : _Stage(
                                  wide: true,
                                  settings: _settings,
                                  colour: _colour,
                                ),
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      SizedBox(
                        width: 380,
                        child: FocusTraversalGroup(
                          child: _Panel(
                            dictionary: dictionary,
                            colour: _colour,
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (song)
                        _SongStage(
                          wide: false,
                          settings: _settings,
                          colour: _colour,
                        )
                      else
                        _Stage(
                          wide: false,
                          settings: _settings,
                          colour: _colour,
                        ),
                      const Divider(height: 1),
                      Expanded(
                        child: _Panel(dictionary: dictionary, colour: _colour),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// The player and, beneath it, its line of subtitles: the picture set in
/// from every side (decided 2026-10-13, as YouTube's), so the glow of its
/// colours ([AmbientGlow], in the dark theme) shows all around it. The line
/// has a box of its own height: two rows of words with their readings and
/// two lines of translation, across the whole width, longer ones scaled
/// down to fit, so the video's size never moves with the lines. The line's
/// buttons sit on either side of it: the one before (or the one shown from
/// its start, once under way, as a music player's previous does) and the
/// next. No button for again (decided 2026-10-13): the one before does it,
/// and a repeat sign means playing on in a loop in players.
class const _Stage({
  required final bool wide,
  required final ValueNotifier<WatchSettingsPage?> settings,

  /// Told the picture's colour as the glow copies it.
  required final ValueNotifier<Color?> colour,
}) extends StatefulWidget {
  @override
  State<_Stage> createState() => _StageState();
}

class _StageState() extends State<_Stage> {
  /// Around the picture, which the glow copies.
  final _picture = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    WatchCubit cubit() => context.read<WatchCubit>();
    final wide = widget.wide;
    final fontSize = wide ? 30.0 : 24.0;
    final inset = wide ? 24.0 : 12.0;
    final player = Padding(
      padding: EdgeInsets.fromLTRB(inset, inset, inset, 0),
      child: WatchPlayer(frame: _picture, settings: widget.settings),
    );
    return AmbientGlow(
      source: _picture,
      onColour: (colour) => widget.colour.value = colour,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide)
            Expanded(child: player)
          else
            AspectRatio(aspectRatio: 16 / 9, child: player),
          Padding(
            padding: EdgeInsets.fromLTRB(4, 8, 4, wide ? 24 : 12),
            child: Row(
              children: [
                IconButton(
                  tooltip: l10n.watchPreviousLine,
                  icon: const Icon(LucideIcons.chevronLeft),
                  onPressed: () => cubit().previousLine(),
                ),
                Expanded(
                  child: SizedBox(
                    height: _lineBoxHeight(fontSize),
                    child: LayoutBuilder(
                      builder: (context, box) => FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: box.maxWidth,
                          child: _Line(fontSize: fontSize),
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.watchNextLine,
                  icon: const Icon(LucideIcons.chevronRight),
                  onPressed: () => cubit().nextLine(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The line's box: two rows of words at [fontSize], each with its readings
/// above at half the size, and two lines of translation beneath.
double _lineBoxHeight(double fontSize) =>
    2 * (fontSize * 1.4 + fontSize * 0.5 * 1.4) + 8 + 2 * 24;

/// The line shown, its words tappable with their readings above, those the
/// studyset holds underlined; the translation beneath.
class const _Line({required final double fontSize}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<WatchCubit>().state;
    switch (state.status) {
      case WatchStatus.loading:
        return const Center(child: AppLoadingIndicator());
      case WatchStatus.failed:
        return Center(
          child: Text(
            jellyfinProblemText(l10n, state.problem ?? JellyfinProblem.failed),
            textAlign: TextAlign.center,
          ),
        );
      case WatchStatus.ready:
    }
    if (state.studyTrack == null) {
      return Center(
        child: Text(l10n.watchNoSubtitles, textAlign: TextAlign.center),
      );
    }
    final line = state.line;
    if (line == null) {
      return const SizedBox();
    }
    final translation = switch (state.translationOf(line)) {
      final text? => oneLine(text),
      null => null,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LineWords(line: line, fontSize: fontSize),
        if (translation != null) ...[
          const SizedBox(height: 8),
          Text(
            translation,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// A song: its cover as the player's picture, square, its colours glowing
/// around it in the dark theme, and its lyrics beside it on a desktop
/// (below it on a phone) as a moving banner (decided 2026-10-13).
class const _SongStage({
  required final bool wide,
  required final ValueNotifier<WatchSettingsPage?> settings,

  /// Told the cover's colour as the glow copies it.
  required final ValueNotifier<Color?> colour,
}) extends StatefulWidget {
  @override
  State<_SongStage> createState() => _SongStageState();
}

class _SongStageState() extends State<_SongStage> {
  /// Around the cover, which the glow copies.
  final _picture = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final item = context.select<WatchCubit, JellyfinItem?>(
      (cubit) => cubit.state.item,
    );
    final image = item == null || !item.hasImage
        ? null
        : Dependencies.of(context).jellyfin.imageOf(item, height: 800);
    final placeholder = ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Icon(
        LucideIcons.music,
        size: 64,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    final cover = image == null
        ? placeholder
        : Image.network(
            '${image.url}',
            headers: image.headers,
            fit: BoxFit.cover,
            errorBuilder: (imageContext, _, _) => placeholder,
          );
    final player = WatchPlayer(
      frame: _picture,
      settings: widget.settings,
      picture: cover,
      aspectRatio: 1,
    );
    return AmbientGlow(
      source: _picture,
      onColour: (colour) => widget.colour.value = colour,
      child: widget.wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(child: player),
                  ),
                ),
                const Expanded(flex: 5, child: _LyricsBanner(wide: true)),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(height: 240, child: Center(child: player)),
                ),
                const SizedBox(
                  height: 220,
                  child: _LyricsBanner(wide: false),
                ),
              ],
            ),
    );
  }
}

/// A song's lyrics as a moving banner, as music players show them: every
/// line, the one sung large and bright, the others smaller and faded, the
/// one sung kept in view as the song goes on; every word tappable as in a
/// video's line, and a faded line's start a tap away. Lyrics without times
/// show whole and bright, none followed.
class const _LyricsBanner({required final bool wide}) extends StatefulWidget {
  @override
  State<_LyricsBanner> createState() => _LyricsBannerState();
}

class _LyricsBannerState() extends State<_LyricsBanner> {
  final _keys = <int, GlobalKey>{};
  int? _shown;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<WatchCubit>().state;
    if (state.status != WatchStatus.ready) {
      return const SizedBox();
    }
    if (state.lines.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(l10n.watchNoLyrics, textAlign: TextAlign.center),
        ),
      );
    }
    final sung = state.synced ? state.line : null;
    if (sung != null && sung != _shown) {
      _shown = sung;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final line = _keys[sung]?.currentContext;
        if (line != null && line.mounted) {
          Scrollable.ensureVisible(
            line,
            alignment: 0.4,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
    final big = widget.wide ? 30.0 : 22.0;
    final small = widget.wide ? 20.0 : 16.0;
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: 24,
        vertical: widget.wide ? 96 : 24,
      ),
      child: Column(
        crossAxisAlignment: widget.wide
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          for (var index = 0; index < state.lines.length; index++)
            Padding(
              key: _keys[index] ??= GlobalKey(),
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: sung == null || sung == index ? 1 : 0.45,
                child: GestureDetector(
                  onTap: state.synced
                      ? () => context.read<WatchCubit>().playLine(index)
                      : null,
                  child: LineWords(
                    line: index,
                    fontSize: sung == index ? big : small,
                    alignment: widget.wide
                        ? WrapAlignment.start
                        : WrapAlignment.center,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Beside the video: the word chosen, or the video's words; the sources
/// of the words pinned in its lower right corner (decided 2026-10-13).
class const _Panel({
  required final Dictionary? dictionary,

  /// The picture's colour now, which the panel takes.
  required final ValueListenable<Color?> colour,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dictionary = this.dictionary;
    if (dictionary == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(l10n.dictionaryNone, textAlign: TextAlign.center),
      );
    }
    final selected = context.select<WatchCubit, bool>(
      (cubit) => cubit.state.chosenLine != null,
    );
    return _VideoTint(
      colour: colour,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DeviceDictionaryOffer(
            dictionary: dictionary,
            onReady: () => unawaited(context.read<WatchCubit>().recut()),
          ),
          Expanded(
            child: selected
                ? _ChosenWord(dictionary: dictionary)
                : _VideoWords(dictionary: dictionary),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
            child: Align(
              alignment: Alignment.bottomRight,
              child: DictionarySources(
                dictionary: dictionary,
                padding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The panel in the video's colour (decided 2026-10-13): in the dark theme
/// always, the colour of the glow beside it as it changes with the scene
/// ([AmbientGlow]'s copy, no lighter than text stays readable on, as strong
/// as the glow and fading into the next as it does); in the light theme,
/// which has no glow, a tint while the pointer is over it. What lights up
/// in it takes a colour scheme made from the same colour.
class const _VideoTint({
  required final ValueListenable<Color?> colour,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_VideoTint> createState() => _VideoTintState();
}

class _VideoTintState() extends State<_VideoTint> {
  bool _over = false;

  /// The scheme made last, and what from.
  ColorScheme? _scheme;
  (Color, Brightness)? _of;

  ColorScheme? _schemeOf(Color? colour, Brightness brightness) {
    if (colour == null) {
      return null;
    }
    if (_of != (colour, brightness)) {
      _of = (colour, brightness);
      _scheme = ColorScheme.fromSeed(
        seedColor: colour,
        brightness: brightness,
      );
    }
    return _scheme;
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final dark = brightness == Brightness.dark;
    return ValueListenableBuilder(
      valueListenable: widget.colour,
      builder: (context, colour, child) {
        final scheme = _schemeOf(colour, brightness);
        return _VideoColour(
          scheme: scheme,
          child: MouseRegion(
            onEnter: (_) => setState(() => _over = true),
            onExit: (_) => setState(() => _over = false),
            child: AnimatedContainer(
              // As the glow fades from one copy into the next.
              duration: Duration(milliseconds: dark ? 1500 : 250),
              color: switch ((colour, scheme)) {
                (final colour?, _) when dark => panelColourOf(
                  colour,
                ).withValues(alpha: 0.45),
                (_, final scheme?) when _over =>
                  scheme.secondaryContainer.withValues(alpha: 0.6),
                _ => Colors.transparent,
              },
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// The colour scheme of the video's picture, for what lights up in it.
class const _VideoColour({
  required final ColorScheme? scheme,
  required super.child,
}) extends InheritedWidget {
  /// The colour an entry under the pointer takes: the video's, or the
  /// theme's own without a picture.
  static Color litOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_VideoColour>()
          ?.scheme
          ?.secondaryContainer ??
      Theme.of(context).colorScheme.secondaryContainer;

  @override
  bool updateShouldNotify(_VideoColour oldWidget) => scheme != oldWidget.scheme;
}

/// The word chosen: as it stands and what it is a form of, its line and
/// translation, and its entries, each to add with the line, how far it is
/// learnt if the studyset holds it, and a link to it on the web (Jisho for
/// Japanese, else Wiktionary: `wordSiteOf`).
class const _ChosenWord({required final Dictionary dictionary})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    WatchCubit cubit() => context.read<WatchCubit>();
    final state = context.watch<WatchCubit>().state;
    final line = state.chosenLine;
    if (line == null) {
      return const SizedBox();
    }
    final part = state.selectedPart;
    final translation = state.translationOf(line);
    final heading = Row(
      children: [
        Expanded(
          child: Text(
            part?.text ?? state.stretch?.text ?? '',
            style: theme.textTheme.headlineSmall,
          ),
        ),
        IconButton(
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          icon: const Icon(LucideIcons.x),
          onPressed: () => cubit().unselect(),
        ),
      ],
    );
    final lineAndTranslation = [
      Text(oneLine(state.lines[line].text)),
      if (translation != null)
        Text(
          oneLine(translation),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
    ];
    // A stretch chosen by hand while it is looked up, if that failed, or
    // when the dictionary has no such word: the web may still know it.
    final site = wordSiteOf(dictionary.language);
    if (part == null || !part.isWord) {
      final text = part?.text ?? state.stretch?.text ?? '';
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        children: [
          heading,
          ...lineAndTranslation,
          const SizedBox(height: 16),
          if (part == null && !state.stretchFailed)
            const Center(child: AppLoadingIndicator())
          else ...[
            Text(
              state.stretchFailed
                  ? l10n.watchStretchFailed
                  : l10n.watchStretchNone(text),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                icon: const Icon(LucideIcons.externalLink, size: 16),
                label: Text(l10n.watchStretchSearch(site.name)),
                onPressed: () => launchUrl(
                  site.search(text),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ),
          ],
        ],
      );
    }
    // On the headword's line, at its end (decided 2026-10-13): the web, and
    // Add for a word the studyset lacks.
    List<Widget> actions(DictionaryWord entry) => [
      _WordLink(word: entry, site: site),
      if (!state.known.contains(entry.ref))
        FilledButton.tonal(
          style: FilledButton.styleFrom(
            visualDensity: VisualDensity.compact,
          ),
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            final added = await cubit().add(entry);
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  added
                      ? l10n.watchAdded(entry.headword)
                      : l10n.watchAddFailed(entry.headword),
                ),
              ),
            );
          },
          child: Text(l10n.watchAdd),
        ),
    ];
    Widget? beside(DictionaryWord word) => state.known.contains(word.ref)
        ? _ProgressChip(schedule: state.progress[word.ref])
        : null;
    Widget row(DictionaryWord entry) => _Unfolding(
      word: entry,
      folded: DictionaryWordTile(
        word: entry,
        progress: beside(entry),
        actions: actions(entry),
      ),
      whole: DictionaryWordTile(
        word: entry,
        whole: true,
        progress: beside(entry),
        actions: actions(entry),
      ),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
      children: [
        heading,
        if (part.steps.isNotEmpty)
          Text(
            l10n.watchFormOf(part.entries.first.headword),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: 8),
        ...lineAndTranslation,
        const SizedBox(height: 8),
        // Where Add puts a word, just above it.
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AddDestinationButton(
            studysetId: context.select<WatchCubit, String>(
              (cubit) => cubit.studysetId,
            ),
          ),
        ),
        for (final (index, entry) in part.entries.indexed) ...[
          if (index > 0) const Divider(height: 1),
          row(entry),
        ],
        // What the cut may have missed (decided 2026-10-13).
        if (part.wider.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(l10n.watchWider, style: theme.textTheme.titleSmall),
          for (final wider in part.wider)
            for (final entry in wider.entries) ...[
              const Divider(height: 1),
              row(entry),
            ],
        ],
      ],
    );
  }
}

/// An entry with its senses folded to two lines, unfolding over the list
/// (decided 2026-10-13): after a moment under the pointer, or on a tap, it
/// takes the video's colour and its whole senses show in a card laid over
/// the rows below, so nothing moves under the pointer; a tap keeps the card
/// open, and leaving it closes it. An entry whose senses fit stays as it is.
class const _Unfolding({
  required final DictionaryWord word,
  required final Widget folded,
  required final Widget whole,
}) extends StatefulWidget {
  /// How long the pointer rests on an entry before it unfolds (decided
  /// 2026-10-13: 0.3 s opened entries the pointer only passed over).
  static const rest = Duration(milliseconds: 600);

  @override
  State<_Unfolding> createState() => _UnfoldingState();
}

class _UnfoldingState() extends State<_Unfolding> {
  final _link = LayerLink();
  final _card = OverlayPortalController();
  Timer? _wait;
  var _pinned = false;
  var _overRow = false;
  var _overCard = false;

  void _open() {
    if (mounted && !_card.isShowing) {
      setState(_card.show);
    }
  }

  void _close() {
    if (mounted && _card.isShowing) {
      setState(_card.hide);
    }
  }

  /// Closes it once the pointer is over neither the entry nor its card,
  /// unless kept open: a moment's grace to cross from one to the other.
  void _leave() {
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 150), () {
      if (!_overRow && !_overCard && !_pinned) {
        _close();
      }
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  /// Whether the senses run over two lines at [width].
  bool _folds(BuildContext context, double width) {
    final theme = Theme.of(context);
    final painter = TextPainter(
      text: vocabularySensesSpan(
        context,
        widget.word.senses,
        style: theme.textTheme.bodyMedium,
      ),
      maxLines: 2,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final folds = painter.didExceedMaxLines;
    painter.dispose();
    return folds;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // The senses' room: the row less its padding and what is beside it.
      if (!_folds(context, box.maxWidth - 40)) {
        return widget.folded;
      }
      final lit = _VideoColour.litOf(context);
      return CompositedTransformTarget(
        link: _link,
        child: OverlayPortal(
          controller: _card,
          overlayChildBuilder: (overlay) {
            final row = context.findRenderObject();
            final top = row is RenderBox && row.hasSize
                ? row.localToGlobal(Offset.zero).dy
                : 0.0;
            final height = MediaQuery.sizeOf(overlay).height;
            // Below the entry where there is room, else up from its foot.
            final below = height - top - 16;
            final up = below < 240;
            return CompositedTransformFollower(
              link: _link,
              targetAnchor: up ? Alignment.bottomLeft : Alignment.topLeft,
              followerAnchor: up ? Alignment.bottomLeft : Alignment.topLeft,
              child: Align(
                alignment: up ? Alignment.bottomLeft : Alignment.topLeft,
                child: MouseRegion(
                  onEnter: (_) {
                    _overCard = true;
                    _wait?.cancel();
                  },
                  onExit: (_) {
                    _overCard = false;
                    _leave();
                  },
                  child: SizedBox(
                    width: box.maxWidth,
                    child: Material(
                      elevation: 8,
                      color: lit,
                      borderRadius: BorderRadius.circular(12),
                      clipBehavior: Clip.antiAlias,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: up
                              ? (row is RenderBox && row.hasSize
                                        ? top + row.size.height
                                        : height) -
                                    16
                              : below,
                        ),
                        child: SingleChildScrollView(
                          child: GestureDetector(
                            onTap: () {
                              _pinned = false;
                              _close();
                            },
                            child: widget.whole,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          child: MouseRegion(
            onEnter: (_) {
              _overRow = true;
              _wait?.cancel();
              _wait = Timer(_Unfolding.rest, _open);
            },
            onExit: (_) {
              _overRow = false;
              _leave();
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                _pinned = true;
                _open();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                color: _card.isShowing ? lit : Colors.transparent,
                child: widget.folded,
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// How far a word the studyset holds is learnt (decided 2026-10-13): New,
/// Learning, Due, or Learned with when it comes again, in the theme's
/// colours for states.
class const _ProgressChip({required final CardSchedule? schedule})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final extras = theme.extras;
    final schedule = this.schedule;
    final now = clock.now();
    final (text, color) = switch (schedule) {
      null || CardSchedule(isNew: true) => (
        l10n.watchProgressNew,
        theme.colorScheme.onSurfaceVariant,
      ),
      CardSchedule(isLearning: true) => (
        l10n.watchProgressLearning,
        extras.info,
      ),
      CardSchedule(:final due?) when !due.isAfter(now) => (
        l10n.watchProgressDue,
        extras.warning,
      ),
      CardSchedule(:final due) => (
        l10n.watchProgressLearned(_daysUntil(due, now)),
        extras.success,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}

/// Local days from [now] to [due]: 0 for later today, 1 for tomorrow.
int _daysUntil(DateTime? due, DateTime now) {
  if (due == null) {
    return 0;
  }
  final today = DateUtils.dateOnly(now.toLocal());
  final day = DateUtils.dateOnly(due.toLocal());
  return day.difference(today).inDays.clamp(0, 36500);
}

/// The word on the web, in the browser ([site]: Jisho for Japanese, with
/// example sentences and the parts of its kanji; Wiktionary for the
/// rest). Nothing goes there unless tapped.
class const _WordLink({
  required final DictionaryWord word,
  required final WordSite site,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).watchLookUpOn(site.name),
    visualDensity: VisualDensity.compact,
    iconSize: 16,
    icon: const Icon(LucideIcons.externalLink),
    onPressed: () => launchUrl(
      site.entry(word.headword),
      mode: LaunchMode.externalApplication,
    ),
  );
}

/// The video's words, the most frequent first, as the filter lets them
/// through (at first those the studyset lacks); each opens its first
/// line, and those the studyset holds say how far they are learnt.
class const _VideoWords({required final Dictionary dictionary})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    WatchCubit cubit() => context.read<WatchCubit>();
    final state = context.watch<WatchCubit>().state;
    final words = state.words;
    final shown = state.listed;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        state.song
                            ? l10n.watchWordsTitleSong
                            : l10n.watchWordsTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    const _StudyWords(),
                    _WordsFilter(
                      levels: WordLevels.of(dictionary.language),
                    ),
                  ],
                ),
                // A line of its own: the panel is narrow beside the video.
                AddDestinationButton(
                  studysetId: context.select<WatchCubit, String>(
                    (cubit) => cubit.studysetId,
                  ),
                ),
                Text(
                  l10n.watchTapAWord,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (words == null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const AppLoadingIndicator(),
                  const SizedBox(height: 8),
                  Text(l10n.watchWordsFinding),
                ],
              ),
            ),
          )
        else if (shown.isEmpty && words.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.watchFilterEmpty, textAlign: TextAlign.center),
            ),
          )
        else
          SliverList.builder(
            itemCount: shown.length,
            itemBuilder: (context, index) {
              final word = shown[index];
              final entry = word.entry;
              // A word usually written in kana is listed as it is written.
              final kana =
                  entry.reading != null &&
                  (entry.senses.firstOrNull?.misc.contains('uk') ?? false);
              final written = kana ? entry.reading! : entry.headword;
              final read = kana ? entry.headword : entry.reading;
              final held = state.known.contains(entry.ref);
              return ListTile(
                dense: true,
                onTap: () => cubit().showWord(word),
                title: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: written,
                        style: theme.textTheme.titleMedium,
                      ),
                      if (read != null)
                        TextSpan(
                          text: '  $read',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      if (held)
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: _ProgressChip(
                              schedule: state.progress[entry.ref],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                subtitle: CutText(
                  entry.senses.firstOrNull?.glosses.take(3).join('; ') ?? '',
                  maxLines: 1,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (levelOf(entry) case final level?)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          WordLevels.of(dictionary.language).nameOf(level),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    Text(
                      l10n.watchWordCount(word.count),
                      style: theme.textTheme.labelMedium,
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

/// Studying the words of this video (decided 2026-10-13), as a learning
/// path's study button studies a studyset: Study, on their schedules, or
/// Cram, every one once; the studyset's cards of its words, those added
/// before it was watched too, which get its own tag for it. While the
/// studyset holds none of them, it adds the words listed instead; then its
/// menu still adds the new ones listed.
class const _StudyWords() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final holds = context.select<WatchCubit, bool>(
      (cubit) => cubit.holdsWords,
    );
    final song = context.select<WatchCubit, bool>(
      (cubit) => cubit.state.song,
    );
    final fresh = context.select<WatchCubit, int>(
      (cubit) => cubit.state.listedFresh.length,
    );
    Future<void> add() async {
      final messenger = ScaffoldMessenger.of(context);
      final added = await context.read<WatchCubit>().addListed();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.watchAddedWords(added))),
      );
    }

    if (!holds) {
      return Tooltip(
        message: fresh > 0 ? l10n.watchAddListedHint : l10n.watchAddNothing,
        child: FilledButton.tonalIcon(
          style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
          icon: const Icon(LucideIcons.plus, size: 18),
          label: Text(l10n.watchAddListed(fresh)),
          onPressed: fresh > 0 ? add : null,
        ),
      );
    }

    Future<void> study({required bool cram}) async {
      final router = GoRouter.of(context);
      final cubit = context.read<WatchCubit>();
      final focus = await cubit.studyWords(cram: cram);
      if (focus != null) {
        await router.push(
          RoutePaths.study(cubit.studysetId, query: focus.toQuery()),
        );
      }
    }

    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.graduationCap),
          onPressed: () => study(cram: false),
          child: Text(l10n.watchStudyScheduled),
        ),
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.zap),
          onPressed: () => study(cram: true),
          child: Text(l10n.watchStudyCram),
        ),
        if (fresh > 0) ...[
          const Divider(height: 1),
          MenuItemButton(
            leadingIcon: const Icon(LucideIcons.plus),
            onPressed: add,
            child: Text(l10n.watchAddNew(fresh)),
          ),
        ],
      ],
      builder: (context, controller, _) => Tooltip(
        message: song ? l10n.watchStudyWordsSong : l10n.watchStudyWords,
        child: FilledButton.tonalIcon(
          style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
          icon: const Icon(LucideIcons.graduationCap, size: 18),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.watchStudy),
              const Icon(LucideIcons.chevronDown, size: 16),
            ],
          ),
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
        ),
      ),
    );
  }
}

/// The words' filter (decided 2026-10-13): a filter button, dotted while
/// the list is narrowed, opening a menu of whether the studyset holds them
/// (new, held, all), their [levels] (JLPT's, HSK's; none for a language
/// without) and their word classes, several of each at once.
class const _WordsFilter({required final WordLevels levels})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filter = context.select<WatchCubit, WordFilter>(
      (cubit) => cubit.state.filter,
    );
    void set(WordFilter filter) =>
        context.read<WatchCubit>().filterWords(filter);
    final dense = MenuItemButton.styleFrom(
      visualDensity: VisualDensity.compact,
    );
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
      child: Text(text, style: Theme.of(context).textTheme.labelMedium),
    );
    return MenuAnchor(
      menuChildren: [
        for (final (shown, name) in [
          (WordsShown.fresh, l10n.watchFilterFresh),
          (WordsShown.held, l10n.watchFilterHeld),
          (WordsShown.all, l10n.watchFilterAll),
        ])
          RadioMenuButton<WordsShown>(
            value: shown,
            groupValue: filter.shown,
            closeOnActivate: false,
            style: dense,
            onChanged: (shown) => set(filter.copyWith(shown: shown)),
            child: Text(name),
          ),
        if (levels != WordLevels.none) ...[
          const Divider(),
          heading(levels.name),
        ],
        for (final level in [
          ...levels.levels,
          if (levels != WordLevels.none) null,
        ])
          CheckboxMenuButton(
            value: filter.levels.contains(level),
            closeOnActivate: false,
            style: dense,
            onChanged: (on) => set(
              filter.copyWith(
                levels: on ?? false
                    ? {...filter.levels, level}
                    : ({...filter.levels}..remove(level)),
              ),
            ),
            child: Text(
              level == null
                  ? l10n.watchFilterNoLevel(levels.name)
                  : levels.nameOf(level),
            ),
          ),
        const Divider(),
        heading(l10n.watchFilterClass),
        for (final (kind, name) in [
          (WordClass.noun, l10n.watchClassNoun),
          (WordClass.verb, l10n.watchClassVerb),
          (WordClass.adjective, l10n.watchClassAdjective),
          (WordClass.adverb, l10n.watchClassAdverb),
          (WordClass.expression, l10n.watchClassExpression),
          (WordClass.other, l10n.watchClassOther),
        ])
          CheckboxMenuButton(
            value: filter.classes.contains(kind),
            closeOnActivate: false,
            style: dense,
            onChanged: (on) => set(
              filter.copyWith(
                classes: on ?? false
                    ? {...filter.classes, kind}
                    : ({...filter.classes}..remove(kind)),
              ),
            ),
            child: Text(name),
          ),
      ],
      builder: (context, controller, _) => IconButton(
        tooltip: l10n.watchFilter,
        icon: Badge(
          isLabelVisible: filter.narrows,
          smallSize: 8,
          child: const Icon(LucideIcons.listFilter),
        ),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}
