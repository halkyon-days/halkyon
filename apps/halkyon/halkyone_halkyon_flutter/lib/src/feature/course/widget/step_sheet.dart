import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_core/feature/course/data/book_chapters.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/course_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/step_names.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_picker.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What a step's sheet settled on: what the step is, and the steps it
/// comes after.
typedef StepChoice = ({StepSubject subject, Set<String> needs});

/// Adds a step to [course], or edits [step] (ADR 0079, D3): a studyset, or
/// a chapter of it, with its topics or without; or a step of the person's
/// own, [own] at first, with a date if it has one; and the steps of the
/// course it comes after, those that would make it come after itself left
/// out. Completes with the choice once the person adds or saves, or with
/// null when they close the sheet; closing it with changes asks first.
Future<StepChoice?> showStepSheet(
  BuildContext context, {
  required Course course,
  required Map<String, Studyset> studysets,
  CourseStep? step,
  bool own = false,

  /// The steps a new one needs at first: the one it is added after.
  Set<String> needs = const {},

  /// The stage a new one goes into, whose steps it may need (ADR 0079, A4).
  String? stage,
}) {
  final person = PersonDependencies.of(context);
  return showAdaptiveSheet<StepChoice>(
    context,
    swipeable: false,
    builder: (context) => _StepSheet(
      course: course,
      studysets: studysets,
      step: step,
      own: own,
      needs: needs,
      stage: stage,
      chapters: BookChapters(person.studysets, person.cards, person.tags),
    ),
  );
}

class const _StepSheet({
  required final Course course,
  required final Map<String, Studyset> studysets,
  required final CourseStep? step,
  required final bool own,
  required final Set<String> needs,
  required final String? stage,
  required final BookChapters chapters,
}) extends StatefulWidget {
  @override
  State<_StepSheet> createState() => _StepSheetState();
}

class _StepSheetState() extends State<_StepSheet> {
  late final StepSubject? _before = widget.step?.content.subject;
  late var _own = switch (_before) {
    OwnSubject() => true,
    StudysetSubject() => false,
    null => widget.own,
  };

  // a studyset's step
  late String? _studysetId = switch (_before) {
    StudysetSubject(:final studysetId) => studysetId,
    _ => null,
  };
  late TagRef? _tag = switch (_before) {
    StudysetSubject(:final tag) => tag,
    _ => null,
  };
  late var _topics = switch (_before) {
    StudysetSubject(:final topics) => topics,
    _ => true,
  };

  /// The chapters of the studyset chosen, while there is one.
  Future<List<Tag>>? _chapters;

  // a step of the person's own
  late final _title = TextEditingController(
    text: switch (_before) {
      OwnSubject(:final title) => title,
      _ => null,
    },
  );
  late final _description = TextEditingController(
    text: switch (_before) {
      OwnSubject(:final description) => description.plainText.trim(),
      _ => null,
    },
  );
  late DateTime? _date = switch (_before) {
    OwnSubject(:final date) => date,
    _ => null,
  };

  late final Set<String> _needs = {
    ...?widget.step?.content.needs,
    if (widget.step == null) ...widget.needs,
  };

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() {}));
    _description.addListener(() => setState(() {}));
    if (_studysetId case final id?) {
      _chapters = widget.chapters.of(id);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  /// What the step is as the sheet holds it; null while it lacks what it
  /// needs: a studyset, or a title.
  StepSubject? get _subject {
    if (_own) {
      final title = _title.text.trim();
      return title.isEmpty
          ? null
          : OwnSubject(
              title: title,
              description: typedDescription(
                _description.text,
                before: switch (_before) {
                  OwnSubject(:final description) => description,
                  _ => null,
                },
              ),
              date: _date,
            );
    }
    return switch (_studysetId) {
      final id? => StudysetSubject(studysetId: id, tag: _tag, topics: _topics),
      null => null,
    };
  }

  bool get _hasChanges => switch (widget.step) {
    final step? =>
      _subject != step.content.subject || !_sameNeeds(step.content.needs),
    null =>
      _studysetId != null ||
          _title.text.trim().isNotEmpty ||
          _description.text.trim().isNotEmpty ||
          _date != null ||
          _needs.isNotEmpty,
  };

  bool _sameNeeds(Set<String> needs) =>
      needs.length == _needs.length && needs.containsAll(_needs);

  Future<void> _chooseStudyset() async {
    final l10n = AppLocalizations.of(context);
    if (await pickStudyset(context, title: l10n.stepSheetStudysetChoose)
        case final id? when id != _studysetId) {
      setState(() {
        _studysetId = id;
        _tag = null;
        _chapters = widget.chapters.of(id);
      });
    }
  }

  Future<void> _chooseDate() async {
    final now = DateUtils.dateOnly(clock.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final adding = widget.step == null;
    final subject = _subject;
    final mayNeed = switch (widget.step) {
      final step? => widget.course.mayNeed(step.id),
      null => [
        for (final (:stage, :steps) in widget.course.stages)
          if (stage.id == widget.stage) ...steps,
      ],
    };
    return DiscardGuard<StepChoice>(
      changed: _hasChanges,
      child: SheetScaffold(
        title: adding ? l10n.courseAddStep : l10n.courseStepEdit,
        heightFactor: 0.85,
        footer: FilledButton(
          onPressed: subject == null
              ? null
              : () => Navigator.of(
                  context,
                ).pop<StepChoice>((subject: subject, needs: {..._needs})),
          child: Text(adding ? l10n.stepSheetAdd : l10n.courseSheetSave),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  icon: const Icon(LucideIcons.libraryBig),
                  label: Text(l10n.stepSheetKindStudyset),
                ),
                ButtonSegment(
                  value: true,
                  icon: const Icon(LucideIcons.flag),
                  label: Text(l10n.stepSheetKindOwn),
                ),
              ],
              selected: {_own},
              onSelectionChanged: (selected) =>
                  setState(() => _own = selected.single),
            ),
            const SizedBox(height: 16),
            if (_own) ..._ownFields(l10n) else ..._studysetFields(l10n),
            if (mayNeed.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(l10n.stepSheetNeeds, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final other in mayNeed)
                    FilterChip(
                      label: Text(stepName(other, widget.studysets, l10n)),
                      selected: _needs.contains(other.id),
                      onSelected: (selected) => setState(
                        () => selected
                            ? _needs.add(other.id)
                            : _needs.remove(other.id),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  List<Widget> _studysetFields(AppLocalizations l10n) => [
    ChevronField(
      label: l10n.stepSheetStudyset,
      value: switch (_studysetId) {
        final id? =>
          widget.studysets[id]?.content.title ?? l10n.courseStudysetGone,
        null => null,
      },
      placeholder: l10n.stepSheetStudysetChoose,
      onTap: _chooseStudyset,
    ),
    if (_chapters case final chapters?) ...[
      const SizedBox(height: 16),
      FutureBuilder(
        future: chapters,
        builder: (context, snapshot) {
          final found = snapshot.data ?? const <Tag>[];
          // The chapter it has stays a choice, renamed or gone.
          final options = [
            for (final tag in found) tag.ref,
            if (_tag case final tag? when !found.any((t) => t.id == tag.id))
              tag,
          ];
          return DropdownButtonFormField<String?>(
            key: ValueKey((_studysetId, options.length)),
            initialValue: _tag?.id,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.stepSheetChapter,
              border: const OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem(child: Text(l10n.stepSheetWholeStudyset)),
              for (final tag in options)
                DropdownMenuItem(
                  value: tag.id,
                  child: CutText(tag.name),
                ),
            ],
            onChanged: (id) => setState(
              () => _tag = options.where((tag) => tag.id == id).firstOrNull,
            ),
          );
        },
      ),
      const SizedBox(height: 8),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.stepSheetTopics),
        value: _topics,
        onChanged: (topics) => setState(() => _topics = topics),
      ),
    ],
  ];

  List<Widget> _ownFields(AppLocalizations l10n) => [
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
    DescriptionField(controller: _description),
    const SizedBox(height: 16),
    Row(
      children: [
        Expanded(
          child: ChevronField(
            label: l10n.stepSheetDate,
            value: switch (_date) {
              final date? => MaterialLocalizations.of(
                context,
              ).formatMediumDate(date),
              null => null,
            },
            placeholder: l10n.stepSheetDateAdd,
            onTap: _chooseDate,
          ),
        ),
        if (_date != null)
          IconButton(
            tooltip: l10n.stepSheetDateClear,
            icon: const Icon(LucideIcons.x),
            onPressed: () => setState(() => _date = null),
          ),
      ],
    ),
  ];
}
