import 'dart:async';

import 'package:flutter/services.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/practice_item.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/scenario_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/rich_text_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a practice environment's name, size and cloud-init (ADR 0082,
/// D4), [initial]'s to edit one; null where the sheet closed without.
Future<EnvironmentContent?> askForEnvironment(
  BuildContext context, {
  EnvironmentContent? initial,
}) => showAdaptiveSheet<EnvironmentContent>(
  context,
  builder: (context) => _EnvironmentSheet(initial: initial),
);

/// What a scenario's sheet gives: its environment and its content.
typedef ScenarioChoice = ({String environmentId, ScenarioContent content});

/// Asks for a scenario in one of [environments] (ADR 0082, D4), [initial]'s
/// in [environmentId] to edit one; null where the sheet closed without. Its
/// task and solution are written on a screen of their own, as a studyset's
/// description is.
Future<ScenarioChoice?> askForScenario(
  BuildContext context, {
  required List<PracticeEnvironment> environments,
  String? studysetId,
  ScenarioContent? initial,
  String? environmentId,
}) => showAdaptiveSheet<ScenarioChoice>(
  context,
  // a field opens a screen of its own: a swipe would close the sheet with
  // what was written
  swipeable: false,
  builder: (context) => _ScenarioSheet(
    environments: environments,
    studysetId: studysetId,
    initial: initial,
    environmentId: environmentId,
  ),
);

/// A field for a script or cloud-init: code, in the code font, unchecked.
class const _CodeField({
  required final TextEditingController controller,
  required final String label,
  required final String helper,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    minLines: 3,
    maxLines: 12,
    maxLength: TextLimits.code,
    buildCounter: nearLimitCounter,
    keyboardType: TextInputType.multiline,
    textDirection: TextDirection.ltr,
    autocorrect: false,
    enableSuggestions: false,
    smartDashesType: SmartDashesType.disabled,
    smartQuotesType: SmartQuotesType.disabled,
    spellCheckConfiguration: const SpellCheckConfiguration.disabled(),
    style: const TextStyle(fontFamily: appMonoFontFamily, fontSize: 13),
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      alignLabelWithHint: true,
    ),
  );
}

class const _EnvironmentSheet({final EnvironmentContent? initial})
    extends StatefulWidget {
  @override
  State<_EnvironmentSheet> createState() => _EnvironmentSheetState();
}

class _EnvironmentSheetState() extends State<_EnvironmentSheet> {
  late final _start = widget.initial ?? const EnvironmentContent(title: '');
  late final _title = TextEditingController(text: _start.title);
  late final _release = TextEditingController(text: _start.release);
  late final _cpus = TextEditingController(text: '${_start.cpus}');
  late final _memory = TextEditingController(text: '${_start.memoryMb}');
  late final _disk = TextEditingController(text: '${_start.diskGb}');
  late final _cloudInit = TextEditingController(text: _start.cloudInit);
  late bool _freshVm = _start.freshVm;

  @override
  void dispose() {
    for (final field in [_title, _release, _cpus, _memory, _disk, _cloudInit]) {
      field.dispose();
    }
    super.dispose();
  }

  int? _number(TextEditingController field) =>
      switch (int.tryParse(field.text.trim())) {
        final n? when n > 0 => n,
        _ => null,
      };

  EnvironmentContent? get _content {
    final (cpus, memory, disk) = (
      _number(_cpus),
      _number(_memory),
      _number(_disk),
    );
    if (_title.text.trim().isEmpty ||
        _release.text.trim().isEmpty ||
        cpus == null ||
        memory == null ||
        disk == null) {
      return null;
    }
    return EnvironmentContent(
      title: _title.text,
      release: _release.text,
      cpus: cpus,
      memoryMb: memory,
      diskGb: disk,
      cloudInit: _cloudInit.text,
      freshVm: _freshVm,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final content = _content;
    Widget number(TextEditingController field, String label) => Expanded(
      child: TextField(
        controller: field,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 6,
        buildCounter: nearLimitCounter,
        decoration: requiredDecoration(
          context,
          InputDecoration(labelText: label),
          missing: _number(field) == null,
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
    return SheetScaffold(
      title: widget.initial == null
          ? l10n.practiceEnvironmentNew
          : l10n.practiceEnvironmentEdit,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _title,
            autofocus: widget.initial == null,
            maxLength: TextLimits.title,
            buildCounter: nearLimitCounter,
            decoration: requiredDecoration(
              context,
              InputDecoration(labelText: l10n.practiceTitleLabel),
              missing: _title.text.trim().isEmpty,
            ),
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _release,
            maxLength: TextLimits.name,
            buildCounter: nearLimitCounter,
            decoration: requiredDecoration(
              context,
              InputDecoration(labelText: l10n.practiceEnvironmentRelease),
              missing: _release.text.trim().isEmpty,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            spacing: 12,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              number(_cpus, l10n.practiceEnvironmentCpus),
              number(_memory, l10n.practiceEnvironmentMemory),
              number(_disk, l10n.practiceEnvironmentDisk),
            ],
          ),
          const SizedBox(height: 12),
          _CodeField(
            controller: _cloudInit,
            label: l10n.practiceEnvironmentCloudInit,
            helper: l10n.practiceEnvironmentCloudInitHint,
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.practiceEnvironmentFreshVm),
            subtitle: Text(l10n.practiceEnvironmentFreshVmHint),
            value: _freshVm,
            onChanged: (on) => setState(() => _freshVm = on),
          ),
        ],
      ),
      action: FilledButton(
        // read as it is pressed: the code field changes rebuild nothing
        onPressed: content == null
            ? null
            : () => Navigator.of(context).pop(_content),
        child: Text(
          widget.initial == null ? l10n.practiceCreate : l10n.practiceSave,
        ),
      ),
    );
  }
}

class const _ScenarioSheet({
  required final List<PracticeEnvironment> environments,
  final String? studysetId,
  final ScenarioContent? initial,
  final String? environmentId,
}) extends StatefulWidget {
  @override
  State<_ScenarioSheet> createState() => _ScenarioSheetState();
}

class _ScenarioSheetState() extends State<_ScenarioSheet> {
  late String? _environment =
      widget.environmentId ??
      (widget.environments.length == 1 ? widget.environments.single.id : null);
  late final _title = TextEditingController(text: widget.initial?.title);
  late RichContent _task = widget.initial?.task ?? RichContent.empty();
  late final _setup = TextEditingController(text: widget.initial?.setup);
  late final _check = TextEditingController(text: widget.initial?.check);
  late List<RichContent> _hints = [...?widget.initial?.hints];
  late RichContent? _solution = widget.initial?.solution;

  @override
  void dispose() {
    _title.dispose();
    _setup.dispose();
    _check.dispose();
    super.dispose();
  }

  ScenarioChoice? get _choice {
    final environment = _environment;
    if (environment == null ||
        _title.text.trim().isEmpty ||
        _task.isBlank ||
        _check.text.trim().isEmpty) {
      return null;
    }
    return (
      environmentId: environment,
      content: ScenarioContent(
        title: _title.text,
        task: _task,
        setup: _setup.text,
        check: _check.text,
        hints: _hints,
        solution: switch (_solution) {
          final solution? when !solution.isBlank => solution,
          _ => null,
        },
      ),
    );
  }

  /// Writes [initial] on a screen of its own, titled [title]; its result,
  /// or null where it was left unsaved.
  Future<RichContent?> _write(RichContent initial, String title) =>
      editRichText(
        context,
        initial,
        title: title,
        studysetId: widget.studysetId,
      );

  Widget _rich({
    required String label,
    required RichContent? value,
    required String placeholder,
    required VoidCallback onTap,
    String? missing,
  }) {
    final l10n = AppLocalizations.of(context);
    final text = value?.plainText.trim() ?? '';
    return ChevronField(
      label: label,
      value: value == null || value.isBlank
          ? null
          : text.isNotEmpty
          ? text
          : l10n.practiceWritten,
      placeholder: placeholder,
      onTap: onTap,
      errorText: missing,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetScaffold(
      title: widget.initial == null
          ? l10n.practiceScenarioNew
          : l10n.practiceScenarioEdit,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _environment,
            isExpanded: true,
            decoration: requiredDecoration(
              context,
              InputDecoration(labelText: l10n.practiceScenarioEnvironment),
              missing: _environment == null,
            ),
            items: [
              for (final environment in widget.environments)
                DropdownMenuItem(
                  value: environment.id,
                  child: CutText(environment.content.title, maxLines: 1),
                ),
            ],
            // a scenario stays in the environment it was made in
            onChanged: widget.initial != null
                ? null
                : (id) => setState(() => _environment = id),
          ),
          TextField(
            controller: _title,
            maxLength: TextLimits.title,
            buildCounter: nearLimitCounter,
            decoration: requiredDecoration(
              context,
              InputDecoration(labelText: l10n.practiceTitleLabel),
              missing: _title.text.trim().isEmpty,
            ),
            onChanged: (_) => setState(() {}),
          ),
          _rich(
            label: l10n.practiceScenarioTask,
            value: _task,
            placeholder: l10n.practiceScenarioTaskAdd,
            onTap: () async {
              if (await _write(_task, l10n.practiceScenarioTask)
                  case final task?) {
                setState(() => _task = task);
              }
            },
          ),
          _CodeField(
            controller: _setup,
            label: l10n.practiceScenarioSetup,
            helper: l10n.practiceScenarioSetupHint,
          ),
          _CodeField(
            controller: _check,
            label: l10n.practiceScenarioCheck,
            helper: l10n.practiceScenarioCheckHint,
          ),
          for (final (index, hint) in _hints.indexed)
            Row(
              children: [
                Expanded(
                  child: _rich(
                    label: l10n.practiceScenarioHint(index + 1),
                    value: hint,
                    placeholder: l10n.practiceScenarioHint(index + 1),
                    onTap: () async {
                      if (await _write(
                            hint,
                            l10n.practiceScenarioHint(index + 1),
                          )
                          case final written?) {
                        setState(
                          () => _hints = [..._hints]..[index] = written,
                        );
                      }
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(LucideIcons.x),
                  tooltip: l10n.practiceScenarioHintRemove,
                  onPressed: () =>
                      setState(() => _hints = [..._hints]..removeAt(index)),
                ),
              ],
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(LucideIcons.plus),
              label: Text(l10n.practiceScenarioHintAdd),
              onPressed: () async {
                final number = _hints.length + 1;
                if (await _write(
                      RichContent.empty(),
                      l10n.practiceScenarioHint(number),
                    )
                    case final hint? when !hint.isBlank) {
                  setState(() => _hints = [..._hints, hint]);
                }
              },
            ),
          ),
          _rich(
            label: l10n.practiceScenarioSolution,
            value: _solution,
            placeholder: l10n.practiceScenarioSolutionAdd,
            onTap: () async {
              if (await _write(
                    _solution ?? RichContent.empty(),
                    l10n.practiceScenarioSolution,
                  )
                  case final solution?) {
                setState(() => _solution = solution);
              }
            },
          ),
        ],
      ),
      action: ListenableBuilder(
        listenable: _check,
        builder: (context, _) {
          final ready = _choice;
          return FilledButton(
            // read as it is pressed: the setup's changes rebuild nothing
            onPressed: ready == null
                ? null
                : () => Navigator.of(context).pop(_choice),
            child: Text(
              widget.initial == null ? l10n.practiceCreate : l10n.practiceSave,
            ),
          );
        },
      ),
    );
  }
}
