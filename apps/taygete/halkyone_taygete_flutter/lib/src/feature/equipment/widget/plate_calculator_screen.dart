import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/bloc/places_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/plate_maths.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/widget/equipment_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// What takes the plates: a bar or handle of `grams`, `implements` at once
/// (two for a pair of dumbbells).
typedef _Bar = ({String label, int grams, int implements});

/// The plate calculator (ADR 0034, D3, D6): at the place chosen (D4), on a
/// bar or handles it has, the load for each weight typed, the plates of a
/// side from the inside out, how far below the weight it is where the
/// plates make none closer, and between sets what comes off and goes on.
class const PlateCalculatorScreen({super.key}) extends StatefulWidget {
  @override
  State<PlateCalculatorScreen> createState() => _PlateCalculatorScreenState();
}

class _PlateCalculatorScreenState() extends State<PlateCalculatorScreen> {
  final _targets = TextEditingController();
  var _bar = 0;

  @override
  void dispose() {
    _targets.dispose();
    super.dispose();
  }

  List<_Bar> _barsOf(
    PlaceContent place,
    AppLocalizations l10n,
    String locale,
  ) => [
    for (final item in place.loadable)
      if (item.grams case final grams?) ...[
        (
          label:
              '${l10n.itemTitle(item)} · ${l10n.weightKg(kilograms(grams, locale))}',
          grams: grams,
          implements: 1,
        ),
        if (item.kind == EquipmentKind.dumbbellHandle && item.count >= 2)
          (
            label:
                '${l10n.plateDumbbellPair} · ${l10n.weightKg(kilograms(grams, locale))}',
            grams: grams,
            implements: 2,
          ),
      ],
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return BlocBuilder<PlacesCubit, PlacesState>(
      builder: (context, state) {
        final chosen = state.chosen;
        final place = chosen?.content;
        final bars = place == null
            ? const <_Bar>[]
            : _barsOf(place, l10n, locale);
        final bar = bars.isEmpty ? null : bars[_bar.clamp(0, bars.length - 1)];
        final targets = gramsListOf(_targets.text);
        return Scaffold(
          appBar: AppBar(title: Text(l10n.plateCalculatorTitle)),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: !state.loaded
                  ? const AppLoadingIndicator()
                  : ListView(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        16,
                        16,
                        16 + MediaQuery.paddingOf(context).bottom,
                      ),
                      children: [
                        if (place == null)
                          Text(l10n.plateNoPlace, textAlign: TextAlign.center)
                        else ...[
                          DropdownMenu<String>(
                            expandedInsets: EdgeInsets.zero,
                            label: Text(l10n.platePlace),
                            initialSelection: chosen!.id,
                            dropdownMenuEntries: [
                              for (final each in state.all)
                                if (each.content case final content?)
                                  DropdownMenuEntry(
                                    value: each.id,
                                    label: content.name,
                                  ),
                            ],
                            onSelected: (id) {
                              if (id != null) {
                                setState(() => _bar = 0);
                                unawaited(
                                  context.read<PlacesCubit>().choose(id),
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          if (bar == null)
                            Text(l10n.plateNoBar, textAlign: TextAlign.center)
                          else ...[
                            DropdownMenu<int>(
                              // A new place's bars are another list.
                              key: ValueKey(chosen.id),
                              expandedInsets: EdgeInsets.zero,
                              label: Text(l10n.plateBar),
                              initialSelection: bars.indexOf(bar),
                              dropdownMenuEntries: [
                                for (final (index, each) in bars.indexed)
                                  DropdownMenuEntry(
                                    value: index,
                                    label: each.label,
                                  ),
                              ],
                              onSelected: (index) =>
                                  setState(() => _bar = index ?? 0),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _targets,
                              keyboardType: TextInputType.text,
                              decoration: InputDecoration(
                                labelText: l10n.plateTargets,
                                helperText: l10n.plateTargetsHelper,
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                            const SizedBox(height: 16),
                            if (targets != null)
                              ..._results(
                                context,
                                loadSeries(
                                  targets,
                                  bar: bar.grams,
                                  plates: place.plates,
                                  implements: bar.implements,
                                ),
                                bar,
                              ),
                          ],
                        ],
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _results(
    BuildContext context,
    List<SeriesStep> steps,
    _Bar bar,
  ) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return [
      for (final (index, step) in steps.indexed) ...[
        if (index > 0) const SizedBox(height: 12),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (steps.length > 1)
                    Expanded(
                      child: Text(
                        l10n.plateSet(index + 1),
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                  Text(
                    l10n.weightKg(
                      kilograms(step.load?.grams ?? step.target, locale),
                    ),
                    style: theme.textTheme.titleLarge,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              switch (step.load) {
                null => Text(
                  l10n.plateBelowBar(kilograms(bar.grams, locale)),
                  style: muted,
                ),
                final load => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      load.side.isEmpty
                          ? l10n.plateBarAlone
                          : l10n.plateSide(l10n.plateList(load.side, locale)),
                    ),
                    if (load.short > 0)
                      Text(
                        l10n.plateShort(kilograms(load.short, locale)),
                        style: muted?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                  ],
                ),
              },
              if (step.change case final change? when steps.length > 1) ...[
                const SizedBox(height: 8),
                if (change.count == 0)
                  Text(l10n.plateNoChange, style: muted)
                else ...[
                  if (change.off.isNotEmpty)
                    Text(
                      l10n.plateOff(l10n.plateList(change.off, locale)),
                      style: muted,
                    ),
                  if (change.on.isNotEmpty)
                    Text(
                      l10n.plateOn(l10n.plateList(change.on, locale)),
                      style: muted,
                    ),
                ],
              ],
            ],
          ),
        ),
      ],
      if (steps.length > 1) ...[
        const SizedBox(height: 12),
        Text(
          l10n.plateMoves(
            steps.fold(0, (sum, step) => sum + (step.change?.count ?? 0)),
          ),
          style: muted,
          textAlign: TextAlign.center,
        ),
      ],
    ];
  }
}
