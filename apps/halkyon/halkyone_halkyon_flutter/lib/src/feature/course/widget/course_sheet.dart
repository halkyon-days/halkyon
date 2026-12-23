import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_sheet.dart'
    show UpperCaseText;
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Makes a course's content, or edits [initial]'s: its title, secondary
/// title, description and colour (ADR 0079, D7, A5), its stages kept. Completes with the content once the person
/// saves, or with null when they close the sheet; closing it with changes
/// asks first.
Future<CourseContent?> showCourseSheet(
  BuildContext context, {
  CourseContent? initial,
}) => showAdaptiveSheet<CourseContent>(
  context,
  // Swiping would discard changes without asking.
  swipeable: false,
  builder: (context) => _CourseSheet(initial: initial),
);

class const _CourseSheet({required final CourseContent? initial})
    extends StatefulWidget {
  @override
  State<_CourseSheet> createState() => _CourseSheetState();
}

class _CourseSheetState() extends State<_CourseSheet> {
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _secondaryTitle = TextEditingController(
    text: widget.initial?.secondaryTitle,
  );
  late final _description = TextEditingController(
    text: widget.initial?.description.plainText.trim(),
  );

  /// Its colour's name: a new course's cobalt, as a new studyset's; one made
  /// before colours keeps none until one is picked.
  late String? _colorName = switch (widget.initial) {
    final initial? => initial.colorName,
    null => PaletteColor.cobalt.name,
  };

  @override
  void initState() {
    super.initState();
    // The Create or Save button follows the title.
    _title.addListener(() => setState(() {}));
    _secondaryTitle.addListener(() => setState(() {}));
    _description.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    _secondaryTitle.dispose();
    _description.dispose();
    super.dispose();
  }

  CourseContent get _content => CourseContent(
    title: _title.text.trim(),
    description: typedDescription(
      _description.text,
      before: widget.initial?.description,
    ),
    stages: widget.initial?.stages ?? const [],
    colorName: _colorName,
    secondaryTitle: switch (_secondaryTitle.text.trim()) {
      '' => null,
      final secondary => secondary,
    },
  );

  bool get _hasChanges => switch (widget.initial) {
    final initial? => _content != initial,
    null =>
      _title.text.trim().isNotEmpty ||
          _secondaryTitle.text.trim().isNotEmpty ||
          _description.text.trim().isNotEmpty,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final creating = widget.initial == null;
    return DiscardGuard<CourseContent>(
      changed: _hasChanges,
      child: SheetScaffold(
        title: creating
            ? l10n.courseSheetCreateTitle
            : l10n.courseSheetEditTitle,
        footer: FilledButton(
          onPressed: _title.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(_content),
          child: Text(creating ? l10n.courseSheetCreate : l10n.courseSheetSave),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            TextField(
              maxLength: TextLimits.title,
              buildCounter: nearLimitCounter,
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: requiredDecoration(
                context,
                InputDecoration(
                  labelText: l10n.courseTitleLabel,
                  border: const OutlineInputBorder(),
                ),
                missing: _title.text.trim().isEmpty,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              // A book's subtitle fits, as long as a title (the developer's,
              // 19 Dec 2026).
              maxLength: TextLimits.title,
              buildCounter: nearLimitCounter,
              controller: _secondaryTitle,
              // shown in capitals everywhere, so typed so, as a studyset's
              textCapitalization: TextCapitalization.characters,
              inputFormatters: const [UpperCaseText()],
              decoration: InputDecoration(
                labelText: l10n.courseSecondaryLabel,
                suffixIcon: FieldInfoButton(l10n.courseSecondaryHelper),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            DescriptionField(controller: _description),
            const SizedBox(height: 24),
            Text(
              l10n.courseColor,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            PaletteColorPicker(
              selected: PaletteColor.byName(_colorName) ?? PaletteColor.cobalt,
              onChanged: (color) => setState(() => _colorName = color.name),
            ),
          ],
        ),
      ),
    );
  }
}

/// A course's or a step's description as typed: the one it had [before]
/// while its text is the same, keeping what it was written with, and plain
/// text otherwise.
RichContent typedDescription(String text, {RichContent? before}) {
  final typed = text.trim();
  if (before != null && before.plainText.trim() == typed) {
    return before;
  }
  return typed.isEmpty ? RichContent.empty() : RichContent.plain(typed);
}

/// A description's field: a few lines of plain text.
class const DescriptionField({
  required final TextEditingController controller,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    minLines: 2,
    maxLines: 6,
    maxLength: TextLimits.message,
    buildCounter: nearLimitCounter,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(
      labelText: AppLocalizations.of(context).courseDescriptionLabel,
      alignLabelWithHint: true,
      border: const OutlineInputBorder(),
    ),
  );
}

/// Asks before a sheet with changes is closed, and closes it once the
/// person agrees.
class const DiscardGuard<T>({
  required final bool changed,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PopScope<T>(
    canPop: !changed,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) {
        return;
      }
      final l10n = AppLocalizations.of(context);
      final navigator = Navigator.of(context);
      if (await confirmDestructiveAction(
        context,
        title: l10n.courseDiscardTitle,
        message: l10n.courseDiscardMessage,
        confirmLabel: l10n.courseDiscardConfirm,
      )) {
        navigator.pop();
      }
    },
    child: child,
  );
}
