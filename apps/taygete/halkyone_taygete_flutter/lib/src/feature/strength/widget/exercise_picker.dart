import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise_catalogue.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/widget/strength_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Picks an exercise (ADR 0035, D1): the person's [own] first, then the
/// catalogue's by how they move, each saying what [place] lacks for it
/// (D4), and a new one of the person's own; the one picked, or null.
Future<Exercise?> showExercisePicker(
  BuildContext context, {
  required List<Exercise> own,
  PlaceContent? place,
}) => showAdaptiveSheet<Exercise>(
  context,
  builder: (context) => _Picker(own: own, place: place),
);

class const _Picker({
  required final List<Exercise> own,
  final PlaceContent? place,
}) extends StatefulWidget {
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState() extends State<_Picker> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final query = _query.trim().toLowerCase();
    bool shown(Exercise exercise) =>
        query.isEmpty ||
        l10n.exerciseTitle(exercise).toLowerCase().contains(query);
    Widget tile(Exercise exercise) {
      final missing = switch (widget.place) {
        final place? => exercise.missingAt(place),
        null => const <ExerciseNeed>[],
      };
      return ListTile(
        title: Text(
          l10n.exerciseTitle(exercise),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: missing.isEmpty
            ? null
            : Text(
                l10n.strengthMissing(l10n.needsList(missing)),
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
        onTap: () => Navigator.of(context).pop(exercise),
      );
    }

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
    final own = widget.own.where(shown).toList();
    return SheetScaffold(
      title: l10n.strengthAddExercise,
      heightFactor: 0.9,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            maxLength: TextLimits.search,
            buildCounter: nearLimitCounter,
            decoration: const InputDecoration(
              prefixIcon: Icon(LucideIcons.search),
            ),
            onChanged: (query) => setState(() => _query = query),
          ),
          ListTile(
            leading: const Icon(LucideIcons.plus),
            title: Text(l10n.strengthOwnExercise),
            onTap: () async {
              final navigator = Navigator.of(context);
              final made = await showOwnExerciseSheet(context, name: _query);
              if (made != null) {
                navigator.pop(made);
              }
            },
          ),
          if (own.isNotEmpty) ...[
            heading(l10n.strengthOwnExercises),
            for (final exercise in own) tile(exercise),
          ],
          for (final pattern in MovementPattern.values)
            if (exerciseCatalogue
                    .where((exercise) => exercise.pattern == pattern)
                    .where(shown)
                    .toList()
                case final exercises when exercises.isNotEmpty) ...[
              heading(l10n.exercisePattern(pattern.name)),
              for (final exercise in exercises) tile(exercise),
            ],
        ],
      ),
    );
  }
}

/// A new exercise of the person's own (ADR 0035, D1): its name, what it
/// needs, what it is done with, how it moves and whether it is held; the
/// exercise, or null where the sheet was left.
Future<Exercise?> showOwnExerciseSheet(
  BuildContext context, {
  String name = '',
}) => showAdaptiveSheet<Exercise>(
  context,
  builder: (context) => _OwnExercise(name: name),
);

class const _OwnExercise({required final String name}) extends StatefulWidget {
  @override
  State<_OwnExercise> createState() => _OwnExerciseState();
}

class _OwnExerciseState() extends State<_OwnExercise> {
  late final _name = TextEditingController(text: widget.name.trim());
  final _needs = <ExerciseNeed>{};
  var _load = ExerciseLoad.body;
  var _pattern = MovementPattern.core;
  var _timed = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = _name.text.trim();
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(text, style: theme.textTheme.titleSmall),
    );
    return SheetScaffold(
      title: l10n.strengthOwnExercise,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: TextLimits.name,
            buildCounter: nearLimitCounter,
            textCapitalization: TextCapitalization.sentences,
            decoration: requiredDecoration(
              context,
              InputDecoration(labelText: l10n.strengthExerciseName),
              missing: name.isEmpty,
            ),
            onChanged: (_) => setState(() {}),
          ),
          heading(l10n.strengthExerciseLoad),
          DropdownMenu<ExerciseLoad>(
            expandedInsets: EdgeInsets.zero,
            initialSelection: _load,
            dropdownMenuEntries: [
              for (final load in ExerciseLoad.values)
                DropdownMenuEntry(
                  value: load,
                  label: l10n.exerciseLoad(load.name),
                ),
            ],
            onSelected: (load) => setState(() => _load = load ?? _load),
          ),
          heading(l10n.strengthExercisePattern),
          DropdownMenu<MovementPattern>(
            expandedInsets: EdgeInsets.zero,
            initialSelection: _pattern,
            dropdownMenuEntries: [
              for (final pattern in MovementPattern.values)
                DropdownMenuEntry(
                  value: pattern,
                  label: l10n.exercisePattern(pattern.name),
                ),
            ],
            onSelected: (pattern) =>
                setState(() => _pattern = pattern ?? _pattern),
          ),
          heading(l10n.strengthExerciseNeeds),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final need in ExerciseNeed.values)
                FilterChip(
                  label: Text(l10n.exerciseNeed(need.name)),
                  selected: _needs.contains(need),
                  onSelected: (on) => setState(
                    () => on ? _needs.add(need) : _needs.remove(need),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.strengthExerciseTimed),
            value: _timed,
            onChanged: (on) => setState(() => _timed = on),
          ),
        ],
      ),
      footer: FilledButton(
        onPressed: name.isEmpty
            ? null
            : () => Navigator.of(context).pop(
                Exercise(
                  name: name,
                  needs: [
                    for (final need in ExerciseNeed.values)
                      if (_needs.contains(need)) need,
                  ],
                  load: _load,
                  pattern: _pattern,
                  timed: _timed,
                ),
              ),
        child: Text(l10n.strengthExerciseDone),
      ),
    );
  }
}
