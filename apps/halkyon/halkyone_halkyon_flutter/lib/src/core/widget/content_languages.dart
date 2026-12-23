import 'package:material_ui/material_ui.dart';

/// The languages of the content below, as BCP 47 tags: a studyset's front
/// and back, which every screen of a studyset sets. The core's editors read
/// them to name what they offer in the language's own terms (text above
/// Japanese is furigana).
class const ContentLanguages({
  required final ({String? front, String? back}) languages,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The languages around [context]; none outside a studyset.
  static ({String? front, String? back}) of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<ContentLanguages>()
          ?.languages ??
      (front: null, back: null);

  @override
  bool updateShouldNotify(ContentLanguages oldWidget) =>
      languages != oldWidget.languages;
}
