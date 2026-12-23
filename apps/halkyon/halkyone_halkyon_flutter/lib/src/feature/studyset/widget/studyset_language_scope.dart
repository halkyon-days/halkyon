import 'package:flutter/foundation.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/cjk_fonts.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_languages.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// [child], what shows inside the studyset [studyset] (its screen, cards,
/// notes, paths, studying it), with text set for the studyset's languages
/// ([languagesOf], its own or inherited): Chinese, Japanese and Korean in
/// their own character shapes, the font of the front's language first,
/// else of the back's. Other languages change nothing. Below it, [of] tells
/// the languages, e.g. to find the studyset's dictionary, and [subjectAround]
/// its subject (`subjectOf`, its top studyset's).
class const StudysetLanguageScope({
  required final Studyset studyset,

  /// All the person's studysets, for the languages it inherits.
  required final List<Studyset> all,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  /// The languages of the studyset around [context]; none outside one.
  static StudysetLanguages of(BuildContext context) =>
      ContentLanguages.of(context);

  /// The subject of the studyset around [context]; none outside one, or
  /// where none was chosen.
  static Subject? subjectAround(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_StudysetSubject>()?.subject;

  @override
  Widget build(BuildContext context) => _StudysetSubject(
    subject: subjectOf(studyset.id, all),
    child: LanguageScope(
      languages: languagesOf(studyset.id, all),
      child: child,
    ),
  );
}

class const _StudysetSubject({
  required final Subject? subject,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_StudysetSubject oldWidget) =>
      subject != oldWidget.subject;
}

/// [child] with text set for [languages], as [StudysetLanguageScope] sets
/// it, for what knows the languages but not the studyset at first (a PDF
/// read while its studyset is still being found: no languages until then).
class const LanguageScope({
  required final StudysetLanguages languages,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final (:front, :back) = languages;
    // The front's font when it has its own (Japanese learnt in Chinese
    // stays Japanese), else the back's.
    final own = hasOwnFont(front) ? front : (hasOwnFont(back) ? back : null);
    final fallback = appFontFallbackFor(own);
    if (own != null) {
      // Its font, which a browser loads only now (Halkyon's ADR 0046, D20):
      // once loaded, the text lays out again. Asked again at every
      // build, which loads it once.
      CjkFontScope.of(context).need(fallback.first);
    }
    final theme = Theme.of(context);
    // Always a Theme, the same one when nothing changes: a widget tree that
    // changed shape with the languages would rebuild every screen below
    // from scratch (a study session would lose its Undo).
    return Theme(
      data: listEquals(fallback, appFontFallback)
          ? theme
          : theme.copyWith(
              textTheme: theme.textTheme.apply(fontFamilyFallback: fallback),
              primaryTextTheme: theme.primaryTextTheme.apply(
                fontFamilyFallback: fallback,
              ),
            ),
      child: ContentLanguages(languages: languages, child: child),
    );
  }
}
