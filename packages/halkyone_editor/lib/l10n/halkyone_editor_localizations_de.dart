// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'halkyone_editor_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class HalkyonEditorLocalizationsDe extends HalkyonEditorLocalizations {
  HalkyonEditorLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get formatAlignLeft => 'Linksbündig';

  @override
  String get formatAlignCenter => 'Zentriert';

  @override
  String get formatAlignRight => 'Rechtsbündig';

  @override
  String get formatBold => 'Fett';

  @override
  String get formatItalic => 'Kursiv';

  @override
  String get formatUnderline => 'Unterstrichen';

  @override
  String get formatSuperscript => 'Hochgestellt';

  @override
  String get formatSubscript => 'Tiefgestellt';

  @override
  String get formatLink => 'Link';

  @override
  String get linkTitle => 'Link';

  @override
  String get linkText => 'Text';

  @override
  String get linkAddress => 'Adresse';

  @override
  String get linkAddressHint => 'https://…';

  @override
  String get linkSave => 'Speichern';

  @override
  String get linkRemove => 'Link entfernen';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get editorInsert => 'Einfügen';

  @override
  String get blockGroupText => 'Text';

  @override
  String get blockGroupBlocks => 'Blöcke';

  @override
  String get blockGroupMedia => 'Medien';

  @override
  String blockHeading(int level) {
    return 'Überschrift $level';
  }

  @override
  String get blockText => 'Text';

  @override
  String get blockActions => 'Block';

  @override
  String get editorHideKeyboard => 'Tastatur ausblenden';

  @override
  String get editorBackToKeyboard => 'Zurück zur Tastatur';

  @override
  String get blockActionsTooltip => 'Umwandeln, verschieben oder duplizieren';

  @override
  String get blockTurnInto => 'Umwandeln in';

  @override
  String get blockDuplicate => 'Duplizieren';

  @override
  String get blockMoveUp => 'Nach oben';

  @override
  String get blockMoveDown => 'Nach unten';

  @override
  String get blockDelete => 'Löschen';

  @override
  String get blockAddTooltip =>
      'Klicken, um darunter hinzuzufügen\nAlt-Klick, um darüber hinzuzufügen';

  @override
  String get blockDragTooltip =>
      'Ziehen zum Verschieben\nKlicken oder Strg+/ für das Menü';

  @override
  String get blockBulletedList => 'Aufzählung';

  @override
  String get blockNumberedList => 'Nummerierte Liste';

  @override
  String get blockChecklist => 'Checkliste';

  @override
  String get blockQuote => 'Zitat';

  @override
  String get blockListItem => 'Listenpunkt';

  @override
  String get blockChecklistItem => 'Aufgabe';

  @override
  String get editorSlashHint =>
      'Tippe / für einen Block oder schreib einfach los';

  @override
  String get blockDivider => 'Trennlinie';

  @override
  String get blockTable => 'Tabelle';

  @override
  String get blockRemove => 'Entfernen';

  @override
  String get blockUnknown => 'Dieser Teil braucht eine neuere Version der App.';

  @override
  String get formatCode => 'Code';

  @override
  String get blockCode => 'Codeblock';

  @override
  String get codeTitle => 'Code';

  @override
  String get codeLanguage => 'Sprache';

  @override
  String get codeLanguageNone => 'Reiner Text';

  @override
  String get codeHint => 'Schreib oder füge hier Code ein';

  @override
  String get codeIndent => 'Einrücken';

  @override
  String get codeOutdent => 'Ausrücken';

  @override
  String get codeCopy => 'Code kopieren';

  @override
  String get codeCopied => 'Kopiert';

  @override
  String get codeEdit => 'Code bearbeiten';

  @override
  String get codeEmpty => 'Ein leerer Codeblock';

  @override
  String codeLabelIn(String language) {
    return 'Code, $language';
  }

  @override
  String codeUseForNew(String language) {
    return '$language für neue Codeblöcke hier verwenden';
  }

  @override
  String get codeFormat => 'Formatieren (Strg+S speichert auch)';

  @override
  String codeNotFormatted(String error) {
    return 'Nicht formatiert: $error';
  }

  @override
  String get codeSave => 'Speichern';

  @override
  String get codeDiscardTitle => 'Änderungen verwerfen?';

  @override
  String get codeDiscard => 'Verwerfen';

  @override
  String get codeKeep => 'Weiterschreiben';

  @override
  String get editorOutline => 'Inhalt';
}
