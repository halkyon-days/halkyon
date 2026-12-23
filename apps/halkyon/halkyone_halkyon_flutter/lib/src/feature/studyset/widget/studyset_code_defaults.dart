import 'dart:async';

import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:material_ui/material_ui.dart';

/// [child], what shows inside the studyset [studyset], with new code blocks
/// starting in its language of them ([studysetCodeLanguage], its own or
/// inherited); one chosen on the code screen is kept as the studyset's own
/// (Halkyon's ADR 0062, D10).
class const StudysetCodeDefaults({
  required final Studyset studyset,

  /// All the person's studysets, for the language it inherits.
  required final List<Studyset> all,
  required final StudysetRepository studysets,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CodeDefaults(
    language: studysetCodeLanguage(studyset.id, all),
    onChosen: (language) => unawaited(
      studysets.updateContent(
        studyset.id,
        studyset.content.withCodeLanguage(language),
      ),
    ),
    child: child,
  );
}
