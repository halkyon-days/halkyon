import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Adds the CJK fonts' licence to the app's licence list, beside
/// halkyone_ui's Noto Sans (`registerFontLicenses`): the SIL Open Font
/// License asks that it travels with them. The app bundles them itself
/// (pubspec.yaml), under the families halkyone_ui's `appFontFallback` names.
void registerCjkFontLicenses() => LicenseRegistry.addLicense(() async* {
  yield LicenseEntryWithLineBreaks(
    appFontFallback,
    await rootBundle.loadString('assets/fonts/OFL-NotoSansCJK.txt'),
  );
});

/// Each CJK family's file, as the pubspec bundles it, in
/// [appFontFallback]'s order.
const cjkFontFiles = {
  'Noto Sans JP': 'assets/fonts/NotoSansJP-Variable.otf',
  'Noto Sans SC': 'assets/fonts/NotoSansSC-Variable.otf',
  'Noto Sans TC': 'assets/fonts/NotoSansTC-Variable.otf',
  'Noto Sans KR': 'assets/fonts/NotoSansKR-Variable.otf',
};

/// Makes the CJK fonts ready where text asks for one (Halkyon's ADR 0046,
/// D20): a studyset in Chinese, Japanese or Korean (`LanguageScope`).
abstract interface class CjkFonts() {
  /// Makes [family], one of [cjkFontFiles], ready if it isn't yet; text
  /// set in it draws anew once it is.
  void need(String family);
}

/// On a device, where the engine registers every bundled font itself and
/// reads each when text first needs it: nothing to do.
final class const BundledCjkFonts() implements CjkFonts {
  @override
  void need(String family) {}
}

/// In a browser, whose page fetches every font of the build's manifest
/// before it shows anything: the release leaves the CJK fonts, some 41 MB,
/// out of it (its `fontsLeftOut`), and each is loaded here the first time a
/// text asks for it. Text with CJK characters elsewhere, a Japanese title
/// in a German studyset, waits for a studyset that asks; until then the
/// browser draws what it can.
final class LazyCjkFonts(
  /// Loads a family from its file, e.g. [loadBundledFont].
  final Future<void> Function(String family, String file) _load,
) implements CjkFonts {
  /// The families loaded or loading.
  final _asked = <String>{};

  @override
  void need(String family) {
    final file = cjkFontFiles[family];
    if (file == null || !_asked.add(family)) {
      return;
    }
    unawaited(_loadOnce(family, file));
  }

  Future<void> _loadOnce(String family, String file) async {
    try {
      await _load(family, file);
    } on Object catch (error) {
      // Asked for again by the next text that needs it.
      _asked.remove(family);
      log('Loading $family failed', name: 'Fonts', error: error);
    }
  }
}

/// Loads the bundled font [family] from its [file]: once loaded, the engine
/// lays out again what is shown.
Future<void> loadBundledFont(String family, String file) =>
    (FontLoader(family)..addFont(rootBundle.load(file))).load();

/// Gives [fonts] to everything below, for `LanguageScope`'s text.
class const CjkFontScope({
  required final CjkFonts fonts,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The fonts around [context]; [BundledCjkFonts] outside any scope.
  static CjkFonts of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<CjkFontScope>()?.fonts ??
      const BundledCjkFonts();

  @override
  bool updateShouldNotify(CjkFontScope oldWidget) => false;
}
