import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';

/// The person's deletions of learning paths, which can be undone for a
/// moment (see [DelayedDeletions]); once the time to undo is over, the path
/// is blanked and deleted with its steps.
class LearningPathDeletions(LearningPathRepository paths, {super.undoWindow})
    extends DelayedDeletions {
  this : super(paths.deletePath, logName: 'Paths');
}

/// The person's deletions of steps of learning paths, which can be undone
/// for a moment (see [DelayedDeletions]); once the time to undo is over, the
/// step is blanked and deleted with its answers.
class StepDeletions(LearningPathRepository paths, {super.undoWindow})
    extends DelayedDeletions {
  this : super(paths.deleteStep, logName: 'Paths');
}
