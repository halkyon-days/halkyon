import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What [kind] is called.
String stepKindLabel(AppLocalizations l10n, StepKind kind) => switch (kind) {
  StepKind.info => l10n.stepKindInfo,
  StepKind.singleChoice => l10n.stepKindSingleChoice,
  StepKind.multipleChoice => l10n.stepKindMultipleChoice,
  StepKind.dragAndDrop => l10n.stepKindDragAndDrop,
  StepKind.fillInTheBlank => l10n.stepKindFillInTheBlank,
};

/// The icon of [kind].
IconData stepKindIcon(StepKind kind) => switch (kind) {
  StepKind.info => LucideIcons.bookOpen,
  StepKind.singleChoice => LucideIcons.circleDot,
  StepKind.multipleChoice => LucideIcons.listChecks,
  StepKind.dragAndDrop => LucideIcons.move,
  StepKind.fillInTheBlank => LucideIcons.textCursorInput,
};
