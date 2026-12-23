import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note_fields.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/filter_query.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/saved_filter.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The key of the editor's query field.
const filterQueryKey = ValueKey('filter-query');

/// The key of the editor's name field.
const filterNameKey = ValueKey('filter-name');

/// The key of the editor's saving button.
const filterSaveKey = ValueKey('filter-save');

/// Asks for a filter (ADR 0033, D35), [current]'s to change: its name, what
/// it asks, how many of [tasks] that finds as it is typed, or where it
/// wasn't understood. A screen on a phone, a dialog otherwise, as Todoist's.
/// Null where the person changed their mind.
Future<FilterContent?> editFilter(
  BuildContext context, {
  required List<OpenTask> tasks,
  required FilterWorld world,
  FilterContent? current,
}) {
  final compact = !context.windowSize.isAtLeastMedium;
  return showDialog<FilterContent>(
    context: context,
    builder: (context) {
      final editor = _FilterEditor(
        tasks: tasks,
        world: world,
        current: current,
      );
      return compact
          ? Dialog.fullscreen(child: editor)
          : Dialog(
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 520,
                  maxHeight: 680,
                ),
                child: editor,
              ),
            );
    },
  );
}

class const _FilterEditor({
  required final List<OpenTask> tasks,
  required final FilterWorld world,
  required final FilterContent? current,
}) extends StatefulWidget {
  @override
  State<_FilterEditor> createState() => _FilterEditorState();
}

class _FilterEditorState() extends State<_FilterEditor> {
  late final _name = TextEditingController(text: widget.current?.name);
  late var _description = widget.current?.description;
  late final _query = TextEditingController(text: widget.current?.query);
  late var _color = widget.current?.color ?? PaletteColor.cobalt;
  late var _favorite = widget.current?.favorite ?? false;

  @override
  void dispose() {
    _name.dispose();
    _query.dispose();
    super.dispose();
  }

  bool get _ready =>
      _name.text.trim().isNotEmpty &&
      FilterQuery.parse(_query.text) is FilterRead;

  void _save() => Navigator.of(context).pop(
    FilterContent(
      name: _name.text.trim(),
      query: _query.text.trim(),
      description: switch (_description) {
        final note? => withLinks(note),
        null => null,
      },
      color: _color,
      favorite: _favorite,
      position: widget.current?.position ?? 0,
    ),
  );

  Widget _preview(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    if (_query.text.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    return switch (FilterQuery.parse(_query.text)) {
      FilterRead(:final query) => Text(
        switch (tasksOfFilter(query, widget.tasks, widget.world).length) {
          0 => l10n.filterPreviewEmpty,
          final count => l10n.filterMatches(count),
        },
        style: TextStyle(color: scheme.onSurfaceVariant),
      ),
      FilterUnread(:final near) => Text(
        near.isEmpty ? l10n.filterNotReadEnd : l10n.filterNotRead(near),
        style: TextStyle(color: scheme.error),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: Text(widget.current == null ? l10n.filterAdd : l10n.filterEdit),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              key: filterSaveKey,
              onPressed: _ready ? _save : null,
              child: Text(l10n.save),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: filterNameKey,
            controller: _name,
            autofocus: widget.current == null,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l10n.filterName),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          NoteComposer(
            initial: _description,
            hint: l10n.filterDescription,
            onChanged: (note) => _description = note,
          ),
          const SizedBox(height: 12),
          TextField(
            key: filterQueryKey,
            controller: _query,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: l10n.filterQuery,
              hintText: l10n.filterQueryHint,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          _preview(context),
          const SizedBox(height: 8),
          Text(
            l10n.filterHelp,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.colorLabel, style: theme.textTheme.labelLarge),
          const SizedBox(height: 8),
          PaletteColorPicker(
            selected: _color,
            onChanged: (picked) => setState(() => _color = picked),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.filterFavorite),
            value: _favorite,
            onChanged: (value) => setState(() => _favorite = value),
          ),
        ],
      ),
    );
  }
}
