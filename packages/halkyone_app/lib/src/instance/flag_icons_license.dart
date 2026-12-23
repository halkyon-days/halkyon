import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the flags' notice to the app's licence list, beside the packages'
/// own: the flag package draws lipis' flag-icons (v7.5.0), whose MIT
/// licence asks that its notice go with every copy, and the package's own
/// licence names only the package. An app calls it once at startup.
void registerFlagIconsLicense() => LicenseRegistry.addLicense(() async* {
  yield LicenseEntryWithLineBreaks(
    const ['flag-icons'],
    await rootBundle.loadString(flagIconsLicenseAsset),
  );
});

/// Where the notice is, among this package's assets.
const flagIconsLicenseAsset =
    'packages/halkyone_app/assets/flags/LICENSE-flag-icons.txt';
