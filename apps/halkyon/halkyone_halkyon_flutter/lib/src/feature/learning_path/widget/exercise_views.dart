import 'dart:math';

import 'package:halkyone_halkyon_core/feature/learning_path/model/answer.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// How a pick shows once the answer was checked: only the person's own
/// picks are marked (decided 2026-10-02); what they didn't pick is never
/// revealed.
enum PickMark() {
  /// Not checked, or not picked.
  none,

  /// Picked and right.
  right,

  /// Picked and wrong.
  wrong,
}

/// The mark of the pick [index] after [grade]; none before a check.
PickMark markOf(Grade? grade, int index, {required bool picked}) {
  if (grade == null || !picked) {
    return PickMark.none;
  }
  return grade.wrongPicks.contains(index) ? PickMark.wrong : PickMark.right;
}

/// [exercise] to answer: [answer] so far, reported anew through
/// [onAnswered]; checked by [grade], when it was.
class const ExerciseView({
  required final String stepId,
  required final Exercise exercise,
  required final ExerciseAnswer? answer,
  required final Grade? grade,
  required final ValueChanged<ExerciseAnswer> onAnswered,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (exercise) {
    SingleChoice(:final options) => _Choices(
      options: options,
      multiple: false,
      selected: switch (answer) {
        SingleChoiceAnswer(:final selected) => {selected},
        _ => const {},
      },
      grade: grade,
      onTap: (index) => onAnswered(SingleChoiceAnswer(index)),
    ),
    MultipleChoice(:final options) => _Choices(
      options: options,
      multiple: true,
      selected: switch (answer) {
        MultipleChoiceAnswer(:final selected) => selected,
        _ => const {},
      },
      grade: grade,
      onTap: (index) {
        final selected = switch (answer) {
          MultipleChoiceAnswer(:final selected) => {...selected},
          _ => <int>{},
        };
        if (!selected.remove(index)) {
          selected.add(index);
        }
        onAnswered(MultipleChoiceAnswer(selected));
      },
    ),
    final DragAndDrop exercise => DragAndDropView(
      exercise: exercise,
      placements: switch (answer) {
        DragAndDropAnswer(:final placements) => placements,
        _ => const {},
      },
      grade: grade,
      onChanged: (placements) => onAnswered(DragAndDropAnswer(placements)),
    ),
    final FillInTheBlank exercise => FillInTheBlankView(
      seed: stepId.hashCode,
      exercise: exercise,
      words: switch (answer) {
        FillInTheBlankAnswer(:final words) => words,
        _ => List<String?>.filled(exercise.gaps, null),
      },
      grade: grade,
      onChanged: (words) => onAnswered(FillInTheBlankAnswer(words)),
    ),
  };
}

/// The options of a choice, as cards: a radio or a checkbox each.
class const _Choices({
  required final List<String> options,
  required final bool multiple,
  required final Set<int> selected,
  required final Grade? grade,
  required final ValueChanged<int> onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (multiple)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              l10n.runnerSelectAll,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        for (final (index, option) in options.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _MarkedCard(
              mark: markOf(grade, index, picked: selected.contains(index)),
              selected: selected.contains(index),
              onTap: () => onTap(index),
              child: Row(
                children: [
                  Icon(switch ((multiple, selected.contains(index))) {
                    (false, true) => LucideIcons.circleDot,
                    (false, false) => LucideIcons.circle,
                    (true, true) => LucideIcons.squareCheck,
                    (true, false) => LucideIcons.square,
                  }, size: 20),
                  const SizedBox(width: 12),
                  Expanded(child: Text(option)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A card that shows whether it is chosen, and once checked, whether that
/// was right.
class const _MarkedCard({
  required final PickMark mark,
  required final bool selected,
  required final VoidCallback? onTap,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final extras = theme.extras;
    final border = switch (mark) {
      PickMark.right => extras.success,
      PickMark.wrong => colors.error,
      PickMark.none => selected ? colors.primary : colors.outlineVariant,
    };
    return Material(
      color: switch (mark) {
        PickMark.right => extras.success.withValues(alpha: 0.12),
        PickMark.wrong => colors.error.withValues(alpha: 0.12),
        PickMark.none =>
          selected ? colors.primary.withValues(alpha: 0.08) : colors.surface,
      },
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: border, width: selected ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(14), child: child),
      ),
    );
  }
}

/// Items to drag into their categories, or to tap and then place by tapping
/// a category; a placed item goes back to the pool when tapped.
class const DragAndDropView({
  /// What to sort.
  required final DragAndDrop exercise,

  /// The category each placed item is in, by the item's index.
  required final Map<int, int> placements,

  /// How the last check came out; null until checked.
  required final Grade? grade,

  /// Called with the placements after every move.
  required final ValueChanged<Map<int, int>> onChanged,
  super.key,
}) extends StatefulWidget {
  @override
  State<DragAndDropView> createState() => _DragAndDropViewState();
}

class _DragAndDropViewState() extends State<DragAndDropView> {
  /// The item tapped in the pool, waiting for a category.
  int? _picked;

  void _place(int item, int target) {
    setState(() => _picked = null);
    widget.onChanged({...widget.placements, item: target});
  }

  void _unplace(int item) =>
      widget.onChanged({...widget.placements}..remove(item));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final items = widget.exercise.items;
    final pool = [
      for (var i = 0; i < items.length; i++)
        if (!widget.placements.containsKey(i)) i,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.runnerDragHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in pool)
              Draggable<int>(
                data: item,
                feedback: Material(
                  type: MaterialType.transparency,
                  child: _Chip(text: items[item].text, selected: true),
                ),
                childWhenDragging: Opacity(
                  opacity: 0.3,
                  child: _Chip(text: items[item].text),
                ),
                child: _Chip(
                  text: items[item].text,
                  selected: _picked == item,
                  onTap: () => setState(
                    () => _picked = _picked == item ? null : item,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        for (final (target, name) in widget.exercise.targets.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: DragTarget<int>(
              onAcceptWithDetails: (details) => _place(details.data, target),
              builder: (context, candidates, _) => _MarkedCard(
                mark: PickMark.none,
                selected: candidates.isNotEmpty,
                onTap: _picked == null ? null : () => _place(_picked!, target),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final MapEntry(key: item, value: at)
                            in widget.placements.entries)
                          if (at == target)
                            _Chip(
                              text: items[item].text,
                              mark: markOf(widget.grade, item, picked: true),
                              onTap: () => _unplace(item),
                            ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A passage with gaps to fill from a pool of words: dragged into a gap, or
/// tapped into the first empty one; a filled gap gives its word back when
/// tapped. The pool is shuffled the same way every time, from [seed].
class const FillInTheBlankView({
  required final int seed,
  required final FillInTheBlank exercise,
  required final List<String?> words,
  required final Grade? grade,
  required final ValueChanged<List<String?>> onChanged,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final shuffled = [...exercise.blanks]..shuffle(Random(seed));
    // What is left in the pool: every word, less one of each placed.
    final pool = [...shuffled];
    for (final word in words) {
      if (word != null) {
        pool.remove(word);
      }
    }
    void fill(int gap, String word) {
      final next = [...words];
      if (next[gap] case final old?) {
        pool.add(old);
      }
      next[gap] = word;
      onChanged(next);
    }

    final parts = exercise.parts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.runnerBlankHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        // One paragraph with the gaps standing in its lines: a Wrap of a
        // Text per part gave a long part the width to itself, and put each
        // gap, and the text after it, on a line of its own.
        Text.rich(
          TextSpan(
            style: theme.textTheme.bodyLarge,
            children: [
              for (var gap = 0; gap < exercise.gaps; gap++) ...[
                TextSpan(text: parts[gap]),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Padding(
                    // Room above and below, so a gap on one line doesn't
                    // touch a gap on the next.
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: DragTarget<String>(
                      onAcceptWithDetails: (details) => fill(gap, details.data),
                      builder: (context, candidates, _) => _Gap(
                        word: words[gap],
                        highlighted: candidates.isNotEmpty,
                        mark: markOf(grade, gap, picked: words[gap] != null),
                        onTap: words[gap] == null
                            ? null
                            : () => onChanged([...words]..[gap] = null),
                      ),
                    ),
                  ),
                ),
              ],
              TextSpan(text: parts.last),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final word in pool)
              Draggable<String>(
                data: word,
                feedback: Material(
                  type: MaterialType.transparency,
                  child: _Chip(text: word, selected: true),
                ),
                childWhenDragging: Opacity(
                  opacity: 0.3,
                  child: _Chip(text: word),
                ),
                child: _Chip(
                  text: word,
                  onTap: () {
                    final empty = words.indexOf(null);
                    if (empty >= 0) {
                      fill(empty, word);
                    }
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// A gap in a passage: empty, or holding a word.
class const _Gap({
  required final String? word,
  required final bool highlighted,
  required final PickMark mark,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (word case final word?) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: _Chip(text: word, mark: mark, onTap: onTap),
      );
    }
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: 72,
      height: 32,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: highlighted ? colors.primary : colors.outline,
            width: 2,
          ),
        ),
      ),
    );
  }
}

/// A word or an item to move: tappable, and marked once checked.
class const _Chip({
  required final String text,
  final bool selected = false,
  final PickMark mark = PickMark.none,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final extras = theme.extras;
    final color = switch (mark) {
      PickMark.right => extras.success,
      PickMark.wrong => colors.error,
      PickMark.none => selected ? colors.primary : colors.outline,
    };
    return ActionChip(
      label: Text(text),
      onPressed: onTap,
      side: BorderSide(
        color: color,
        width: selected || mark != PickMark.none ? 2 : 1,
      ),
      backgroundColor: switch (mark) {
        PickMark.right => extras.success.withValues(alpha: 0.12),
        PickMark.wrong => colors.error.withValues(alpha: 0.12),
        PickMark.none => null,
      },
    );
  }
}
