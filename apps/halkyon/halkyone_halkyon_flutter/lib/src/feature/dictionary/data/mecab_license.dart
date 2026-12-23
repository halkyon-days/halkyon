import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the notices of what cuts Japanese on the device (ADR 0012) to the
/// app's licence list, beside the packages' own: MeCab's BSD licence, as
/// the app holds MeCab's code (the package's own licence covers only its
/// binding); IPADIC's, which a device holds once downloaded and which asks
/// that its notice go with every copy; and Ve's, whose rules the app
/// follows.
void registerMecabLicenses() => LicenseRegistry.addLicense(() async* {
  yield LicenseEntryWithLineBreaks(const [
    'MeCab',
  ], await rootBundle.loadString('assets/mecab/MECAB.txt'));
  yield LicenseEntryWithLineBreaks(const [
    'IPADIC',
  ], await rootBundle.loadString('assets/mecab/IPADIC.txt'));
  yield LicenseEntryWithLineBreaks(const [
    'Ve',
  ], await rootBundle.loadString('assets/mecab/VE.txt'));
});
