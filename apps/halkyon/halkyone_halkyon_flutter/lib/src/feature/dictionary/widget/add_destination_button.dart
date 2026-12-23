import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/bloc/add_destination_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_adder.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Where words added from the studyset [studysetId] go, and a menu of the
/// studyset and its topics to choose another (decided 2026-10-16: "a quick
/// option button to choose the destination"). Nothing shows for a studyset
/// without topics, where there is nothing to choose.
class const AddDestinationButton({
  required final String studysetId,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      final person = PersonDependencies.of(context);
      return AddDestinationCubit(
        DictionaryAdder(
          person.cards,
          person.tags,
          person.studysets,
          person.settings,
        ),
        person.settings,
        studysetId,
      );
    },
    child: const _Button(),
  );
}

class const _Button() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<AddDestinationCubit>().state;
    final options = state.options;
    final chosen = state.chosenStudyset;
    if (options == null || options.length < 2 || chosen == null) {
      return const SizedBox.shrink();
    }
    return MenuAnchor(
      menuChildren: [
        for (final (:studyset, :depth) in options)
          MenuItemButton(
            leadingIcon: Icon(
              studyset.id == chosen.id ? LucideIcons.check : null,
            ),
            onPressed: () =>
                context.read<AddDestinationCubit>().choose(studyset.id),
            child: Padding(
              padding: EdgeInsetsDirectional.only(start: depth * 16.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: CutText(
                  _name(
                    studyset.content.secondaryTitle,
                    studyset.content.title,
                  ),
                  maxLines: 1,
                ),
              ),
            ),
          ),
      ],
      builder: (context, menu, _) => Tooltip(
        message: l10n.addDestinationHint,
        child: TextButton.icon(
          style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
          icon: const Icon(LucideIcons.folderInput, size: 18),
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: CutText(
                  l10n.addDestination(chosen.content.title),
                  maxLines: 1,
                ),
              ),
              Icon(
                LucideIcons.chevronDown,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A studyset's name in the menu: its secondary title before its title,
  /// as two topics may share one ("N5" of vocabulary and of kanji, say, with
  /// "JLPT" above each).
  static String _name(String? secondary, String title) =>
      secondary == null || secondary.isEmpty ? title : '$secondary $title';
}
