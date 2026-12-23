import 'package:flutter/services.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/plan_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Changes [step] on a sheet (ADR 0030, D42): its kind, how it ends and its
/// target; the step changed, or null where it was left.
Future<PlanStep?> showStepSheet(BuildContext context, PlanStep step) =>
    showAdaptiveSheet<PlanStep>(
      context,
      builder: (context) => _StepSheet(step),
    );

/// How a step may end, as the sheet offers it.
enum _EndBy() {
  time,
  distance,
  lap,
}

class const _StepSheet(final PlanStep step) extends StatefulWidget {
  @override
  State<_StepSheet> createState() => _StepSheetState();
}

class _StepSheetState() extends State<_StepSheet> {
  late var _kind = widget.step.kind;
  late var _endBy = switch (widget.step.end) {
    EndAfterTime() => _EndBy.time,
    EndAfterDistance() => _EndBy.distance,
    EndWithLap() => _EndBy.lap,
  };
  late final _time = TextEditingController(
    text: switch (widget.step.end) {
      EndAfterTime(:final time) => minutesSeconds(time.inSeconds.toDouble()),
      _ => '1:00',
    },
  );
  late final _metres = TextEditingController(
    text: switch (widget.step.end) {
      EndAfterDistance(:final metres) => '$metres',
      _ => '400',
    },
  );
  late TargetKind? _target = widget.step.target?.kind;
  late var _zone = widget.step.target?.kind == TargetKind.heartZone
      ? widget.step.target!.low.round()
      : 3;
  late final _low = TextEditingController(
    text: _figure(widget.step.target?.low),
  );
  late final _high = TextEditingController(
    text: _figure(widget.step.target?.high),
  );

  String _figure(double? value) => switch ((value, widget.step.target?.kind)) {
    (null, _) || (_, TargetKind.heartZone) => '',
    (final value?, TargetKind.pace || TargetKind.split) => minutesSeconds(
      value,
    ),
    (final value?, _) => value.round().toString(),
  };

  @override
  void dispose() {
    _time.dispose();
    _metres.dispose();
    _low.dispose();
    _high.dispose();
    super.dispose();
  }

  /// The step as the sheet has it; null while a figure doesn't read.
  PlanStep? get _step {
    final StepEnd end;
    switch (_endBy) {
      case _EndBy.time:
        final seconds = secondsOf(_time.text);
        if (seconds == null) {
          return null;
        }
        end = EndAfterTime(Duration(seconds: seconds.round()));
      case _EndBy.distance:
        final metres = int.tryParse(_metres.text.trim());
        if (metres == null || metres <= 0) {
          return null;
        }
        end = EndAfterDistance(metres);
      case _EndBy.lap:
        end = const EndWithLap();
    }
    final Target? target;
    switch (_target) {
      case null:
        target = null;
      case TargetKind.heartZone:
        target = Target.zone(_zone);
      case final kind:
        final clock = kind == TargetKind.pace || kind == TargetKind.split;
        double? read(String text) =>
            clock ? secondsOf(text) : double.tryParse(text.trim());
        final low = read(_low.text);
        final high = read(_high.text);
        if (low == null || high == null || low <= 0 || high <= 0) {
          return null;
        }
        target = Target(kind, low < high ? low : high, low < high ? high : low);
    }
    return PlanStep(kind: _kind, end: end, target: target);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final step = _step;
    final clock = _target == TargetKind.pace || _target == TargetKind.split;
    return SheetScaffold(
      title: l10n.stepTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<StepKind>(
            initialValue: _kind,
            decoration: InputDecoration(labelText: l10n.stepKind),
            items: [
              for (final kind in StepKind.values)
                DropdownMenuItem(
                  value: kind,
                  child: Text(stepKindName(l10n, kind)),
                ),
            ],
            onChanged: (kind) => setState(() => _kind = kind!),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<_EndBy>(
            initialValue: _endBy,
            decoration: InputDecoration(labelText: l10n.stepEnds),
            items: [
              DropdownMenuItem(
                value: _EndBy.time,
                child: Text(l10n.stepEndTime),
              ),
              DropdownMenuItem(
                value: _EndBy.distance,
                child: Text(l10n.stepEndDistance),
              ),
              DropdownMenuItem(value: _EndBy.lap, child: Text(l10n.stepEndLap)),
            ],
            onChanged: (by) => setState(() => _endBy = by!),
          ),
          if (_endBy != _EndBy.lap) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _endBy == _EndBy.time ? _time : _metres,
              decoration: InputDecoration(
                labelText: _endBy == _EndBy.time
                    ? l10n.stepTimeLabel
                    : l10n.stepMetresLabel,
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9:]')),
              ],
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: 16),
          DropdownButtonFormField<TargetKind?>(
            initialValue: _target,
            decoration: InputDecoration(labelText: l10n.stepTarget),
            items: [
              DropdownMenuItem(child: Text(l10n.targetNone)),
              for (final kind in TargetKind.values)
                DropdownMenuItem(
                  value: kind,
                  child: Text(targetKindName(l10n, kind)),
                ),
            ],
            onChanged: (kind) => setState(() {
              if (kind != _target) {
                _low.clear();
                _high.clear();
              }
              _target = kind;
            }),
          ),
          if (_target == TargetKind.heartZone) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: _zone,
              decoration: InputDecoration(labelText: l10n.stepZone),
              items: [
                for (var zone = 1; zone <= 5; zone++)
                  DropdownMenuItem(
                    value: zone,
                    child: Text(l10n.targetZone(zone)),
                  ),
              ],
              onChanged: (zone) => setState(() => _zone = zone!),
            ),
          ] else if (_target != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                for (final (controller, label) in [
                  (_low, l10n.targetFrom),
                  (_high, l10n.targetTo),
                ]) ...[
                  if (controller == _high) const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      decoration: InputDecoration(
                        labelText: label,
                        hintText: clock ? '4:30' : null,
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp('[0-9:.]')),
                      ],
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
      footer: FilledButton(
        onPressed: step == null ? null : () => Navigator.of(context).pop(step),
        child: Text(l10n.stepDone),
      ),
    );
  }
}
