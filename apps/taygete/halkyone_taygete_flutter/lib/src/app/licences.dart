import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Where Polar's notices are: its SDK's licence and the notices of the
/// libraries it bundles, verbatim from the SDK's 8.3.0 tag (ADR 0030, D36).
const polarLicenseAssets = (
  sdk: 'assets/licences/Polar_SDK_License.txt',
  bundled: 'assets/licences/Polar_ThirdPartySoftwareListing.txt',
);

/// Adds Polar's notices to the app's licence list: the Android app links
/// Polar's BLE SDK for the Loop (D34, D36), whose licence asks that its
/// notice go with every copy.
void registerPolarLicense() => LicenseRegistry.addLicense(() async* {
  yield LicenseEntryWithLineBreaks(const [
    "Polar BLE SDK (the Polar Loop's connection)",
  ], await rootBundle.loadString(polarLicenseAssets.sdk));
  yield LicenseEntryWithLineBreaks(const [
    "Polar BLE SDK (the Polar Loop's connection)",
  ], await rootBundle.loadString(polarLicenseAssets.bundled));
});
