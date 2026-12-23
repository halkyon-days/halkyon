import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the notices of the stroke data to the app's licence list, beside
/// the packages' own: KanjiVG's licence asks that the app name it and link
/// to it, and that what is drawn from it is shared alike; Make Me a
/// Hanzi's that its licences travel with it.
void registerKanjiVgLicense() => LicenseRegistry.addLicense(() async* {
  yield LicenseEntryWithLineBreaks(const [
    'KanjiVG',
  ], await rootBundle.loadString('assets/kanjivg/LICENSE.txt'));
  // Make Me a Hanzi's strokes are under the Arphic Public License, which
  // asks that it travel with them unaltered, and its components under the
  // LGPL with Unicode's notice.
  yield LicenseEntryWithLineBreaks(const [
    'Make Me a Hanzi',
  ], await rootBundle.loadString('assets/makemeahanzi/ARPHICPL.TXT'));
  yield LicenseEntryWithLineBreaks(const [
    'Make Me a Hanzi',
  ], await rootBundle.loadString('assets/makemeahanzi/LGPL.txt'));
});
