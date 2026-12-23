import 'package:flutter_bloc/flutter_bloc.dart';

/// The kinds of a studyset's content, each in one of its parts: all of it
/// is material (decided 2026-10-13: a learning path is material too, which
/// the study plan refers to).
enum StudysetTab(
  /// The part that shows it.
  final StudysetPart part,
) {
  /// Its learning paths.
  paths(StudysetPart.material),

  /// Its flashcards.
  flashcards(StudysetPart.material),

  /// Its notes.
  notes(StudysetPart.material),

  /// Its files: its PDFs.
  files(StudysetPart.material),

  /// Its practice: environments and their scenarios (ADR 0082, D3).
  practice(StudysetPart.material),
}

/// The parts of a studyset's screen, in their order: what it holds, how its
/// studying goes, and what to study next.
enum StudysetPart() {
  /// Its learning paths, flashcards, notes and files.
  material,

  /// How much is learnt, what is due, how long it was studied; once
  /// anything in it was studied.
  progress,

  /// What to do next, and how far each learning path has come.
  plan,
}

/// The last request to show a content tab, if any; `serial` tells two
/// requests for one tab apart.
typedef ContentTabState = ({StudysetTab tab, int serial})?;

/// Asks the studyset screen to show a content tab: the one where material
/// just added or imported lands (decided 2026-10-03), so the person sees it
/// rather than looking for it.
class ContentTabCubit() extends Cubit<ContentTabState> {
  this : super(null);

  /// Shows [tab].
  void show(StudysetTab tab) =>
      emit((tab: tab, serial: (state?.serial ?? 0) + 1));
}
