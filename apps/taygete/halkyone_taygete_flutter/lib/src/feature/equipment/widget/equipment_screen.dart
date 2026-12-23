import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/bloc/places_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/widget/place_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/widget/plate_calculator_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Opens *Equipment* over [context]'s, from Settings.
Future<void> openEquipmentScreen(BuildContext context) {
  // The person's app's, which the plans' lists share, so that a place
  // chosen here is chosen there.
  final places = context.read<PlacesCubit>();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) =>
          BlocProvider.value(value: places, child: const EquipmentScreen()),
    ),
  );
}

/// Pushes [screen] over [context]'s, with its places.
Future<void> _pushWithPlaces(BuildContext context, Widget screen) {
  final cubit = context.read<PlacesCubit>();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => BlocProvider.value(value: cubit, child: screen),
    ),
  );
}

/// The places the person trains at (ADR 0034): each with how much it has,
/// the one chosen marked (D4), a place opening its equipment; a new one
/// starting from what a home or a gym usually has, or from nothing (D6);
/// the plate calculator in the app bar.
class const EquipmentScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return BlocBuilder<PlacesCubit, PlacesState>(
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: Text(l10n.equipmentTitle),
          actions: [
            IconButton(
              tooltip: l10n.plateCalculatorTitle,
              icon: const Icon(LucideIcons.calculator),
              onPressed: () => unawaited(
                _pushWithPlaces(context, const PlateCalculatorScreen()),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        floatingActionButton: state.loaded
            ? FloatingActionButton.extended(
                onPressed: () => unawaited(_add(context)),
                icon: const Icon(LucideIcons.plus),
                label: Text(l10n.equipmentAddPlace),
              )
            : null,
        body: !state.loaded
            ? const AppLoadingIndicator()
            : state.all.isEmpty
            ? Center(
                child: EmptyListMessage(
                  icon: LucideIcons.dumbbell,
                  title: l10n.equipmentEmptyTitle,
                  hint: l10n.equipmentEmptyHint,
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: readableContentMaxWidth,
                  ),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      12,
                      12,
                      12,
                      // Room for the button below the last.
                      96 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      SectionCard(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          children: [
                            for (final place in state.all)
                              switch (place.content) {
                                final content? => ListTile(
                                  leading: Icon(
                                    place.id == state.chosen?.id
                                        ? LucideIcons.mapPinCheck
                                        : LucideIcons.mapPin,
                                    color: place.id == state.chosen?.id
                                        ? colors.primary
                                        : null,
                                  ),
                                  title: Text(
                                    content.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    place.id == state.chosen?.id
                                        ? '${l10n.equipmentChosen} · '
                                              '${l10n.equipmentItems(content.items.length)}'
                                        : l10n.equipmentItems(
                                            content.items.length,
                                          ),
                                  ),
                                  trailing: const Icon(
                                    LucideIcons.chevronRight,
                                  ),
                                  onTap: () => unawaited(
                                    _pushWithPlaces(
                                      context,
                                      PlaceScreen(id: place.id),
                                    ),
                                  ),
                                ),
                                null => ListTile(
                                  leading: const Icon(LucideIcons.lock),
                                  title: Text(l10n.equipmentLocked),
                                  trailing: IconButton(
                                    tooltip: l10n.placeDelete,
                                    icon: const Icon(LucideIcons.trash2),
                                    onPressed: () => unawaited(
                                      context.read<PlacesCubit>().delete(
                                        place.id,
                                      ),
                                    ),
                                  ),
                                ),
                              },
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<PlacesCubit>();
    final content = await showAdaptiveSheet<PlaceContent>(
      context,
      builder: (context) => const _NewPlaceSheet(),
    );
    if (content != null) {
      final id = await cubit.add(content);
      if (context.mounted) {
        await _pushWithPlaces(context, PlaceScreen(id: id));
      }
    }
  }
}

/// What a new place starts from.
enum _Start() {
  home,
  gym,
  nothing,
}

/// A new place's name and what it starts from; the place, or null where
/// the sheet was left.
class const _NewPlaceSheet() extends StatefulWidget {
  @override
  State<_NewPlaceSheet> createState() => _NewPlaceSheetState();
}

class _NewPlaceSheetState() extends State<_NewPlaceSheet> {
  var _start = _Start.home;
  final _name = TextEditingController();

  /// Whether the name was typed, so a change of start leaves it.
  var _typed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_typed) {
      _name.text = _defaultName(AppLocalizations.of(context));
    }
  }

  String _defaultName(AppLocalizations l10n) => switch (_start) {
    _Start.home => l10n.placeDefaultHome,
    _Start.gym => l10n.placeDefaultGym,
    _Start.nothing => '',
  };

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    return SheetScaffold(
      title: l10n.placeNewTitle,
      body: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.placeStartFrom,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            SegmentedButton<_Start>(
              segments: [
                ButtonSegment(
                  value: _Start.home,
                  icon: const Icon(LucideIcons.house),
                  label: Text(l10n.placeStartHome),
                ),
                ButtonSegment(
                  value: _Start.gym,
                  icon: const Icon(LucideIcons.dumbbell),
                  label: Text(l10n.placeStartGym),
                ),
                ButtonSegment(
                  value: _Start.nothing,
                  label: Text(l10n.placeStartNothing),
                ),
              ],
              selected: {_start},
              onSelectionChanged: (chosen) => setState(() {
                _start = chosen.single;
                if (!_typed) {
                  _name.text = _defaultName(l10n);
                }
              }),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              maxLength: TextLimits.name,
              buildCounter: nearLimitCounter,
              textCapitalization: TextCapitalization.sentences,
              decoration: requiredDecoration(
                context,
                InputDecoration(labelText: l10n.placeName),
                missing: name.isEmpty,
              ),
              onChanged: (_) => setState(() => _typed = true),
              onSubmitted: (_) => _done(),
            ),
          ],
        ),
      ),
      footer: FilledButton(
        onPressed: name.isEmpty ? null : _done,
        child: Text(l10n.placeAdd),
      ),
    );
  }

  void _done() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      return;
    }
    Navigator.of(context).pop(switch (_start) {
      _Start.home => PlaceContent.home(name),
      _Start.gym => PlaceContent.gym(name),
      _Start.nothing => PlaceContent(name: name),
    });
  }
}
