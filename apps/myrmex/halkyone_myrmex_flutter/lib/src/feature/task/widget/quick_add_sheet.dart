import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note_fields.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/widget/menu_entry.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/widget/attachments.dart';
import 'package:halkyone_myrmex_flutter/src/feature/label/model/label.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/widget/location_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_icon.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/quick_add_parser.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/date_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_pickers.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_reveal.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/title_tokens.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Quick add (ADR 0033, D8): a task's title, and buttons for its date,
/// priority, labels and project, and a description where asked for. It
/// goes into [projectId] (the Inbox where none is given), [sectionId] and
/// under [parentId] where given, dated [day] where given (at [time], minutes
/// after midnight, for [duration] where given: a slot of the 3-day grid,
/// D17), last among its siblings, or at [spot] where the add button was
/// dropped (D16), each next one below the one before. It stays for the next
/// task; going back, or a tap beside it, closes it.
///
/// On a phone a small bar docked just above the keyboard, as Todoist's,
/// the list still in view above it ([QuickAddBar]; the developer's review,
/// 3 Nov 2026); where sheets are dialogs (the desktop, expanded windows),
/// the same bar in a dialog. Its description opens from its + or the down
/// arrow (D15). What the title says is read as it is typed
/// (`parseQuickAdd`): `#project`, `@label`, `{deadline}`, `!!1`, `p1`,
/// `!30m` (as many as typed), `!1pm`, dates, times, durations and
/// recurrences in the app's language and English, each highlighted and
/// shown on its button; a tap on one, or Backspace right after it, keeps
/// that one as text (D29), and a button's pick takes its token out of the
/// title. As `#`, `@` or `+` is typed, the projects, labels or recent places
/// it may mean are offered below the title, one tapped completing it; below
/// a `+`'s, the way into the location picker with what was typed (D32).
Future<void> showQuickAdd(
  BuildContext context, {
  String? projectId,
  String? sectionId,
  String? parentId,
  Day? day,
  int? time,
  Duration? duration,
  DropSpot? spot,
}) {
  final bar = _QuickAdd(
    projectId: projectId ?? context.read<MyrmexCubit>().state.inboxId,
    sectionId: sectionId,
    parentId: parentId,
    date: switch (day) {
      final day? => TaskDate(day, time: time, duration: duration),
      null => null,
    },
    spot: spot,
    // Quick add stands over the tabs' navigator, so it opens a task added
    // through the pane of the screen it was opened from (D41).
    pane: TaskPane.maybeOf(context),
  );
  final reveal = TaskRevealScope.read(context);
  return _shown(context, bar).whenComplete(() => reveal?.closed());
}

Future<void> _shown(BuildContext context, Widget bar) {
  if (sheetShowsAsDialog(context)) {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: bar,
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    // A swipe of the sheet's own would close it without asking its
    // PopScope (Flutter issue 152120): the bar's swipe asks first.
    enableDrag: false,
    backgroundColor: Colors.transparent,
    elevation: 0,
    // Lighter than a sheet's: the list stays in view behind it.
    barrierColor: Colors.black26,
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(
        8,
        0,
        8,
        MediaQuery.viewInsetsOf(context).bottom + 8,
      ),
      child: _SwipedDown(
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainerHigh,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: bar,
        ),
      ),
    ),
  );
}

/// [child], closed by a swipe down as a sheet is, through its route's
/// PopScope, so that quick add asks before discarding what was typed (the
/// developer's, 1 Dec 2026).
class const _SwipedDown({required final Widget child}) extends StatefulWidget {
  @override
  State<_SwipedDown> createState() => _SwipedDownState();
}

class _SwipedDownState() extends State<_SwipedDown> {
  var _dragged = 0.0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onVerticalDragStart: (_) => _dragged = 0,
    onVerticalDragUpdate: (details) => _dragged += details.delta.dy,
    onVerticalDragEnd: (details) {
      if (_dragged > 48 || (details.primaryVelocity ?? 0) > 700) {
        Navigator.of(context).maybePop();
      }
    },
    child: widget.child,
  );
}

/// Quick add's bar, for tests to find.
typedef QuickAddBar = _QuickAdd;

/// The key of quick add's title field.
const quickAddTitleKey = ValueKey('quick-add-title');

/// The key of the projects or labels suggested as `#` or `@` is typed.
const quickAddSuggestionsKey = ValueKey('quick-add-suggestions');

class const _QuickAdd({
  required final String? projectId,
  required final String? sectionId,
  required final String? parentId,
  required final TaskDate? date,
  required final DropSpot? spot,
  final TaskPaneController? pane,
}) extends StatefulWidget {
  @override
  State<_QuickAdd> createState() => _QuickAddState();
}

class _QuickAddState() extends State<_QuickAdd> {
  final _title = TitleController();
  RichContent? _description;

  /// The files picked from the + menu, attached to the task once it is
  /// added (decided 17 Nov 2026, as Todoist's).
  var _files = <PickedAttachment>[];
  var _sent = 0;
  final _focus = FocusNode();
  final _descriptionFocus = FocusNode();
  late TaskDate? _date = widget.date;
  var _priority = Priority.none;
  late String? _projectId = widget.projectId;
  late String? _sectionId = widget.sectionId;
  var _labelIds = <String>[];
  var _locations = <TaskLocation>[];
  Day? _deadline;
  var _describing = false;

  /// Where the `#`, `@` or `+` stands whose suggestions Escape closed: they
  /// stay closed until another one is typed.
  int? _dismissedAt;

  /// The title said aloud (D29), from the last button while the title is
  /// empty.
  late final _dictation = Dictation(
    MyrmexDependencies.of(context).speech,
    _title,
  );

  /// The task added last, which quick add names with Open from medium
  /// windows on (the developer's, 16 Nov 2026), for [_addedTimer]'s six
  /// seconds, as long as an Undo stays.
  String? _added;
  Timer? _addedTimer;

  /// Closes quick add and opens the task added last.
  void _openAdded() {
    final (id, pane) = (_added, widget.pane);
    if (id == null || pane == null) {
      return;
    }
    Navigator.of(context).pop();
    pane.open(id);
  }

  /// Where the add button was dropped, moving on below each task added.
  late DropSpot? _spot = widget.spot;

  @override
  void initState() {
    super.initState();
    _title.addListener(_changed);
  }

  @override
  void dispose() {
    _addedTimer?.cancel();
    _dictation.dispose();
    _title
      ..removeListener(_changed)
      ..dispose();
    _focus.dispose();
    _descriptionFocus.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  /// What the title says now.
  ParsedTask _parse() => parseTitle(
    context,
    context.read<MyrmexCubit>().state,
    _title.text,
    kept: _title.kept,
  );

  /// The places of [parsed]'s `+` tokens beside those picked.
  List<TaskLocation> _placesOf(ParsedTask parsed, MyrmexState state) {
    final recent = {for (final place in recentsOf(state)) place.key: place};
    return [
      ..._locations,
      for (final id in parsed.locationIds)
        if (recent[id] case final place?
            when !_locations.any((other) => other.key == id))
          place,
    ];
  }

  /// The `#`, `@` or `+` being typed just before the cursor: the symbol,
  /// where it is, and what follows it; none where it stands inside a word,
  /// or for a `+` that names a place already, or a sum's that a space
  /// follows.
  ({String symbol, int start, String typed})? _typing() {
    final selection = _title.selection;
    if (!selection.isValid || !selection.isCollapsed) {
      return null;
    }
    final text = _title.text;
    final at = selection.baseOffset;
    for (var i = at - 1; i >= 0 && at - i <= 40; i--) {
      final char = text[i];
      if (char == '#' || char == '@' || char == '+') {
        if (i > 0 && text[i - 1].trim().isNotEmpty) {
          return null;
        }
        final typed = text.substring(i + 1, at);
        if (char == '+' &&
            (typed.startsWith(' ') ||
                _parse().tokens.any(
                  (token) =>
                      token.kind == QuickAddKind.location && token.start == i,
                ))) {
          return null;
        }
        return (symbol: char, start: i, typed: typed);
      }
    }
    return null;
  }

  /// The projects or labels whose name, or a word of it, starts with what
  /// follows the `#` or `@` being typed, every one, the list scrolling
  /// (the developer's, 16 Nov 2026; five at most before); none once it
  /// names one whole.
  List<NamedId> _suggestions(AppLocalizations l10n, MyrmexState state) {
    final typing = _typing();
    if (typing == null) {
      return const [];
    }
    final typed = typing.typed.toLowerCase();
    final named = switch (typing.symbol) {
      '#' => titleProjects(l10n, state),
      '@' => titleLabels(state),
      _ => titlePlaces(state),
    };
    if (named.any((item) => item.name.toLowerCase() == typed)) {
      return const [];
    }
    final seen = <String>{};
    return [
      for (final item in named)
        if ((item.name.toLowerCase().startsWith(typed) ||
                item.name
                    .toLowerCase()
                    .split(' ')
                    .any((word) => word.startsWith(typed))) &&
            seen.add(item.id))
          item,
    ];
  }

  /// Completes the `#` or `@` being typed with [item]'s name.
  void _complete(NamedId item) {
    final typing = _typing();
    if (typing == null) {
      return;
    }
    final completed = '${typing.symbol}${item.name} ';
    final end = typing.start + 1 + typing.typed.length;
    final text = _title.text.replaceRange(typing.start, end, completed);
    _title.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(
        offset: typing.start + completed.length,
      ),
    );
    _focus.requestFocus();
  }

  /// Opens the location picker on what follows the `+` being typed, which
  /// leaves the title as a place comes back.
  Future<void> _searchPlace() async {
    final typing = _typing();
    final added = await showLocationPicker(context, query: typing?.typed);
    if (!mounted) {
      return;
    }
    if (added != null) {
      if (typing != null) {
        final end = typing.start + 1 + typing.typed.length;
        final text = _title.text
            .replaceRange(typing.start, end, '')
            .trimRight();
        _title.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      }
      setState(() => _locations = withLocation(_locations, added));
    }
    _focus.requestFocus();
  }

  /// The + menu's Location, and the pin's tap: the picker, or with places
  /// chosen already the list of them.
  Future<void> _pickLocations(List<TaskLocation> shown) async {
    if (shown.isEmpty) {
      final added = await showLocationPicker(context);
      if (mounted && added != null) {
        setState(() => _locations = [added]);
      }
      return;
    }
    final kept = await editLocations(context, shown);
    if (mounted && kept != null) {
      _dropTokens(const {QuickAddKind.location});
      setState(() => _locations = kept);
    }
  }

  /// Takes the tokens of [kinds] out of the title, a chip having been
  /// picked for them.
  void _dropTokens(Set<QuickAddKind> kinds) {
    final tokens = _parse().tokens.where((token) => kinds.contains(token.kind));
    var text = _title.text;
    for (final token in tokens.toList().reversed) {
      text = text.replaceRange(token.start, token.end, '');
    }
    text = text.replaceAll(RegExp('  +'), ' ').trim();
    if (text != _title.text) {
      _title.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  void _describe() {
    setState(() => _describing = true);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _descriptionFocus.requestFocus(),
    );
  }

  /// Has the lists bring the task [id] into view, above the bar where it
  /// is a sheet (the developer's review, 10 Nov 2026).
  void _revealAdded(String id) {
    final reveal = TaskRevealScope.read(context);
    final box = context.findRenderObject();
    if (reveal == null || box is! RenderBox) {
      return;
    }
    final dialog = sheetShowsAsDialog(context);
    reveal.added(
      id,
      barTop: dialog ? null : box.localToGlobal(Offset.zero).dy,
      height: MediaQuery.sizeOf(context).height,
    );
  }

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context);
    final parsed = _parse();
    final title = parsed.title;
    final projectId = parsed.projectId ?? _projectId;
    if (title.isEmpty || projectId == null) {
      return;
    }
    final sectionId = parsed.projectId == null || parsed.projectId == _projectId
        ? _sectionId
        : null;
    final myrmex = PersonScope.of<MyrmexPerson>(context);
    final state = context.read<MyrmexCubit>().state;
    final siblings = state.tasks.where(
      (task) =>
          task.content.projectId == projectId &&
          task.content.sectionId == sectionId &&
          task.content.parentId == widget.parentId,
    );
    final last = siblings.fold<double>(
      0,
      (position, task) =>
          task.content.position > position ? task.content.position : position,
    );
    final lastLabel = state.labels.fold<double>(
      0,
      (position, label) => switch (label.content?.position) {
        final at? when at > position => at,
        _ => position,
      },
    );
    // At the drop's place while the task stays where it was dropped.
    final spot = _spot;
    final position =
        spot != null &&
            sectionId == spot.sectionId &&
            projectId == widget.projectId
        ? spot.position
        : siblings.isEmpty
        ? 0.0
        : last + 1;
    final String id;
    try {
      final made = <String>[
        for (final (index, name) in parsed.newLabels.indexed)
          await myrmex.labels.add(
            LabelContent(name: name, position: lastLabel + 1 + index),
          ),
      ];
      id = await myrmex.tasks.add(
        TaskContent(
          title: title,
          projectId: projectId,
          sectionId: sectionId,
          parentId: widget.parentId,
          description: switch (_description) {
            final note? => withLinks(note),
            null => null,
          },
          position: position,
          date: parsed.date ?? _date,
          deadline: parsed.deadline ?? _deadline,
          priority: parsed.priority ?? _priority,
          labelIds: {..._labelIds, ...parsed.labelIds, ...made}.toList(),
          reminders: parsed.reminders,
          reminderTimes: parsed.reminderTimes,
          locations: _placesOf(parsed, state),
        ),
      );
    } on KeysMissing {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.keysMissing)));
      }
      return;
    } on ViewOnly {
      // Added into a project the person only views (ADR 0052, D12).
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.projectViewOnly)));
      }
      return;
    }
    if (!mounted) {
      return;
    }
    _revealAdded(id);
    // Its files go with it, the bar ready for the next one meanwhile;
    // what couldn't be attached is said, as from its sheet.
    if (_files.isNotEmpty) {
      unawaited(attachFiles(context, _files, taskId: id));
    }
    // Ready for the next one, in the same place and on the same day.
    await _dictation.stop();
    _title.clear();
    setState(() {
      _description = null;
      _added = id;
      _files = [];
      _sent++;
      _priority = Priority.none;
      _labelIds = [];
      _locations = [];
      _deadline = null;
      _title.kept = const [];
      if (spot != null) {
        _spot = DropSpot(
          sectionId: spot.sectionId,
          parentId: spot.parentId,
          after: position,
          before: spot.before,
        );
      }
    });
    _addedTimer?.cancel();
    _addedTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) {
        setState(() => _added = null);
      }
    });
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final today = Day.of(clock.now());
    final parsed = _parse();
    _title
      ..tokens = parsed.tokens
      ..tokensText = _title.text;
    _title.highlight = theme.colorScheme.primaryContainer;
    _title.onHighlight = theme.colorScheme.onPrimaryContainer;
    final date = parsed.date ?? _date;
    final priority = parsed.priority ?? _priority;
    final deadline = parsed.deadline ?? _deadline;
    final labelIds = {..._labelIds, ...parsed.labelIds};
    final labelCount = labelIds.length + parsed.newLabels.length;
    final places = _placesOf(parsed, state);
    final projectId = parsed.projectId ?? _projectId;
    final project = switch (projectId) {
      final id? => state.projectOf(id),
      null => null,
    };
    final typing = _title.text.trim().isNotEmpty;
    final symbol = _typing();
    final dismissed = symbol != null && symbol.start == _dismissedAt;
    final suggestions = dismissed
        ? const <NamedId>[]
        : _suggestions(l10n, state);
    final placing = switch (symbol) {
      _ when dismissed => null,
      (symbol: '+', :final typed, start: _) => typed.trim(),
      _ => null,
    };
    final suggesting = suggestions.isNotEmpty || placing != null;
    final scheme = theme.colorScheme;
    const borderless = InputDecoration(
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      filled: false,
      isDense: true,
      contentPadding: EdgeInsets.symmetric(vertical: 8),
    );
    return PopScope(
      // Asked each time, as the description changes without a build.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) {
          return;
        }
        final navigator = Navigator.of(context);
        if (!_holdsSomething ||
            await confirmDestructiveAction(
              context,
              title: l10n.quickAddDiscardTitle,
              message: l10n.quickAddDiscardMessage,
              confirmLabel: l10n.quickAddDiscard,
            )) {
          navigator.pop();
        }
      },
      child: Semantics(
        label: widget.parentId == null ? l10n.taskAddTitle : l10n.subTaskAdd,
        container: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 32,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // The down arrow opens the description, as Todoist's; Escape
              // closes the suggestions first, then quick add, discarding
              // what was typed without asking (the developer's review,
              // 9 Nov 2026), as a swipe or a tap beside it asks.
              CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.arrowDown):
                      _describe,
                  const SingleActivator(LogicalKeyboardKey.escape): () {
                    if (suggesting) {
                      setState(() => _dismissedAt = symbol!.start);
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                },
                child: TextField(
                  key: quickAddTitleKey,
                  controller: _title,
                  focusNode: _focus,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.sentences,
                  style: theme.textTheme.titleLarge,
                  // No hint under it on keeping words as text (the
                  // developer's, 16 Nov 2026).
                  decoration: borderless.copyWith(hintText: l10n.taskTitleHint),
                  inputFormatters: [_title.backspaceKeeps],
                  onTap: _title.keepTapped,
                  onSubmitted: (_) => _add(),
                ),
              ),
              if (suggesting)
                Material(
                  key: quickAddSuggestionsKey,
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  // About five rows, the rest scrolled to.
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: Scrollbar(
                      child: ListView(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        children: [
                          for (final item in suggestions)
                            ListTile(
                              dense: true,
                              leading: Icon(switch (_typing()?.symbol) {
                                '@' => LucideIcons.tag,
                                '+' => LucideIcons.mapPin,
                                _ when item.id == state.inboxId =>
                                  LucideIcons.inbox,
                                _ => LucideIcons.hash,
                              }),
                              title: Text(item.name),
                              onTap: () => _complete(item),
                            ),
                          if (placing != null)
                            ListTile(
                              dense: true,
                              leading: const Icon(LucideIcons.search),
                              title: Text(
                                placing.isEmpty
                                    ? l10n.locationSearchAny
                                    : l10n.locationSearchFor(placing),
                              ),
                              onTap: () => unawaited(_searchPlace()),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_describing)
                NoteComposer(
                  key: ValueKey(_sent),
                  initial: _description,
                  focusNode: _descriptionFocus,
                  hint: l10n.taskDescriptionHint,
                  maxLines: 4,
                  onChanged: (note) => _description = note,
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 8,
                        children: [
                          _more(context, deadline: deadline, places: places),
                          // Each file picked, taken off by a tap.
                          for (final (index, file) in _files.indexed)
                            QuickAddButton(
                              icon: LucideIcons.paperclip,
                              tooltip: l10n.quickAddAttachmentRemove(file.name),
                              label: file.name,
                              onPressed: () => setState(
                                () => _files = [..._files]..removeAt(index),
                              ),
                            ),
                          QuickAddButton(
                            icon: date?.repeat == null
                                ? LucideIcons.calendar
                                : LucideIcons.repeat,
                            tooltip: l10n.dateTitle,
                            color: switch (date) {
                              final date? => dateColor(
                                context,
                                date.day,
                                today,
                              ),
                              null => null,
                            },
                            label: switch (date) {
                              final date? => dateText(context, date, today),
                              null => null,
                            },
                            onPressed: () async {
                              if (await pickTaskDate(context, current: date)
                                  case (:final date)) {
                                _dropTokens(const {
                                  QuickAddKind.date,
                                  QuickAddKind.time,
                                  QuickAddKind.repeat,
                                  QuickAddKind.duration,
                                  QuickAddKind.reminder,
                                });
                                setState(() => _date = date);
                              }
                            },
                          ),
                          if (deadline != null)
                            QuickAddButton(
                              icon: LucideIcons.target,
                              tooltip: l10n.deadlineTitle,
                              label: l10n.deadlineOn(
                                dayText(context, deadline, today),
                              ),
                              onPressed: () => _pickDeadline(deadline),
                            ),
                          QuickAddButton(
                            icon: LucideIcons.flag,
                            tooltip: l10n.priorityTitle,
                            color: priorityColor(context, priority),
                            label: priority == Priority.none
                                ? null
                                : priorityText(l10n, priority),
                            onPressed: () async {
                              if (await pickPriority(context, priority)
                                  case final picked?) {
                                _dropTokens(const {QuickAddKind.priority});
                                setState(() => _priority = picked);
                              }
                            },
                          ),
                          QuickAddButton(
                            icon: LucideIcons.tag,
                            tooltip: l10n.labelsTitle,
                            label: labelCount == 0
                                ? null
                                : l10n.labelsCount(labelCount),
                            onPressed: () async {
                              if (await pickLabels(context, [...labelIds])
                                  case final labels?) {
                                _dropTokens(const {QuickAddKind.label});
                                setState(() => _labelIds = labels);
                              }
                            },
                          ),
                          if (places.isNotEmpty)
                            QuickAddButton(
                              icon: LucideIcons.mapPin,
                              tooltip: l10n.locationTitle,
                              label: locationsText(places),
                              onPressed: () =>
                                  unawaited(_pickLocations(places)),
                            ),
                          if (widget.parentId == null)
                            QuickAddButton(
                              icon: projectIconOf(project),
                              tooltip: l10n.projectPickTitle,
                              // In the project's colour, as Browse lists it.
                              color: switch (project) {
                                final project? when !project.inbox =>
                                  switch (state.colorOf(project.id)) {
                                    final color? => paletteText(context, color),
                                    null => null,
                                  },
                                _ => null,
                              },
                              label: switch (project) {
                                final project? when !project.inbox =>
                                  project.content!.name,
                                _ => l10n.shellTabInbox,
                              },
                              onPressed: () async {
                                if (await pickProject(context, projectId)
                                    case final id?) {
                                  _dropTokens(const {QuickAddKind.project});
                                  setState(() {
                                    if (id != _projectId) {
                                      _sectionId = null;
                                    }
                                    _projectId = id;
                                  });
                                }
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ListenableBuilder(
                    listenable: _dictation,
                    builder: (context, _) => _speakOrSend(
                      context,
                      canSend: typing && parsed.title.isNotEmpty,
                    ),
                  ),
                ],
              ),
              // On a phone the list above shows it instead.
              if (_added != null &&
                  widget.pane != null &&
                  context.windowSize.isAtLeastMedium)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.circleCheck,
                        size: 18,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.taskAdded,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      TextButton(
                        onPressed: _openAdded,
                        child: Text(l10n.taskAddedOpen),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Whether anything was typed or picked that closing would lose.
  bool get _holdsSomething =>
      _title.text.trim().isNotEmpty ||
      _files.isNotEmpty ||
      !(_description?.isBlank ?? true);

  /// The last button (D29), as Todoist's and Learn's assistant field: while
  /// the title is empty the microphone, where the device recognises
  /// speech, dictating where the cursor stands and listening again after
  /// each pause until stopped; once there is text, or where nothing
  /// listens, the send button.
  Widget _speakOrSend(BuildContext context, {required bool canSend}) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    if (_dictation.listening) {
      return IconButton.filled(
        tooltip: l10n.quickAddStopListening,
        style: IconButton.styleFrom(
          backgroundColor: scheme.primaryContainer,
          foregroundColor: scheme.onPrimaryContainer,
        ),
        icon: const Icon(LucideIcons.square),
        onPressed: () => unawaited(_dictation.stop()),
      );
    }
    if (_title.text.trim().isNotEmpty || !_dictation.supported) {
      return IconButton.filled(
        style: filledIconButtonStyle(context),
        tooltip: l10n.taskAdd,
        icon: const Icon(LucideIcons.arrowUp),
        onPressed: canSend ? _add : null,
      );
    }
    return IconButton.filled(
      style: filledIconButtonStyle(context),
      tooltip: l10n.quickAddSpeak,
      icon: const Icon(LucideIcons.mic),
      onPressed: () => unawaited(_listen()),
    );
  }

  Future<void> _listen() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final words = HalkyonAppLocalizations.of(context);
    final problem = switch (await _dictation.start(
      language: Localizations.localeOf(context).toLanguageTag(),
      // Shown by the voice input app, where it shows a prompt (Enhydra's ADR 0038, D18).
      prompt: l10n.taskTitleHint,
    )) {
      // Listening in line, or the voice input app has listened.
      SpeechStart.listening || SpeechStart.finished => null,
      // A phone without Google's services has no recogniser installed.
      SpeechStart.noRecognizer => words.speechNoRecognizer,
      SpeechStart.unavailable => l10n.quickAddSpeechUnavailable,
    };
    if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  Future<void> _pickDeadline(Day? current) async {
    if (await pickDeadline(context, current: current) case (:final day)) {
      _dropTokens(const {QuickAddKind.deadline});
      setState(() => _deadline = day);
    }
  }

  /// Picks files to attach to the task once it is added.
  Future<void> _pickFiles() async {
    final files = await pickAttachments(context);
    if (files.isNotEmpty && mounted) {
      setState(() => _files = [..._files, ...files]);
    }
  }

  /// The + holding what quick add doesn't show at first: the description,
  /// the deadline, a location, files.
  Widget _more(
    BuildContext context, {
    required Day? deadline,
    required List<TaskLocation> places,
  }) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<VoidCallback>(
      tooltip: l10n.quickAddMore,
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        if (!_describing)
          PopupMenuItem(
            value: _describe,
            child: MenuEntry(LucideIcons.text, l10n.taskDescription),
          ),
        if (deadline == null)
          PopupMenuItem(
            value: () => _pickDeadline(null),
            child: MenuEntry(LucideIcons.target, l10n.deadlineTitle),
          ),
        PopupMenuItem(
          value: () => unawaited(_pickLocations(places)),
          child: MenuEntry(LucideIcons.mapPin, l10n.locationTitle),
        ),
        PopupMenuItem(
          value: () => unawaited(_pickFiles()),
          child: MenuEntry(LucideIcons.paperclip, l10n.quickAddAttachment),
        ),
      ],
      icon: const Icon(LucideIcons.plus),
      style: IconButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

/// One of quick add's boxed buttons (the developer's review, 3 Nov 2026,
/// as Todoist's): its [icon] alone while nothing is set, named by
/// [tooltip]; with what is set as its [label] beside it.
class const QuickAddButton({
  required final IconData icon,
  required final String tooltip,
  required final VoidCallback onPressed,
  final String? label,
  final Color? color,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shown = color ?? scheme.onSurfaceVariant;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20, color: shown),
                if (label case final label?) ...[
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: color,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
