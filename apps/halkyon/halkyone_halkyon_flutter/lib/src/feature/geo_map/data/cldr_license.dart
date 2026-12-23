import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the Unicode CLDR's notice to the app's licence list, beside the
/// packages' own: the world map's country names come from it, and its
/// licence asks that its notice go with them.
void registerWorldMapCldrLicense() => LicenseRegistry.addLicense(() async* {
  yield LicenseEntryWithLineBreaks(const [
    'Unicode CLDR',
  ], await rootBundle.loadString('assets/maps/LICENSE-CLDR.txt'));
});
