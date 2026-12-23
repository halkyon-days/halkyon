import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note_fields.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a label's name and colour, [current]'s to change, or a new
/// one's; null where the person changed their mind.
Future<LabelContent?> editLabel(
  BuildContext context, {
  LabelContent? current,
}) async {
  final l10n = AppLocalizations.of(context);
  final named = await _nameAndColor(
    context,
    title: current == null ? l10n.labelAdd : l10n.labelEdit,
    name: current?.name ?? '',
    color: current?.color ?? PaletteColor.carrot,
  );
  return switch (named) {
    (:final name, :final color) => LabelContent(
      name: name,
      color: color,
      position: current?.position ?? 0,
      favorite: current?.favorite ?? false,
    ),
    null => null,
  };
}

/// Asks for a section's name, [current]'s to change; null where the person
/// changed their mind.
Future<SectionContent?> editSection(
  BuildContext context,
  SectionContent current,
) async {
  final l10n = AppLocalizations.of(context);
  var description = current.description;
  final named = await _nameAndColor(
    context,
    title: current.name.isEmpty ? l10n.sectionAdd : l10n.sectionEdit,
    name: current.name,
    color: null,
    below: NoteComposer(
      initial: description,
      hint: l10n.taskDescription,
      onChanged: (note) => description = note,
    ),
  );
  return switch (named) {
    (:final name, color: _) => current.copyWith(
      name: name,
      description: switch (description) {
        final note? => withLinks(note),
        null => null,
      },
    ),
    null => null,
  };
}

Future<({String name, PaletteColor? color})?> _nameAndColor(
  BuildContext context, {
  required String title,
  required String name,
  required PaletteColor? color,

  /// What the dialog asks below its name.
  Widget? below,
}) {
  final l10n = AppLocalizations.of(context);
  return showDialog<({String name, PaletteColor? color})>(
    context: context,
    builder: (context) {
      final controller = TextEditingController(text: name);
      var chosen = color;
      void done() {
        final text = controller.text.trim();
        if (text.isNotEmpty) {
          Navigator.of(context).pop((name: text, color: chosen));
        }
      }

      return StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(title),
          // As wide as a dialog's field usually is: the colour picker
          // takes the width it is given.
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: l10n.nameLabel),
                  onSubmitted: (_) => done(),
                ),
                if (below != null) ...[const SizedBox(height: 12), below],
                if (chosen case final current?) ...[
                  const SizedBox(height: 16),
                  Text(
                    l10n.colorLabel,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  PaletteColorPicker(
                    selected: current,
                    onChanged: (picked) => setState(() => chosen = picked),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(onPressed: done, child: Text(l10n.save)),
          ],
        ),
      );
    },
  );
}
