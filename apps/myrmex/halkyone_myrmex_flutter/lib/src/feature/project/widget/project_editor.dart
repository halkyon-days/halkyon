import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note_fields.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/data/calendar_feeds.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_tree.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/display_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a project as Todoist's Add project does (ADR 0033, D28): its
/// name, description, colour, parent among [projects], whether it is a
/// favourite, and its layout; [current]'s, the project [id], to change, or a
/// new one's. Null where the person changed their mind.
///
/// A screen of its own on a phone, with ← and ✓ in its app bar; where
/// sheets are dialogs (from expanded windows on, and on the desktop), the
/// same in a dialog, as the app's other editors.
Future<ProjectContent?> editProject(
  BuildContext context, {
  required List<StoredProject> projects,
  String? id,
  ProjectContent? current,
}) {
  final editor = _ProjectEditor(id: id, current: current, projects: projects);
  if (sheetShowsAsDialog(context)) {
    return showDialog<ProjectContent>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
          child: editor,
        ),
      ),
    );
  }
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<ProjectContent>(
      fullscreenDialog: true,
      builder: (context) => editor,
    ),
  );
}

class const _ProjectEditor({
  required final String? id,
  required final ProjectContent? current,
  required final List<StoredProject> projects,
}) extends StatefulWidget {
  @override
  State<_ProjectEditor> createState() => _ProjectEditorState();
}

class _ProjectEditorState() extends State<_ProjectEditor> {
  late final _name = TextEditingController(text: widget.current?.name);
  late var _description = widget.current?.description;

  /// Its own colour; none: its parent's, while it has one (a new project
  /// takes it at first, as Learn's sub-studysets do; the developer's review,
  /// 9 Nov 2026).
  late PaletteColor? _color = widget.current?.color;
  late var _parentId = widget.current?.parentId;
  late var _favorite = widget.current?.favorite ?? false;

  /// The layout it is made with, which its Display's Reset returns to.
  late var _layout = widget.current?.defaultView.layout ?? ProjectLayout.list;

  /// The address of the calendar whose events it shows (D39).
  late final _calendar = TextEditingController(
    text: widget.current?.calendarUrl,
  );

  /// Whether [_calendar] is none, or an address a feed can be fetched from.
  bool get _calendarValid =>
      _calendar.text.trim().isEmpty || feedUrl(_calendar.text) != null;

  String? get _calendarUrl => switch (_calendar.text.trim()) {
    '' => null,
    final address => address,
  };

  @override
  void initState() {
    super.initState();
    // ✓ is on once there is a name.
    _name.addListener(() => setState(() {}));
    _calendar.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _calendar.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty || !_calendarValid) {
      return;
    }
    final description = switch (_description) {
      final note? => withLinks(note),
      null => null,
    };
    final current = widget.current;
    Navigator.of(context).pop(switch (current) {
      // A new project starts with its layout (D28).
      null => ProjectContent(
        name: name,
        color: _savedColor,
        description: description,
        parentId: _parentId,
        favorite: _favorite,
        view: ProjectView(layout: _layout),
        defaultView: ProjectView(layout: _layout),
        calendarUrl: _calendarUrl,
      ),
      // The rest kept as it is, its Display too (the developer's review,
      // 4 Nov 2026); a layout picked anew shows at once.
      final current => current.copyWith(
        name: name,
        color: () => _savedColor,
        description: description,
        parentId: () => _parentId,
        favorite: _favorite,
        view: _layout == current.defaultView.layout
            ? null
            : current.view.copyWith(layout: _layout),
        defaultView: current.defaultView.copyWith(layout: _layout),
        calendarUrl: () => _calendarUrl,
      ),
    });
  }

  /// Whether it shows in its parent's colour.
  bool get _inheriting => _parentId != null && _color == null;

  /// The colour it shows in: its own, else its parent's, else cobalt.
  PaletteColor get _shownColor =>
      _color ??
      switch (_parentId) {
        final parent? => colorOfProject(widget.projects, parent),
        null => null,
      } ??
      PaletteColor.cobalt;

  /// What it is saved with: a project of its own always has a colour.
  PaletteColor? get _savedColor => _parentId == null ? _shownColor : _color;

  StoredProject? get _parent => switch (_parentId) {
    final id? => widget.projects.where((p) => p.id == id).firstOrNull,
    null => null,
  };

  Future<void> _pickColor() async {
    final l10n = AppLocalizations.of(context);
    final picked = await showDialog<PaletteColor>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.colorLabel),
        content: SizedBox(
          width: 320,
          child: PaletteColorPicker(
            selected: _shownColor,
            onChanged: (color) => Navigator.of(context).pop(color),
          ),
        ),
      ),
    );
    if (picked != null) {
      setState(() => _color = picked);
    }
  }

  Future<void> _pickParent() async {
    final picked = await pickParentProject(
      context,
      projects: widget.projects,
      id: widget.id,
      current: _parentId,
    );
    if (picked case (:final parentId)) {
      setState(() {
        // Out from under a parent, it keeps the colour it showed.
        if (parentId == null) {
          _color = _shownColor;
        }
        _parentId = parentId;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ui = HalkyonUiLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final canSave = _name.text.trim().isNotEmpty && _calendarValid;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.current == null ? l10n.projectAdd : l10n.projectEdit,
        ),
        actions: [
          IconButton(
            tooltip: l10n.save,
            icon: const Icon(LucideIcons.check),
            onPressed: canSave ? _save : null,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _name,
              autofocus: widget.current == null,
              maxLength: ProjectContent.maxNameLength,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.nameLabel),
              onSubmitted: (_) => _save(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: NoteComposer(
              initial: _description,
              hint: l10n.taskDescription,
              onChanged: (note) => _description = note,
            ),
          ),
          RoundedGroup(
            children: [
              ListTile(
                leading: Icon(
                  LucideIcons.palette,
                  color: paletteText(context, _shownColor),
                ),
                title: Text(l10n.colorLabel),
                trailing: Text(
                  ui.paletteColorName(_shownColor.name),
                  style: TextStyle(color: muted),
                ),
                onTap: _pickColor,
              ),
              if (_parentId != null)
                CheckboxListTile(
                  // Lined up with the rows' icons.
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(l10n.projectInheritColor),
                  value: _inheriting,
                  // Unticked, it keeps the colour it was showing.
                  onChanged: (inherit) => setState(
                    () => _color = inherit ?? false ? null : _shownColor,
                  ),
                ),
              ListTile(
                leading: const Icon(LucideIcons.folderTree),
                title: Text(l10n.projectParent),
                trailing: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: Text(
                    _parent?.content?.name ?? l10n.projectNoParent,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: muted),
                  ),
                ),
                onTap: _pickParent,
              ),
              SwitchListTile(
                secondary: const Icon(LucideIcons.heart),
                title: Text(l10n.projectFavorite),
                value: _favorite,
                onChanged: (on) => setState(() => _favorite = on),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(l10n.layoutTitle, style: theme.textTheme.titleSmall),
          ),
          RoundedGroup(
            children: [
              LayoutPicker<ProjectLayout>(
                selected: _layout,
                segments: projectLayouts(
                  l10n,
                  table:
                      context.windowSize.isAtLeastExpanded ||
                      _layout == ProjectLayout.table,
                ),
                onPicked: (layout) => setState(() => _layout = layout),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              l10n.projectCalendarTitle,
              style: theme.textTheme.titleSmall,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: TextField(
              controller: _calendar,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.projectCalendarAddress,
                prefixIcon: const Icon(LucideIcons.calendarDays),
                // A browser may not fetch it (Halkyon's ADR 0046, D6).
                helperText: PersonScope.of<MyrmexPerson>(context).inBrowser
                    ? l10n.projectCalendarHelpBrowser
                    : l10n.projectCalendarHelp,
                helperMaxLines: 3,
                errorText: _calendarValid ? null : l10n.projectCalendarInvalid,
              ),
              onSubmitted: (_) => _save(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks under which project the project [id] (none: a new one) goes, none
/// for a project of its own, [current] ticked: every project of the
/// person's but itself and its sub-projects (D28), indented as Browse
/// lists them. Null where the person changed their mind.
Future<({String? parentId})?> pickParentProject(
  BuildContext context, {
  required List<StoredProject> projects,
  required String? id,
  required String? current,
}) => showAdaptiveSheet<({String? parentId})>(
  context,
  builder: (context) {
    final l10n = AppLocalizations.of(context);
    final choices = {for (final p in parentChoices(projects, id)) p.id};
    Widget option(String? parentId, String name, {int depth = 0}) => ListTile(
      contentPadding: EdgeInsetsDirectional.only(start: 16 + 24.0 * depth),
      leading: Icon(
        parentId == null ? LucideIcons.circleSlash : LucideIcons.hash,
        color: switch (parentId) {
          final id? => switch (colorOfProject(projects, id)) {
            final color? => paletteText(context, color),
            null => null,
          },
          null => null,
        },
      ),
      title: Text(name),
      trailing: parentId == current ? const Icon(LucideIcons.check) : null,
      onTap: () =>
          Navigator.of(context).pop<({String? parentId})>((parentId: parentId)),
    );
    return SheetScaffold(
      title: l10n.projectParent,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          option(null, l10n.projectNoParent),
          for (final node in projectTree(projects))
            if (choices.contains(node.project.id))
              option(
                node.project.id,
                node.project.content!.name,
                depth: node.depth,
              ),
        ],
      ),
    );
  },
);
