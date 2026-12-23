/// Halkyon's rich text: the editor, the read-only view and the document
/// they keep.
library;

// The document they keep, pure Dart in halkyone_content (Halkyon's ADR 0044,
// D49), so models and Learn's agent read it without Flutter.
export 'package:halkyone_content/rich_text.dart';

export 'l10n/halkyone_editor_localizations.dart';
export 'src/editor/atomic_block.dart';
export 'src/editor/basic_blocks.dart';
export 'src/editor/block_actions.dart';
export 'src/editor/block_keys.dart'
    show BlockChoice, blockChoices, showBlockMenu;
export 'src/editor/block_menu.dart';
export 'src/editor/code_block.dart';
export 'src/editor/code_screen.dart';
export 'src/editor/editor_blocks.dart';
export 'src/editor/editor_clipboard.dart';
export 'src/editor/editor_licenses.dart';
export 'src/editor/editor_outline.dart';
export 'src/editor/editor_style.dart';
export 'src/editor/format_bar.dart';
export 'src/editor/keyboard_panel.dart';
export 'src/editor/link.dart';
export 'src/editor/rich_content_document.dart';
export 'src/editor/rich_content_editor.dart';
export 'src/editor/rich_content_view.dart';
export 'src/editor/scripts.dart';
export 'src/editor/slash_menu.dart';
