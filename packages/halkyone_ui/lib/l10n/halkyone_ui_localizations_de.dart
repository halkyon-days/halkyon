// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'halkyone_ui_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class HalkyonUiLocalizationsDe extends HalkyonUiLocalizations {
  HalkyonUiLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get brand => 'Halkyon';

  @override
  String get close => 'Schließen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get undo => 'Rückgängig';

  @override
  String get dragToReorder => 'Zum Umsortieren ziehen';

  @override
  String get reorder => 'Umsortieren';

  @override
  String get reorderDone => 'Fertig';

  @override
  String get requiredField => 'Pflichtfeld';

  @override
  String get decrease => 'Verringern';

  @override
  String get increase => 'Erhöhen';

  @override
  String get typeANumber => 'Zahl eingeben';

  @override
  String get gone =>
      'Das gibt es nicht mehr. Vielleicht wurde es auf einem anderen Gerät gelöscht.';

  @override
  String get moreInfo => 'Weitere Informationen';

  @override
  String get copiedToClipboard => 'In die Zwischenablage kopiert';

  @override
  String get copy => 'Kopieren';

  @override
  String paletteColorName(String name) {
    String _temp0 = intl.Intl.selectLogic(
      name,
      {
        'carrot': 'Karotte',
        'cerise': 'Kirschrot',
        'cobalt': 'Kobalt',
        'copper': 'Kupfer',
        'enzian': 'Enzian',
        'fern': 'Farn',
        'forest': 'Wald',
        'ocean': 'Ozean',
        'olive': 'Olive',
        'pacific': 'Pazifik',
        'pickle': 'Essiggurke',
        'pine': 'Kiefer',
        'pink': 'Rosa',
        'plum': 'Pflaume',
        'purple': 'Lila',
        'reef': 'Riff',
        'sahara': 'Sahara',
        'slateblue': 'Schieferblau',
        'soil': 'Erde',
        'strawberry': 'Erdbeere',
        'other': '$name',
      },
    );
    return '$_temp0';
  }

  @override
  String colorPickerLabel(String color) {
    return 'Farbe: $color';
  }

  @override
  String get explain => 'Was ist das?';

  @override
  String get openSidebar => 'Seitenleiste öffnen';

  @override
  String get closeSidebar => 'Seitenleiste schließen';

  @override
  String get clearSearch => 'Suche leeren';

  @override
  String get search => 'Suchen';

  @override
  String get closeSearch => 'Suche schließen';

  @override
  String get searchValues => 'Suchen';

  @override
  String get clearFilter => 'Zurücksetzen';

  @override
  String get backToTop => 'Nach oben';
}
