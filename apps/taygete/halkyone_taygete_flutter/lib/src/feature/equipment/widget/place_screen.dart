import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/bloc/places_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/widget/equipment_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/widget/item_sheet.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/widget/plate_calculator_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A place's equipment (ADR 0034, D2, D6): each piece with what it holds,
/// a tap changing it; equipment added by kind; the place renamed, chosen
/// to train at (D4) or deleted. Every change is kept as it is made.
class const PlaceScreen({required final String id, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return BlocBuilder<PlacesCubit, PlacesState>(
      builder: (context, state) {
        final place = state.all.where((place) => place.id == id).firstOrNull;
        final content = place?.content;
        if (content == null) {
          // Gone, deleted here or on another device, or no longer opening.
          return Scaffold(
            appBar: AppBar(),
            body: state.loaded ? const SizedBox.shrink() : null,
          );
        }
        final chosen = state.chosen?.id == id;
        void save(List<EquipmentItem> items) => unawaited(
          context.read<PlacesCubit>().update(
            id,
            content.copyWith(items: items),
          ),
        );
        return Scaffold(
          appBar: AppBar(
            title: Text(content.name),
            actions: [
              IconButton(
                tooltip: l10n.plateCalculatorTitle,
                icon: const Icon(LucideIcons.calculator),
                onPressed: () => unawaited(_calculate(context)),
              ),
              MenuAnchor(
                menuChildren: [
                  MenuItemButton(
                    leadingIcon: const Icon(LucideIcons.pencil),
                    onPressed: () => unawaited(_rename(context, content)),
                    child: Text(l10n.placeRename),
                  ),
                  MenuItemButton(
                    leadingIcon: const Icon(LucideIcons.trash2),
                    onPressed: () => unawaited(_delete(context)),
                    child: Text(l10n.placeDelete),
                  ),
                ],
                builder: (context, menu, child) => IconButton(
                  icon: const Icon(LucideIcons.ellipsisVertical),
                  onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => unawaited(_addItem(context, content, save)),
            icon: const Icon(LucideIcons.plus),
            label: Text(l10n.placeAddEquipment),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  12,
                  12,
                  12,
                  96 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  SectionCard(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: chosen
                        ? ListTile(
                            leading: Icon(
                              LucideIcons.mapPinCheck,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            title: Text(l10n.equipmentChosen),
                          )
                        : ListTile(
                            leading: const Icon(LucideIcons.mapPin),
                            title: Text(l10n.equipmentChoose),
                            onTap: () => unawaited(
                              context.read<PlacesCubit>().choose(id),
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  if (content.items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.placeEmptyHint,
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    SectionCard(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        children: [
                          for (final (index, item) in content.items.indexed)
                            ListTile(
                              leading: Icon(equipmentIcon(item.kind)),
                              title: Text(
                                l10n.itemTitle(item),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: switch (l10n.itemSummary(
                                item,
                                locale,
                              )) {
                                '' => null,
                                final summary => Text(summary),
                              },
                              onTap: () => unawaited(
                                _editItem(context, content, index, save),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _calculate(BuildContext context) async {
    final cubit = context.read<PlacesCubit>();
    await cubit.choose(id);
    if (context.mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => BlocProvider.value(
            value: cubit,
            child: const PlateCalculatorScreen(),
          ),
        ),
      );
    }
  }

  Future<void> _addItem(
    BuildContext context,
    PlaceContent content,
    void Function(List<EquipmentItem>) save,
  ) async {
    final l10n = AppLocalizations.of(context);
    final kind = await showAdaptiveSheet<EquipmentKind>(
      context,
      builder: (context) => SheetScaffold(
        title: l10n.placeAddEquipment,
        body: Column(
          children: [
            for (final kind in EquipmentKind.values)
              ListTile(
                leading: Icon(equipmentIcon(kind)),
                title: Text(l10n.equipmentKind(kind.name)),
                onTap: () => Navigator.of(context).pop(kind),
              ),
          ],
        ),
      ),
    );
    if (kind == null || !context.mounted) {
      return;
    }
    final item = await showItemSheet(context, kind.usual, added: true);
    if (item case final ItemEdited edited) {
      save([...content.items, edited.item]);
    }
  }

  Future<void> _editItem(
    BuildContext context,
    PlaceContent content,
    int index,
    void Function(List<EquipmentItem>) save,
  ) async {
    switch (await showItemSheet(context, content.items[index])) {
      case ItemEdited(:final item):
        save([...content.items]..[index] = item);
      case ItemRemoved():
        save([...content.items]..removeAt(index));
      case null:
        break;
    }
  }

  Future<void> _rename(BuildContext context, PlaceContent content) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<PlacesCubit>();
    final controller = TextEditingController(text: content.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.placeRename),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: TextLimits.name,
          buildCounter: nearLimitCounter,
          decoration: InputDecoration(labelText: l10n.placeName),
          onSubmitted: (name) => Navigator.of(context).pop(name),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(l10n.placeSave),
          ),
        ],
      ),
    );
    // Not disposed here: the dialog's field is still built while it fades
    // out, and a controller nothing else holds goes with it.
    if (name != null && name.trim().isNotEmpty) {
      await cubit.update(id, content.copyWith(name: name.trim()));
    }
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<PlacesCubit>();
    final navigator = Navigator.of(context);
    if (await confirmDestructiveAction(
      context,
      title: l10n.placeDelete,
      message: l10n.placeDeleteMessage,
      confirmLabel: l10n.placeDelete,
    )) {
      navigator.pop();
      await cubit.delete(id);
    }
  }
}
