import 'package:material_ui/material_ui.dart';

/// The studyset files added beneath belong to (ADR 0019): a private one's
/// are sealed with its tree's key. Every screen of a studyset sets it, so an
/// editor adding a picture or a sound knows where it goes; null where what
/// is written beneath is readable by design (Explore's description). Where
/// none is above, an editor adds no file for an account with keys (the
/// reading of 22 Oct), as it can't know whether it would be private. While
/// a Viewer writes a suggestion ([forSuggestion]), the files they add are
/// their own until it takes them along (Halkyon's ADR 0071, A43), as they
/// can't write the studyset's.
class const StudysetFiles({
  /// The studyset's id; null for readable on purpose.
  required final String? studysetId,
  required super.child,

  /// Whether what is written beneath is a suggestion for the studyset.
  final bool forSuggestion = false,
  super.key,
}) extends InheritedWidget {
  /// The studyset files added at [context] belong to; null outside one, where
  /// they are readable.
  static String? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StudysetFiles>()?.studysetId;

  /// Where files added at [context] go: the studyset's id (null for
  /// readable on purpose) and whether for a suggestion, or null where no
  /// [StudysetFiles] is above.
  static ({String? studysetId, bool forSuggestion})? scopeOf(
    BuildContext context,
  ) => switch (context.getInheritedWidgetOfExactType<StudysetFiles>()) {
    final files? => (
      studysetId: files.studysetId,
      forSuggestion: files.forSuggestion,
    ),
    null => null,
  };

  @override
  bool updateShouldNotify(StudysetFiles oldWidget) =>
      studysetId != oldWidget.studysetId ||
      forSuggestion != oldWidget.forSuggestion;
}

/// [child] as written by a Viewer ([viewOnly]), whose files are for a
/// suggestion, in the studyset of the [StudysetFiles] above [context]; as
/// it is otherwise, or where none is above.
Widget suggestionFiles(
  BuildContext context, {
  required bool viewOnly,
  required Widget child,
}) => switch (StudysetFiles.scopeOf(context)) {
  (studysetId: final studysetId?, forSuggestion: _) when viewOnly =>
    StudysetFiles(studysetId: studysetId, forSuggestion: true, child: child),
  _ => child,
};
