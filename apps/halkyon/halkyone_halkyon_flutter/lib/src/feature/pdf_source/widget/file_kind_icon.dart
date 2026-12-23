import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The icon of a file of [kind] wherever files are listed.
IconData fileKindIcon(FileKind kind) => switch (kind) {
  FileKind.pdf => LucideIcons.fileText,
  FileKind.markdown => LucideIcons.fileCode,
  FileKind.web => LucideIcons.globe,
};
