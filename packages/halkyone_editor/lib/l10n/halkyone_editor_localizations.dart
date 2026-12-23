import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'halkyone_editor_localizations_de.dart';
import 'halkyone_editor_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of HalkyonEditorLocalizations
/// returned by `HalkyonEditorLocalizations.of(context)`.
///
/// Applications need to include `HalkyonEditorLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/halkyone_editor_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: HalkyonEditorLocalizations.localizationsDelegates,
///   supportedLocales: HalkyonEditorLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the HalkyonEditorLocalizations.supportedLocales
/// property.
abstract class HalkyonEditorLocalizations {
  HalkyonEditorLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static HalkyonEditorLocalizations of(BuildContext context) {
    return Localizations.of<HalkyonEditorLocalizations>(
      context,
      HalkyonEditorLocalizations,
    )!;
  }

  static const LocalizationsDelegate<HalkyonEditorLocalizations> delegate =
      _HalkyonEditorLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('en', 'GB'),
    Locale('en', 'US'),
  ];

  /// No description provided for @formatAlignLeft.
  ///
  /// In en, this message translates to:
  /// **'Align left'**
  String get formatAlignLeft;

  /// No description provided for @formatAlignCenter.
  ///
  /// In en, this message translates to:
  /// **'Centre'**
  String get formatAlignCenter;

  /// No description provided for @formatAlignRight.
  ///
  /// In en, this message translates to:
  /// **'Align right'**
  String get formatAlignRight;

  /// No description provided for @formatBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get formatBold;

  /// No description provided for @formatItalic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get formatItalic;

  /// No description provided for @formatUnderline.
  ///
  /// In en, this message translates to:
  /// **'Underline'**
  String get formatUnderline;

  /// No description provided for @formatSuperscript.
  ///
  /// In en, this message translates to:
  /// **'Superscript'**
  String get formatSuperscript;

  /// No description provided for @formatSubscript.
  ///
  /// In en, this message translates to:
  /// **'Subscript'**
  String get formatSubscript;

  /// No description provided for @formatLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get formatLink;

  /// No description provided for @linkTitle.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get linkTitle;

  /// No description provided for @linkText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get linkText;

  /// No description provided for @linkAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get linkAddress;

  /// No description provided for @linkAddressHint.
  ///
  /// In en, this message translates to:
  /// **'https://…'**
  String get linkAddressHint;

  /// No description provided for @linkSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get linkSave;

  /// No description provided for @linkRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get linkRemove;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @editorInsert.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get editorInsert;

  /// No description provided for @blockGroupText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get blockGroupText;

  /// No description provided for @blockGroupBlocks.
  ///
  /// In en, this message translates to:
  /// **'Blocks'**
  String get blockGroupBlocks;

  /// No description provided for @blockGroupMedia.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get blockGroupMedia;

  /// No description provided for @blockHeading.
  ///
  /// In en, this message translates to:
  /// **'Heading {level}'**
  String blockHeading(int level);

  /// The kind of block that is a plain paragraph, in Turn into.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get blockText;

  /// Title of the menu of a block: Turn into, Duplicate, Move up and down, Delete (Halkyon's ADR 0076).
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get blockActions;

  /// The button at the end of a phone's format bar hiding the keyboard
  ///
  /// In en, this message translates to:
  /// **'Hide the keyboard'**
  String get editorHideKeyboard;

  /// The same button while a list shows in the keyboard's place: closes it, bringing the keyboard back
  ///
  /// In en, this message translates to:
  /// **'Back to the keyboard'**
  String get editorBackToKeyboard;

  /// The format bar's button opening the block's menu.
  ///
  /// In en, this message translates to:
  /// **'Turn into, move or duplicate'**
  String get blockActionsTooltip;

  /// No description provided for @blockTurnInto.
  ///
  /// In en, this message translates to:
  /// **'Turn into'**
  String get blockTurnInto;

  /// No description provided for @blockDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get blockDuplicate;

  /// No description provided for @blockMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get blockMoveUp;

  /// No description provided for @blockMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get blockMoveDown;

  /// No description provided for @blockDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get blockDelete;

  /// The + beside a block under the mouse, as Notion's (Halkyon's ADR 0076, D1).
  ///
  /// In en, this message translates to:
  /// **'Click to add below\nAlt-click to add above'**
  String get blockAddTooltip;

  /// The ⠿ beside a block under the mouse, as Notion's.
  ///
  /// In en, this message translates to:
  /// **'Drag to move\nClick or Ctrl+/ for the menu'**
  String get blockDragTooltip;

  /// No description provided for @blockBulletedList.
  ///
  /// In en, this message translates to:
  /// **'Bulleted list'**
  String get blockBulletedList;

  /// No description provided for @blockNumberedList.
  ///
  /// In en, this message translates to:
  /// **'Numbered list'**
  String get blockNumberedList;

  /// No description provided for @blockChecklist.
  ///
  /// In en, this message translates to:
  /// **'Checklist'**
  String get blockChecklist;

  /// No description provided for @blockQuote.
  ///
  /// In en, this message translates to:
  /// **'Quote'**
  String get blockQuote;

  /// No description provided for @blockListItem.
  ///
  /// In en, this message translates to:
  /// **'List item'**
  String get blockListItem;

  /// No description provided for @blockChecklistItem.
  ///
  /// In en, this message translates to:
  /// **'To-do'**
  String get blockChecklistItem;

  /// No description provided for @editorSlashHint.
  ///
  /// In en, this message translates to:
  /// **'Type / to insert a block, or just start typing'**
  String get editorSlashHint;

  /// No description provided for @blockDivider.
  ///
  /// In en, this message translates to:
  /// **'Divider'**
  String get blockDivider;

  /// No description provided for @blockTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get blockTable;

  /// No description provided for @blockRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get blockRemove;

  /// No description provided for @blockUnknown.
  ///
  /// In en, this message translates to:
  /// **'This part needs a newer version of the app.'**
  String get blockUnknown;

  /// No description provided for @formatCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get formatCode;

  /// No description provided for @blockCode.
  ///
  /// In en, this message translates to:
  /// **'Code block'**
  String get blockCode;

  /// No description provided for @codeTitle.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get codeTitle;

  /// No description provided for @codeLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get codeLanguage;

  /// No description provided for @codeLanguageNone.
  ///
  /// In en, this message translates to:
  /// **'Plain text'**
  String get codeLanguageNone;

  /// No description provided for @codeHint.
  ///
  /// In en, this message translates to:
  /// **'Write or paste code here'**
  String get codeHint;

  /// No description provided for @codeIndent.
  ///
  /// In en, this message translates to:
  /// **'Indent'**
  String get codeIndent;

  /// No description provided for @codeOutdent.
  ///
  /// In en, this message translates to:
  /// **'Outdent'**
  String get codeOutdent;

  /// No description provided for @codeCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get codeCopy;

  /// No description provided for @codeCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get codeCopied;

  /// No description provided for @codeEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit code'**
  String get codeEdit;

  /// No description provided for @codeEmpty.
  ///
  /// In en, this message translates to:
  /// **'An empty code block'**
  String get codeEmpty;

  /// No description provided for @codeLabelIn.
  ///
  /// In en, this message translates to:
  /// **'Code, {language}'**
  String codeLabelIn(String language);

  /// Offered on the code screen once another language is chosen: new code blocks where this one is written (a studyset and its topics) start in it.
  ///
  /// In en, this message translates to:
  /// **'Use {language} for new code blocks here'**
  String codeUseForNew(String language);

  /// The code screen's button laying the code out in its language, as Ctrl+S does before saving.
  ///
  /// In en, this message translates to:
  /// **'Format (Ctrl+S saves too)'**
  String get codeFormat;

  /// Under the code screen's buttons when its code doesn't parse: the formatter's message, saying where.
  ///
  /// In en, this message translates to:
  /// **'Not formatted: {error}'**
  String codeNotFormatted(String error);

  /// No description provided for @codeSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get codeSave;

  /// No description provided for @codeDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard the changes?'**
  String get codeDiscardTitle;

  /// No description provided for @codeDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get codeDiscard;

  /// No description provided for @codeKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep writing'**
  String get codeKeep;

  /// What a screen reader names the outline of a page's headings beside its text, as Notion's (the developer's, 19 Dec 2026).
  ///
  /// In en, this message translates to:
  /// **'Contents'**
  String get editorOutline;
}

class _HalkyonEditorLocalizationsDelegate
    extends LocalizationsDelegate<HalkyonEditorLocalizations> {
  const _HalkyonEditorLocalizationsDelegate();

  @override
  Future<HalkyonEditorLocalizations> load(Locale locale) {
    return SynchronousFuture<HalkyonEditorLocalizations>(
      lookupHalkyonEditorLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_HalkyonEditorLocalizationsDelegate old) => false;
}

HalkyonEditorLocalizations lookupHalkyonEditorLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'en':
      {
        switch (locale.countryCode) {
          case 'GB':
            return HalkyonEditorLocalizationsEnGb();
          case 'US':
            return HalkyonEditorLocalizationsEnUs();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return HalkyonEditorLocalizationsDe();
    case 'en':
      return HalkyonEditorLocalizationsEn();
  }

  throw FlutterError(
    'HalkyonEditorLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
