import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_import.dart';

/// What is wrong with an import file, in the app's language.
extension PathImportTexts on AppLocalizations {
  /// What [error] says is wrong, with the step it is in.
  String pathImportProblemText(PathImportException error) {
    final detail = error.detail;
    final problem = switch (error.problem) {
      PathImportProblem.notJson => pathImportNotJson(detail),
      PathImportProblem.noPath => pathImportNoPath,
      PathImportProblem.noTitle => pathImportNoTitle,
      PathImportProblem.descriptionNotText => pathImportDescriptionNotText,
      PathImportProblem.notAnObject => pathImportNotAnObject,
      PathImportProblem.unknownStepType => pathImportUnknownStepType(detail),
      PathImportProblem.rightOptionMissing => pathImportRightOptionMissing(
        detail,
      ),
      PathImportProblem.rightOptionsMissing => pathImportRightOptionsMissing,
      PathImportProblem.noPairing => pathImportNoPairing,
      PathImportProblem.pairingTargetMissing => pathImportPairingTargetMissing(
        detail,
      ),
      PathImportProblem.pairingIncomplete => pathImportPairingIncomplete,
      PathImportProblem.noPassage => pathImportNoPassage,
      PathImportProblem.blanksMismatch => pathImportBlanksMismatch,
      PathImportProblem.blockWithoutType => pathImportBlockWithoutType,
      PathImportProblem.malformedLevel => pathImportMalformedLevel,
      PathImportProblem.malformedListItem => pathImportMalformedListItem,
      PathImportProblem.malformedMath => pathImportMalformedMath,
      PathImportProblem.malformedCode => pathImportMalformedCode,
      PathImportProblem.unknownBlock => pathImportUnknownBlock(detail),
      PathImportProblem.textlessBlock => pathImportTextlessBlock(detail),
      PathImportProblem.malformedRun => pathImportMalformedRun,
      PathImportProblem.listExpected => pathImportListExpected,
      PathImportProblem.notText => pathImportNotText(detail),
      PathImportProblem.tooFew => pathImportTooFew(detail),
      PathImportProblem.malformedNumber => pathImportMalformedNumber,
      PathImportProblem.titleNotText => pathImportTitleNotText,
      PathImportProblem.malformedSource => pathImportMalformedSource,
      PathImportProblem.malformedTable => pathImportMalformedTable,
      PathImportProblem.malformedCallout => pathImportMalformedCallout(detail),
      PathImportProblem.notInCallout => pathImportNotInCallout(detail),
    };
    final sentence = switch (error.step) {
      final step? => pathImportAtStep(step, problem),
      null => problem,
    };
    // The problems read as the rest of a sentence; standing alone, the
    // first letter goes up.
    return sentence.isEmpty
        ? sentence
        : sentence[0].toUpperCase() + sentence.substring(1);
  }
}
