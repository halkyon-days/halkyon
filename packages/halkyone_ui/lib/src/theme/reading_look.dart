import 'package:flutter/widgets.dart';
import 'package:halkyone_ui/src/theme/app_fonts.dart';

/// The typeface cards and notes are read in (Halkyon's ADR 0060, D1).
enum ReadingTypeface() {
  /// The apps' own, Noto Sans.
  noto,

  /// OpenDyslexic, made for readers with dyslexia.
  openDyslexic,

  /// Atkinson Hyperlegible, made for low vision: letters told apart easily.
  atkinsonHyperlegible;

  /// The family a text style names it by; null for the apps' own.
  String? get fontFamily => switch (this) {
    noto => null,
    openDyslexic => 'packages/halkyone_ui/OpenDyslexic',
    atkinsonHyperlegible => 'packages/halkyone_ui/Atkinson Hyperlegible',
  };
}

/// How the device shows the text people read in the apps, the rich text
/// `halkyone_editor` draws (Halkyon's ADR 0060): its [typeface], and
/// [widerSpacing], WCAG 2.1's text spacing (1.4.12). Menus, buttons and
/// titles keep the apps' own.
final class const ReadingLook({
  final ReadingTypeface typeface = ReadingTypeface.noto,
  final bool widerSpacing = false,
}) {
  /// [base] as this look reads it: in [typeface], with the apps' own font
  /// and then the CJK fonts following for the scripts it lacks (both
  /// typefaces are Latin alone); with [widerSpacing], letters 0.12 em apart,
  /// words 0.16 em, lines 1.5 high.
  TextStyle apply(TextStyle base) {
    var style = base;
    if (typeface.fontFamily case final family?) {
      style = style.copyWith(
        fontFamily: family,
        fontFamilyFallback: [
          appFontFamily,
          ...(base.fontFamilyFallback ?? appFontFallback),
        ],
      );
    }
    if (widerSpacing) {
      final size = base.fontSize ?? 14;
      style = style.copyWith(
        letterSpacing: 0.12 * size,
        wordSpacing: 0.16 * size,
        height: 1.5,
      );
    }
    return style;
  }

  @override
  bool operator ==(Object other) =>
      other is ReadingLook &&
      other.typeface == typeface &&
      other.widerSpacing == widerSpacing;

  @override
  int get hashCode => Object.hash(typeface, widerSpacing);

  @override
  String toString() =>
      'ReadingLook(${typeface.name}${widerSpacing ? ', wider spacing' : ''})';
}

/// The device's [ReadingLook] for everything below it: an app puts it above
/// its `MaterialApp`.
class const ReadingLookScope({
  required final ReadingLook look,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The look above [context]; the default without one.
  static ReadingLook of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReadingLookScope>()?.look ??
      const ReadingLook();

  @override
  bool updateShouldNotify(ReadingLookScope oldWidget) => look != oldWidget.look;
}
