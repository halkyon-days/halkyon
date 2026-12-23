import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

const _warmUp = PlanStep(
  kind: StepKind.warmUp,
  end: EndAfterTime(Duration(minutes: 10)),
);

/// The plans a new one may start from (ADR 0030, D42), named in the app's
/// language: the 4×4 minutes in zone 4 with recoveries in zone 2, Tabata's
/// eight rounds of 20 s hard and 10 s easy, and ten 400 m repeats.
List<PlanContent> planTemplates(AppLocalizations l10n) => [
  PlanContent(
    name: l10n.planTemplateFourByFour,
    activity: Activity.running,
    blocks: [
      const PlanBlock(steps: [_warmUp]),
      PlanBlock(
        repeat: 4,
        steps: [
          PlanStep(
            kind: StepKind.work,
            end: const EndAfterTime(Duration(minutes: 4)),
            target: Target.zone(4),
          ),
          PlanStep(
            kind: StepKind.recovery,
            end: const EndAfterTime(Duration(minutes: 3)),
            target: Target.zone(2),
          ),
        ],
      ),
      const PlanBlock(
        steps: [
          PlanStep(
            kind: StepKind.coolDown,
            end: EndAfterTime(Duration(minutes: 5)),
          ),
        ],
      ),
    ],
  ),
  PlanContent(
    name: l10n.planTemplateTabata,
    blocks: const [
      PlanBlock(steps: [_warmUp]),
      PlanBlock(
        repeat: 8,
        steps: [
          PlanStep(
            kind: StepKind.work,
            end: EndAfterTime(Duration(seconds: 20)),
          ),
          PlanStep(
            kind: StepKind.recovery,
            end: EndAfterTime(Duration(seconds: 10)),
          ),
        ],
      ),
      PlanBlock(
        steps: [
          PlanStep(
            kind: StepKind.coolDown,
            end: EndAfterTime(Duration(minutes: 5)),
          ),
        ],
      ),
    ],
  ),
  PlanContent(
    name: l10n.planTemplateFourHundreds,
    activity: Activity.running,
    blocks: const [
      PlanBlock(steps: [_warmUp]),
      PlanBlock(
        repeat: 10,
        steps: [
          PlanStep(kind: StepKind.work, end: EndAfterDistance(400)),
          PlanStep(
            kind: StepKind.recovery,
            end: EndAfterTime(Duration(seconds: 90)),
          ),
        ],
      ),
      PlanBlock(
        steps: [
          PlanStep(
            kind: StepKind.coolDown,
            end: EndAfterTime(Duration(minutes: 10)),
          ),
        ],
      ),
    ],
  ),
];
