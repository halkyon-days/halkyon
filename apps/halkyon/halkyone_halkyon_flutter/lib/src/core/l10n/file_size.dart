import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';

/// [bytes] as a size: kilobytes below a megabyte, else megabytes to a
/// tenth.
String formatFileSize(AppLocalizations l10n, int bytes) {
  const kb = 1024;
  const mb = kb * 1024;
  return bytes < mb
      ? l10n.fileSizeKb((bytes / kb).ceil())
      : l10n.fileSizeMb((bytes / mb).toStringAsFixed(1));
}
