// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'halkyone_editor_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class HalkyonEditorLocalizationsEn extends HalkyonEditorLocalizations {
  HalkyonEditorLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get formatAlignLeft => 'Align left';

  @override
  String get formatAlignCenter => 'Centre';

  @override
  String get formatAlignRight => 'Align right';

  @override
  String get formatBold => 'Bold';

  @override
  String get formatItalic => 'Italic';

  @override
  String get formatUnderline => 'Underline';

  @override
  String get formatSuperscript => 'Superscript';

  @override
  String get formatSubscript => 'Subscript';

  @override
  String get formatLink => 'Link';

  @override
  String get linkTitle => 'Link';

  @override
  String get linkText => 'Text';

  @override
  String get linkAddress => 'Address';

  @override
  String get linkAddressHint => 'https://…';

  @override
  String get linkSave => 'Save';

  @override
  String get linkRemove => 'Remove link';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get editorInsert => 'Insert';

  @override
  String get blockGroupText => 'Text';

  @override
  String get blockGroupBlocks => 'Blocks';

  @override
  String get blockGroupMedia => 'Media';

  @override
  String blockHeading(int level) {
    return 'Heading $level';
  }

  @override
  String get blockText => 'Text';

  @override
  String get blockActions => 'Block';

  @override
  String get editorHideKeyboard => 'Hide the keyboard';

  @override
  String get editorBackToKeyboard => 'Back to the keyboard';

  @override
  String get blockActionsTooltip => 'Turn into, move or duplicate';

  @override
  String get blockTurnInto => 'Turn into';

  @override
  String get blockDuplicate => 'Duplicate';

  @override
  String get blockMoveUp => 'Move up';

  @override
  String get blockMoveDown => 'Move down';

  @override
  String get blockDelete => 'Delete';

  @override
  String get blockAddTooltip => 'Click to add below\nAlt-click to add above';

  @override
  String get blockDragTooltip => 'Drag to move\nClick or Ctrl+/ for the menu';

  @override
  String get blockBulletedList => 'Bulleted list';

  @override
  String get blockNumberedList => 'Numbered list';

  @override
  String get blockChecklist => 'Checklist';

  @override
  String get blockQuote => 'Quote';

  @override
  String get blockListItem => 'List item';

  @override
  String get blockChecklistItem => 'To-do';

  @override
  String get editorSlashHint =>
      'Type / to insert a block, or just start typing';

  @override
  String get blockDivider => 'Divider';

  @override
  String get blockTable => 'Table';

  @override
  String get blockRemove => 'Remove';

  @override
  String get blockUnknown => 'This part needs a newer version of the app.';

  @override
  String get formatCode => 'Code';

  @override
  String get blockCode => 'Code block';

  @override
  String get codeTitle => 'Code';

  @override
  String get codeLanguage => 'Language';

  @override
  String get codeLanguageNone => 'Plain text';

  @override
  String get codeHint => 'Write or paste code here';

  @override
  String get codeIndent => 'Indent';

  @override
  String get codeOutdent => 'Outdent';

  @override
  String get codeCopy => 'Copy code';

  @override
  String get codeCopied => 'Copied';

  @override
  String get codeEdit => 'Edit code';

  @override
  String get codeEmpty => 'An empty code block';

  @override
  String codeLabelIn(String language) {
    return 'Code, $language';
  }

  @override
  String codeUseForNew(String language) {
    return 'Use $language for new code blocks here';
  }

  @override
  String get codeFormat => 'Format (Ctrl+S saves too)';

  @override
  String codeNotFormatted(String error) {
    return 'Not formatted: $error';
  }

  @override
  String get codeSave => 'Save';

  @override
  String get codeDiscardTitle => 'Discard the changes?';

  @override
  String get codeDiscard => 'Discard';

  @override
  String get codeKeep => 'Keep writing';

  @override
  String get editorOutline => 'Contents';
}

/// The translations for English, as used in the United Kingdom (`en_GB`).
class HalkyonEditorLocalizationsEnGb extends HalkyonEditorLocalizationsEn {
  HalkyonEditorLocalizationsEnGb() : super('en_GB');
}

/// The translations for English, as used in the United States (`en_US`).
class HalkyonEditorLocalizationsEnUs extends HalkyonEditorLocalizationsEn {
  HalkyonEditorLocalizationsEnUs() : super('en_US');

  @override
  String get formatAlignCenter => 'Center';
}
