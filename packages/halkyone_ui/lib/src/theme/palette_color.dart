import 'package:material_ui/material_ui.dart';

/// The colours a person can give content (a set of cards, a list, a tag):
/// twenty named colours, the names of Proton's label colours.
///
/// They are not theme colours: something someone made cobalt stays cobalt in
/// light and dark mode alike. Content stores a colour by its [name], the
/// same in every Halkyon app.
///
/// Each colour is a triple: the [background] fill (bars, chips, dots), the
/// [foreground] for text and icons on that fill (black or white, whichever
/// contrasts more; every pair reaches WCAG AA, which a test guards), and a
/// darker [outline] for borders and focus rings.
enum PaletteColor(
  /// The fill.
  final Color background,

  /// Text and icons on [background].
  final Color foreground,

  /// Borders and focus rings, where the fill alone lacks definition.
  final Color outline,
) {
  carrot(Color(0xFFF78400), _black, Color(0xFFBA680A)),
  cerise(Color(0xFFBA1E55), _white, Color(0xFF861F43)),
  cobalt(Color(0xFF273EB2), _white, Color(0xFF263580)),
  copper(Color(0xFFC44800), _white, Color(0xFF8A3707)),
  enzian(Color(0xFF5252CC), _white, Color(0xFF4141AA)),
  fern(Color(0xFF3CBB3A), _black, Color(0xFF398A38)),
  forest(Color(0xFF258723), _white, Color(0xFF20591E)),
  ocean(Color(0xFF0A77A6), _white, Color(0xFF0D5270)),
  olive(Color(0xFFB4A40E), _black, Color(0xFF7D7311)),
  pacific(Color(0xFF179FD9), _black, Color(0xFF1C79A1)),
  pickle(Color(0xFF807304), _white, Color(0xFF4A4307)),
  pine(Color(0xFF0F735A), _white, Color(0xFF0D4235)),
  pink(Color(0xFFDB60D7), _black, Color(0xFFC543C0)),
  plum(Color(0xFFA939A4), _white, Color(0xFF793577)),
  purple(Color(0xFF8080FF), _black, Color(0xFF5656F6)),
  reef(Color(0xFF1DA583), _black, Color(0xFF1D725D)),
  sahara(Color(0xFF936D59), _white, Color(0xFF6A584E)),
  slateblue(Color(0xFF415DF0), _white, Color(0xFF1F3EDF)),
  soil(Color(0xFF54473F), _white, Color(0xFF32302E)),
  strawberry(Color(0xFFEC3E7C), _black, Color(0xFFD52263));

  /// The colour stored as [name], or null for none or an unknown name, e.g.
  /// one a newer app version added.
  static PaletteColor? byName(String? name) {
    for (final color in values) {
      if (color.name == name) {
        return color;
      }
    }
    return null;
  }
}

const _black = Color(0xFF000000);
const _white = Color(0xFFFFFFFF);
