import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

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

  /// The app's name, e.g. in the window title and the rail's logo.
  ///
  /// In en, this message translates to:
  /// **'Halkyon'**
  String get appTitle;

  /// No description provided for @launchProduct.
  ///
  /// In en, this message translates to:
  /// **'Halkyon'**
  String get launchProduct;

  /// No description provided for @shellTabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get shellTabHome;

  /// No description provided for @shellTabLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get shellTabLibrary;

  /// No description provided for @shellTabExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get shellTabExplore;

  /// No description provided for @shellTabProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get shellTabProfile;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTitle;

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryTitle;

  /// The Library's button and sheet creating a studyset or a course
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get libraryCreate;

  /// No description provided for @libraryCreateStudysetTile.
  ///
  /// In en, this message translates to:
  /// **'Studyset'**
  String get libraryCreateStudysetTile;

  /// No description provided for @libraryCreateCourseTile.
  ///
  /// In en, this message translates to:
  /// **'Course'**
  String get libraryCreateCourseTile;

  /// No description provided for @libraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No studysets yet'**
  String get libraryEmpty;

  /// An empty library while this device's first sync brings the person's studysets.
  ///
  /// In en, this message translates to:
  /// **'Your library is on its way from {instance}…'**
  String libraryOnItsWay(String instance);

  /// No description provided for @libraryUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read your studysets.'**
  String get libraryUnreadable;

  /// No description provided for @libraryArchivedSection.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get libraryArchivedSection;

  /// No description provided for @librarySearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get librarySearchTooltip;

  /// No description provided for @librarySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search studysets'**
  String get librarySearchHint;

  /// The Library's chip while only the studysets with something to study now show, which a pull down asks for; tapped, everything shows again
  ///
  /// In en, this message translates to:
  /// **'To study'**
  String get libraryToStudy;

  /// Tooltip of the × on the Library's To study chip
  ///
  /// In en, this message translates to:
  /// **'Show everything'**
  String get libraryToStudyClear;

  /// The Library narrowed to what is to study, when nothing is
  ///
  /// In en, this message translates to:
  /// **'Nothing to study right now'**
  String get libraryToStudyNone;

  /// What the strip above the Library says while it is pulled down, not far enough yet
  ///
  /// In en, this message translates to:
  /// **'Pull down for what\'s to study'**
  String get libraryPullToStudy;

  /// What the strip above the Library says once letting go shows only what is to study
  ///
  /// In en, this message translates to:
  /// **'Release for what\'s to study'**
  String get libraryReleaseToStudy;

  /// What the strip above the narrowed Library says while it is pulled down, not far enough yet
  ///
  /// In en, this message translates to:
  /// **'Pull down for everything'**
  String get libraryPullForEverything;

  /// What the strip above the narrowed Library says once letting go shows everything again
  ///
  /// In en, this message translates to:
  /// **'Release for everything'**
  String get libraryReleaseForEverything;

  /// No description provided for @librarySearchNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No studysets match your search'**
  String get librarySearchNoMatches;

  /// No description provided for @libraryStudysetArchived.
  ///
  /// In en, this message translates to:
  /// **'Studyset archived'**
  String get libraryStudysetArchived;

  /// No description provided for @libraryStudysetUnarchived.
  ///
  /// In en, this message translates to:
  /// **'Studyset unarchived'**
  String get libraryStudysetUnarchived;

  /// No description provided for @libraryStudysetDeleted.
  ///
  /// In en, this message translates to:
  /// **'Moved to Recently deleted'**
  String get libraryStudysetDeleted;

  /// No description provided for @libraryDeletedSection.
  ///
  /// In en, this message translates to:
  /// **'Recently deleted'**
  String get libraryDeletedSection;

  /// No description provided for @libraryDeletedNote.
  ///
  /// In en, this message translates to:
  /// **'Deleted studysets are kept for 14 days, with everything inside them. After that, they are deleted for good.'**
  String get libraryDeletedNote;

  /// No description provided for @libraryDeletedDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Deleted for good soon} =1{1 day left} other{{days} days left}}'**
  String libraryDeletedDaysLeft(int days);

  /// No description provided for @libraryRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get libraryRestore;

  /// No description provided for @libraryDeleteNow.
  ///
  /// In en, this message translates to:
  /// **'Delete now'**
  String get libraryDeleteNow;

  /// No description provided for @libraryStudysetRestored.
  ///
  /// In en, this message translates to:
  /// **'Studyset restored'**
  String get libraryStudysetRestored;

  /// No description provided for @libraryDeleteForGoodTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete for good?'**
  String get libraryDeleteForGoodTitle;

  /// No description provided for @libraryDeleteForGoodMessage.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is deleted with everything inside it and all their cards, on all your devices. This can\'t be undone.'**
  String libraryDeleteForGoodMessage(String title);

  /// No description provided for @libraryDeleteForGoodConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete for good'**
  String get libraryDeleteForGoodConfirm;

  /// A snack bar when deleting a studyset for good, which left Recently deleted at once, failed and it shows there again.
  ///
  /// In en, this message translates to:
  /// **'“{title}” couldn\'t be deleted. It\'s back in Recently deleted.'**
  String libraryDeleteForGoodFailed(String title);

  /// No description provided for @studysetSheetCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create studyset'**
  String get studysetSheetCreateTitle;

  /// No description provided for @studysetSheetEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit studyset'**
  String get studysetSheetEditTitle;

  /// No description provided for @studysetSheetCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get studysetSheetCreate;

  /// No description provided for @studysetSheetSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get studysetSheetSave;

  /// No description provided for @studysetSheetTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get studysetSheetTitleLabel;

  /// No description provided for @studysetSheetSecondaryLabel.
  ///
  /// In en, this message translates to:
  /// **'Secondary title'**
  String get studysetSheetSecondaryLabel;

  /// No description provided for @studysetSheetSecondaryHelper.
  ///
  /// In en, this message translates to:
  /// **'Shown as a small label above the title on cards and the studyset\'s header. Paths use it to label tiers (Challenge, Milestone, Lesson).'**
  String get studysetSheetSecondaryHelper;

  /// No description provided for @studysetSheetColor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get studysetSheetColor;

  /// No description provided for @studysetSheetDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get studysetSheetDiscardTitle;

  /// No description provided for @studysetSheetDiscardMessage.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes to this studyset. Discard them and close the form?'**
  String get studysetSheetDiscardMessage;

  /// No description provided for @studysetSheetDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get studysetSheetDiscardConfirm;

  /// No description provided for @studysetCountFlashcards.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 flashcard} other{{count} flashcards}}'**
  String studysetCountFlashcards(int count);

  /// No description provided for @studysetCountNotes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 note} other{{count} notes}}'**
  String studysetCountNotes(int count);

  /// No description provided for @studysetCountFiles.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file} other{{count} files}}'**
  String studysetCountFiles(int count);

  /// No description provided for @libraryRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get libraryRefresh;

  /// No description provided for @libraryOptions.
  ///
  /// In en, this message translates to:
  /// **'Library options'**
  String get libraryOptions;

  /// The library's menu: selects several studysets, to delete them together
  ///
  /// In en, this message translates to:
  /// **'Select studysets'**
  String get librarySelect;

  /// The library's title while studysets are being selected
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String librarySelected(int count);

  /// No description provided for @librarySelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all shown'**
  String get librarySelectAll;

  /// No description provided for @librarySelectEnd.
  ///
  /// In en, this message translates to:
  /// **'Stop selecting'**
  String get librarySelectEnd;

  /// No description provided for @librarySelectDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the selected'**
  String get librarySelectDelete;

  /// No description provided for @libraryDeleteSeveralTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 studyset?} other{Delete {count} studysets?}}'**
  String libraryDeleteSeveralTitle(int count);

  /// The title where none of the studysets selected is the person's to delete
  ///
  /// In en, this message translates to:
  /// **'Nothing to delete'**
  String get libraryDeleteSeveralNone;

  /// No description provided for @libraryDeleteSeveralNotEmpty.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 of them isn\'t empty. It comes first in its list, with what it holds.} other{{count} of them aren\'t empty. They come first in their list, with what they hold.}}'**
  String libraryDeleteSeveralNotEmpty(int count);

  /// Heads the shared studysets the person owns
  ///
  /// In en, this message translates to:
  /// **'Deleted for everyone, for good ({count})'**
  String libraryDeleteSeveralForEveryone(int count);

  /// No description provided for @libraryDeleteSeveralForEveryoneNote.
  ///
  /// In en, this message translates to:
  /// **'You share these, with people or with an agent. They go at once from every member\'s library, with everything in them and everyone\'s progress. This can\'t be undone.'**
  String get libraryDeleteSeveralForEveryoneNote;

  /// No description provided for @libraryDeleteSeveralRecoverable.
  ///
  /// In en, this message translates to:
  /// **'Moved to Recently deleted ({count})'**
  String libraryDeleteSeveralRecoverable(int count);

  /// No description provided for @libraryDeleteSeveralNotYours.
  ///
  /// In en, this message translates to:
  /// **'Not yours to delete ({count})'**
  String libraryDeleteSeveralNotYours(int count);

  /// No description provided for @libraryDeleteSeveralNotYoursNote.
  ///
  /// In en, this message translates to:
  /// **'Someone else owns these, so they stay. You can leave one from its Share.'**
  String get libraryDeleteSeveralNotYoursNote;

  /// No description provided for @libraryDeleteSeveralTopics.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 topic} other{{count} topics}}'**
  String libraryDeleteSeveralTopics(int count);

  /// How many practice scenarios and environments a studyset holds
  ///
  /// In en, this message translates to:
  /// **'{count} for practice'**
  String libraryDeleteSeveralPractice(int count);

  /// No description provided for @libraryDeleteSeveralCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get libraryDeleteSeveralCancel;

  /// No description provided for @libraryDeleteSeveralUnread.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check what the studysets hold, so nothing was deleted. Try again.'**
  String get libraryDeleteSeveralUnread;

  /// No description provided for @libraryDeletedSeveral.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 studyset moved to Recently deleted} other{{count} studysets moved to Recently deleted}}'**
  String libraryDeletedSeveral(int count);

  /// No description provided for @libraryDeletedSeveralForEveryone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 studyset deleted} other{{count} studysets deleted}}'**
  String libraryDeletedSeveralForEveryone(int count);

  /// No description provided for @libraryDeleteSeveralFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 studyset couldn\'t be deleted: {titles}} other{{count} studysets couldn\'t be deleted: {titles}}}'**
  String libraryDeleteSeveralFailed(int count, String titles);

  /// No description provided for @libraryAbout.
  ///
  /// In en, this message translates to:
  /// **'About the library'**
  String get libraryAbout;

  /// No description provided for @libraryAbout1Title.
  ///
  /// In en, this message translates to:
  /// **'Studysets'**
  String get libraryAbout1Title;

  /// No description provided for @libraryAbout1.
  ///
  /// In en, this message translates to:
  /// **'Everything you learn lives in studysets: learning paths, flashcards, notes and files. A studyset can hold topics, studysets of its own, as deep as you need, and studying it takes in everything inside.'**
  String get libraryAbout1;

  /// No description provided for @libraryAbout2Title.
  ///
  /// In en, this message translates to:
  /// **'Shelves'**
  String get libraryAbout2Title;

  /// No description provided for @libraryAbout2.
  ///
  /// In en, this message translates to:
  /// **'Your favourites come first, then what you studied or changed in the last week, the last month and before. Courses stand among your studysets. Narrow the shelves to studysets or courses, to a subject or to whose sets they are, or pull down from the top to see only what has something to study now.'**
  String get libraryAbout2;

  /// No description provided for @libraryAbout3Title.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get libraryAbout3Title;

  /// No description provided for @libraryAbout3.
  ///
  /// In en, this message translates to:
  /// **'Each studyset is private: encrypted on your devices, read by you alone until you share it with people. Archived studysets wait at the end, deleted ones in Recently deleted for 14 days.'**
  String get libraryAbout3;

  /// No description provided for @libraryImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get libraryImport;

  /// The Library's menu entry taking the files this device lacks from an archive picked, by their SHA-256 (the developer's, 21 Nov 2026).
  ///
  /// In en, this message translates to:
  /// **'Add missing files'**
  String get libraryMissingFiles;

  /// No description provided for @libraryMissingFilesHint.
  ///
  /// In en, this message translates to:
  /// **'The files this device lacks, from a Halkyon archive'**
  String get libraryMissingFilesHint;

  /// Said once Add missing files took what an archive holds of the files this device lacked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{The archive holds none of the files missing here.} =1{Added 1 missing file.} other{Added {count} missing files.}}'**
  String libraryMissingFilesAdded(int count);

  /// No description provided for @libraryImportAnkiHint.
  ///
  /// In en, this message translates to:
  /// **'Becomes a studyset of its own, from an .apkg or .colpkg file'**
  String get libraryImportAnkiHint;

  /// No description provided for @libraryImportArchive.
  ///
  /// In en, this message translates to:
  /// **'Halkyon archive'**
  String get libraryImportArchive;

  /// No description provided for @libraryImportArchiveHint.
  ///
  /// In en, this message translates to:
  /// **'A studyset with everything in it and its progress, from a .zip file'**
  String get libraryImportArchiveHint;

  /// No description provided for @archiveFileType.
  ///
  /// In en, this message translates to:
  /// **'Halkyon archive'**
  String get archiveFileType;

  /// No description provided for @archiveImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import archive'**
  String get archiveImportTitle;

  /// No description provided for @archiveImportReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the archive…'**
  String get archiveImportReading;

  /// No description provided for @archiveImportHolds.
  ///
  /// In en, this message translates to:
  /// **'“{title}” holds:'**
  String archiveImportHolds(String title);

  /// No description provided for @archiveCountStudysets.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 studyset} other{{count} studysets}}'**
  String archiveCountStudysets(int count);

  /// No description provided for @archiveCountReviews.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 review} other{{count} reviews}}'**
  String archiveCountReviews(int count);

  /// No description provided for @archiveImportConfirm.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get archiveImportConfirm;

  /// No description provided for @archiveImported.
  ///
  /// In en, this message translates to:
  /// **'Imported: {cards} and {reviews}.'**
  String archiveImported(String cards, String reviews);

  /// No description provided for @archiveImportMissingEntries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 word isn\'t} other{{count} words aren\'t}} in this instance\'s dictionary and stayed out.'**
  String archiveImportMissingEntries(int count);

  /// No description provided for @archiveImportCardsThere.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 flashcard was} other{{count} flashcards were}} there already and stayed as {count, plural, =1{it is} other{they are}}.'**
  String archiveImportCardsThere(int count);

  /// No description provided for @archiveNotAnArchive.
  ///
  /// In en, this message translates to:
  /// **'This file isn\'t a Halkyon archive.'**
  String get archiveNotAnArchive;

  /// No description provided for @archiveNewerFormat.
  ///
  /// In en, this message translates to:
  /// **'This archive comes from a newer version of the app. Update the app to import it.'**
  String get archiveNewerFormat;

  /// No description provided for @archiveUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This archive can\'t be read.'**
  String get archiveUnreadable;

  /// No description provided for @archiveImportBrokeOff.
  ///
  /// In en, this message translates to:
  /// **'The import broke off. Check the connection and try again.'**
  String get archiveImportBrokeOff;

  /// No description provided for @archiveImportLibraryHolds.
  ///
  /// In en, this message translates to:
  /// **'A library of {count, plural, =1{1 studyset} other{{count} studysets}}, holding:'**
  String archiveImportLibraryHolds(int count);

  /// No description provided for @archiveImportLibraryAt.
  ///
  /// In en, this message translates to:
  /// **'Studyset {at} of {total}: {title}'**
  String archiveImportLibraryAt(int at, int total, String title);

  /// No description provided for @archiveImportedLibrary.
  ///
  /// In en, this message translates to:
  /// **'Imported {studysets}: {cards} and {reviews}.'**
  String archiveImportedLibrary(String studysets, String cards, String reviews);

  /// No description provided for @archiveImportKeptBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 studyset imported before it was kept.} other{{count} studysets imported before it were kept.}}'**
  String archiveImportKeptBefore(int count);

  /// No description provided for @importAbortedKept.
  ///
  /// In en, this message translates to:
  /// **'Import aborted: {count, plural, =1{1 studyset imported before was kept.} other{{count} studysets imported before were kept.}}'**
  String importAbortedKept(int count);

  /// No description provided for @settingsBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get settingsBackup;

  /// No description provided for @libraryExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export library'**
  String get libraryExportTitle;

  /// No description provided for @settingsExportLibrarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every studyset as one archive, to import again: a backup, or a move to another account or instance.'**
  String get settingsExportLibrarySubtitle;

  /// No description provided for @libraryExportExplained.
  ///
  /// In en, this message translates to:
  /// **'Every studyset in your library, archived ones too, goes into one archive. The Library\'s Import › Halkyon archive takes it back.'**
  String get libraryExportExplained;

  /// No description provided for @libraryExported.
  ///
  /// In en, this message translates to:
  /// **'Exported {count, plural, =1{1 studyset} other{{count} studysets}} as one archive (.zip).'**
  String libraryExported(int count);

  /// No description provided for @libraryExportLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 studyset was left out, as files it needs aren\'t on this device:} other{{count} studysets were left out, as files they need aren\'t on this device:}} {titles}. Connect to the internet and export each on its own.'**
  String libraryExportLeftOut(int count, String titles);

  /// No description provided for @libraryRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get libraryRetry;

  /// No description provided for @studysetNoContent.
  ///
  /// In en, this message translates to:
  /// **'No content yet'**
  String get studysetNoContent;

  /// No description provided for @studysetEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get studysetEmpty;

  /// No description provided for @studysetActionReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get studysetActionReview;

  /// No description provided for @studysetActionStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get studysetActionStudy;

  /// No description provided for @studysetActionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add content'**
  String get studysetActionAdd;

  /// No description provided for @studysetArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get studysetArchived;

  /// No description provided for @studysetFavorite.
  ///
  /// In en, this message translates to:
  /// **'Add to favourites'**
  String get studysetFavorite;

  /// No description provided for @studysetUnfavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get studysetUnfavorite;

  /// A studyset's menu, for one in Japanese or Chinese: adds furigana or pinyin to its cards' hints that have none
  ///
  /// In en, this message translates to:
  /// **'Add readings to hints'**
  String get hintReadingsMenu;

  /// Title of the sheet adding readings to a studyset's hints
  ///
  /// In en, this message translates to:
  /// **'Add readings to hints'**
  String get hintReadingsTitle;

  /// What adding readings to hints does, before it starts
  ///
  /// In en, this message translates to:
  /// **'Hints without readings get them over their Japanese or Chinese: furigana, or pinyin. A sentence from Tatoeba takes the readings Tatoeba transcribed; any other the readings of the dictionary\'s words, which can be wrong, so all are marked as not reviewed. Sentences are looked up in the dictionary on this device, so their text never leaves it. Hints with readings stay as they are.'**
  String get hintReadingsExplanation;

  /// Adding readings to a whole studyset's hints: its topics' too
  ///
  /// In en, this message translates to:
  /// **'Its topics\' hints get them too.'**
  String get hintReadingsTopicsToo;

  /// Adding readings from the card browser: only the cards it shows, with their number
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Only the card shown gets them.} other{Only the {count} cards shown get them.}}'**
  String hintReadingsOnlyShown(int count);

  /// Leads the sheet offering, once, to add readings to a Japanese or Chinese studyset's hints
  ///
  /// In en, this message translates to:
  /// **'Some of this studyset\'s hints have no readings yet.'**
  String get hintReadingsOffer;

  /// Closes the offer to add readings to hints; it isn't made again
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get hintReadingsLater;

  /// Starts adding readings to a studyset's hints
  ///
  /// In en, this message translates to:
  /// **'Add readings'**
  String get hintReadingsStart;

  /// How far adding readings to hints has come
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} hints'**
  String hintReadingsProgress(int done, int total);

  /// What adding readings to hints came to: how many got readings, how many of them from Tatoeba and how many made from the dictionary's words
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Readings added to 1 hint: {tatoeba} from Tatoeba, {automatic} automatic.} other{Readings added to {count} hints: {tatoeba} from Tatoeba, {automatic} automatic.}}'**
  String hintReadingsAdded(int count, int tatoeba, int automatic);

  /// After hintReadingsAdded: how many hints got no readings (they had some, or hold no Japanese or Chinese the dictionary knows)
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 had none to add.} other{{count} had none to add.}}'**
  String hintReadingsNone(int count);

  /// Adding readings to hints found none to add
  ///
  /// In en, this message translates to:
  /// **'No hint needed readings: they have them already, or hold no Japanese or Chinese the dictionary knows.'**
  String get hintReadingsNothing;

  /// Adding readings to hints stopped with an error (the instance out of reach)
  ///
  /// In en, this message translates to:
  /// **'Readings couldn\'t be added. Those added so far stay; try again.'**
  String get hintReadingsFailed;

  /// No description provided for @studysetByYou.
  ///
  /// In en, this message translates to:
  /// **'By you'**
  String get studysetByYou;

  /// No description provided for @studysetByAuthor.
  ///
  /// In en, this message translates to:
  /// **'By {author}'**
  String studysetByAuthor(String author);

  /// No description provided for @studysetByOthers.
  ///
  /// In en, this message translates to:
  /// **'A copy'**
  String get studysetByOthers;

  /// No description provided for @studysetVisibilityPrivate.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get studysetVisibilityPrivate;

  /// No description provided for @studysetVisibilityPublic.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get studysetVisibilityPublic;

  /// No description provided for @studysetOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get studysetOptions;

  /// No description provided for @studysetBibliography.
  ///
  /// In en, this message translates to:
  /// **'Bibliography'**
  String get studysetBibliography;

  /// No description provided for @studysetMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get studysetMenuEdit;

  /// No description provided for @studysetMenuArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get studysetMenuArchive;

  /// No description provided for @studysetMenuUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get studysetMenuUnarchive;

  /// No description provided for @studysetMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get studysetMenuDelete;

  /// No description provided for @studysetMenuMove.
  ///
  /// In en, this message translates to:
  /// **'Move to…'**
  String get studysetMenuMove;

  /// No description provided for @studysetTabFlashcards.
  ///
  /// In en, this message translates to:
  /// **'Flashcards'**
  String get studysetTabFlashcards;

  /// No description provided for @studysetTabNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get studysetTabNotes;

  /// No description provided for @studysetTabPaths.
  ///
  /// In en, this message translates to:
  /// **'Paths'**
  String get studysetTabPaths;

  /// No description provided for @studysetCreatePath.
  ///
  /// In en, this message translates to:
  /// **'Create a path'**
  String get studysetCreatePath;

  /// No description provided for @pathImportMenu.
  ///
  /// In en, this message translates to:
  /// **'Import a path (JSON)'**
  String get pathImportMenu;

  /// No description provided for @pathImportFileType.
  ///
  /// In en, this message translates to:
  /// **'Learning path (JSON)'**
  String get pathImportFileType;

  /// No description provided for @pathImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported \"{title}\" with 1 step.} other{Imported \"{title}\" with {count} steps.}}'**
  String pathImported(String title, int count);

  /// No description provided for @pathImportSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 block was left out: images and animations aren\'t imported.} other{{count} blocks were left out: images and animations aren\'t imported.}}'**
  String pathImportSkipped(int count);

  /// No description provided for @pathImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t import this file. {reason}'**
  String pathImportFailed(String reason);

  /// No description provided for @pathImportFileFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t import {file}. {reason}'**
  String pathImportFileFailed(String file, String reason);

  /// No description provided for @pathImportReading.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Reading the file…} other{Reading {count} files…}}'**
  String pathImportReading(int count);

  /// No description provided for @pathImportStoring.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Importing “{title}”…} other{Importing path {index} of {count}: “{title}”…}}'**
  String pathImportStoring(int index, int count, String title);

  /// No description provided for @pathsImported.
  ///
  /// In en, this message translates to:
  /// **'{steps, plural, =0{Imported {count} paths without steps.} =1{Imported {count} paths with 1 step.} other{Imported {count} paths with {steps} steps.}}'**
  String pathsImported(int count, int steps);

  /// No description provided for @pathImportUnreadable.
  ///
  /// In en, this message translates to:
  /// **'It isn\'t text in UTF-8.'**
  String get pathImportUnreadable;

  /// No description provided for @pathsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No paths yet'**
  String get pathsEmpty;

  /// No description provided for @pathsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'A path leads through a lesson, step by step. Use \"Add material → Create a path\" to write one, or \"⋮ → Import content\" to import one.'**
  String get pathsEmptyHint;

  /// No description provided for @pathOptions.
  ///
  /// In en, this message translates to:
  /// **'Path options'**
  String get pathOptions;

  /// No description provided for @pathEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get pathEdit;

  /// No description provided for @pathResetProgress.
  ///
  /// In en, this message translates to:
  /// **'Reset progress'**
  String get pathResetProgress;

  /// No description provided for @pathProgressReset.
  ///
  /// In en, this message translates to:
  /// **'Progress reset'**
  String get pathProgressReset;

  /// No description provided for @pathResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset progress?'**
  String get pathResetTitle;

  /// No description provided for @pathResetMessage.
  ///
  /// In en, this message translates to:
  /// **'All your progress through this path will be cleared. You can undo this for a few seconds.'**
  String get pathResetMessage;

  /// No description provided for @pathResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get pathResetConfirm;

  /// No description provided for @pathDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get pathDelete;

  /// No description provided for @pathDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete path?'**
  String get pathDeleteTitle;

  /// No description provided for @pathDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'This path and its steps will be removed from the studyset. You can undo this for a few seconds.'**
  String get pathDeleteMessage;

  /// No description provided for @pathDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get pathDeleteConfirm;

  /// No description provided for @pathDeleted.
  ///
  /// In en, this message translates to:
  /// **'Path deleted'**
  String get pathDeleted;

  /// No description provided for @pathCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New path'**
  String get pathCreateTitle;

  /// No description provided for @pathCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get pathCreate;

  /// No description provided for @pathTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get pathTitleLabel;

  /// No description provided for @pathSecondaryTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Secondary title'**
  String get pathSecondaryTitleLabel;

  /// No description provided for @pathSecondaryTitleHint.
  ///
  /// In en, this message translates to:
  /// **'E.g. the title in the language you learn'**
  String get pathSecondaryTitleHint;

  /// No description provided for @pathEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit path'**
  String get pathEditTitle;

  /// No description provided for @pathDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get pathDescription;

  /// No description provided for @pathAddDescription.
  ///
  /// In en, this message translates to:
  /// **'Add a description'**
  String get pathAddDescription;

  /// No description provided for @pathDescriptionEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Path description'**
  String get pathDescriptionEditTitle;

  /// No description provided for @pathAddTags.
  ///
  /// In en, this message translates to:
  /// **'Add tags'**
  String get pathAddTags;

  /// No description provided for @pathTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get pathTags;

  /// No description provided for @pathEditTags.
  ///
  /// In en, this message translates to:
  /// **'Edit tags'**
  String get pathEditTags;

  /// No description provided for @pathSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get pathSteps;

  /// No description provided for @pathStepsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No steps yet'**
  String get pathStepsEmpty;

  /// No description provided for @pathStepsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a step type to start writing the lesson.'**
  String get pathStepsEmptyHint;

  /// No description provided for @pathAddStep.
  ///
  /// In en, this message translates to:
  /// **'Add step'**
  String get pathAddStep;

  /// No description provided for @pathReorder.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get pathReorder;

  /// No description provided for @pathReorderDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get pathReorderDone;

  /// No description provided for @pathStepDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete step'**
  String get pathStepDelete;

  /// No description provided for @pathStepDeleted.
  ///
  /// In en, this message translates to:
  /// **'Step deleted'**
  String get pathStepDeleted;

  /// No description provided for @stepUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled step'**
  String get stepUntitled;

  /// No description provided for @stepKindInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get stepKindInfo;

  /// No description provided for @stepKindSingleChoice.
  ///
  /// In en, this message translates to:
  /// **'Single choice'**
  String get stepKindSingleChoice;

  /// No description provided for @stepKindMultipleChoice.
  ///
  /// In en, this message translates to:
  /// **'Multiple choice'**
  String get stepKindMultipleChoice;

  /// No description provided for @stepKindDragAndDrop.
  ///
  /// In en, this message translates to:
  /// **'Drag and drop'**
  String get stepKindDragAndDrop;

  /// No description provided for @stepKindFillInTheBlank.
  ///
  /// In en, this message translates to:
  /// **'Fill in the blank'**
  String get stepKindFillInTheBlank;

  /// No description provided for @stepEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit step'**
  String get stepEditTitle;

  /// No description provided for @stepTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get stepTitleHint;

  /// No description provided for @stepOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get stepOptions;

  /// No description provided for @stepOptionHint.
  ///
  /// In en, this message translates to:
  /// **'Option {number}'**
  String stepOptionHint(int number);

  /// No description provided for @stepAddOption.
  ///
  /// In en, this message translates to:
  /// **'Add option'**
  String get stepAddOption;

  /// No description provided for @stepRemoveOption.
  ///
  /// In en, this message translates to:
  /// **'Remove option'**
  String get stepRemoveOption;

  /// No description provided for @stepCorrectOption.
  ///
  /// In en, this message translates to:
  /// **'The right one'**
  String get stepCorrectOption;

  /// No description provided for @stepCorrectOptions.
  ///
  /// In en, this message translates to:
  /// **'Right ones'**
  String get stepCorrectOptions;

  /// No description provided for @stepCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get stepCategories;

  /// No description provided for @stepCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Category {number}'**
  String stepCategoryHint(int number);

  /// No description provided for @stepAddCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get stepAddCategory;

  /// No description provided for @stepRemoveCategory.
  ///
  /// In en, this message translates to:
  /// **'Remove category'**
  String get stepRemoveCategory;

  /// No description provided for @stepItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get stepItems;

  /// No description provided for @stepItemHint.
  ///
  /// In en, this message translates to:
  /// **'Item {number}'**
  String stepItemHint(int number);

  /// No description provided for @stepAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get stepAddItem;

  /// No description provided for @stepRemoveItem.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get stepRemoveItem;

  /// No description provided for @stepItemCategory.
  ///
  /// In en, this message translates to:
  /// **'Belongs to'**
  String get stepItemCategory;

  /// No description provided for @stepPassage.
  ///
  /// In en, this message translates to:
  /// **'Passage'**
  String get stepPassage;

  /// No description provided for @stepPassageHint.
  ///
  /// In en, this message translates to:
  /// **'Type ___ (three underscores) wherever a word should be dropped in.'**
  String get stepPassageHint;

  /// No description provided for @stepBlankHint.
  ///
  /// In en, this message translates to:
  /// **'Word for gap {number}'**
  String stepBlankHint(int number);

  /// No description provided for @stepIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Not ready to answer yet: fill in every field and choose what is right.'**
  String get stepIncomplete;

  /// No description provided for @stepFeedbackRight.
  ///
  /// In en, this message translates to:
  /// **'Feedback after a right answer'**
  String get stepFeedbackRight;

  /// No description provided for @stepFeedbackWrong.
  ///
  /// In en, this message translates to:
  /// **'Feedback after a wrong answer'**
  String get stepFeedbackWrong;

  /// No description provided for @stepFeedbackNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get stepFeedbackNone;

  /// No description provided for @sources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get sources;

  /// No description provided for @sourcesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 source} other{{count} sources}}'**
  String sourcesCount(int count);

  /// No description provided for @sourcesNone.
  ///
  /// In en, this message translates to:
  /// **'No sources cited yet.'**
  String get sourcesNone;

  /// No description provided for @sourcesEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit sources'**
  String get sourcesEdit;

  /// No description provided for @sourcesEditDone.
  ///
  /// In en, this message translates to:
  /// **'Done editing'**
  String get sourcesEditDone;

  /// No description provided for @sourceAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a source'**
  String get sourceAdd;

  /// No description provided for @sourceEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit source'**
  String get sourceEdit;

  /// No description provided for @sourceRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove source'**
  String get sourceRemove;

  /// No description provided for @sourceRemoved.
  ///
  /// In en, this message translates to:
  /// **'Source removed'**
  String get sourceRemoved;

  /// No description provided for @sourceSheetAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get sourceSheetAdd;

  /// No description provided for @sourceAuthors.
  ///
  /// In en, this message translates to:
  /// **'Authors'**
  String get sourceAuthors;

  /// No description provided for @sourceAuthorsHint.
  ///
  /// In en, this message translates to:
  /// **'Full names, one per line, e.g. Mark A. McDaniel'**
  String get sourceAuthorsHint;

  /// No description provided for @sourceYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get sourceYear;

  /// No description provided for @sourceYearHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 2014'**
  String get sourceYearHint;

  /// No description provided for @sourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get sourceTitle;

  /// No description provided for @sourceTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Title of the work'**
  String get sourceTitleHint;

  /// No description provided for @sourceContainer.
  ///
  /// In en, this message translates to:
  /// **'Published in'**
  String get sourceContainer;

  /// No description provided for @sourceContainerHint.
  ///
  /// In en, this message translates to:
  /// **'Journal, book or website it is part of, with pages'**
  String get sourceContainerHint;

  /// No description provided for @sourceContainerHelper.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for a work of its own, such as a book.'**
  String get sourceContainerHelper;

  /// No description provided for @sourcePublisher.
  ///
  /// In en, this message translates to:
  /// **'Publisher'**
  String get sourcePublisher;

  /// No description provided for @sourcePublisherHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Belknap Press'**
  String get sourcePublisherHint;

  /// No description provided for @sourceIsbn.
  ///
  /// In en, this message translates to:
  /// **'ISBN'**
  String get sourceIsbn;

  /// No description provided for @sourceIsbnHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 978-0-674-72901-8'**
  String get sourceIsbnHint;

  /// No description provided for @sourceUrl.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get sourceUrl;

  /// No description provided for @sourceUrlHint.
  ///
  /// In en, this message translates to:
  /// **'https://…'**
  String get sourceUrlHint;

  /// No description provided for @sourceImportedAs.
  ///
  /// In en, this message translates to:
  /// **'Imported as: {citation}'**
  String sourceImportedAs(String citation);

  /// No description provided for @sourceIsbnLine.
  ///
  /// In en, this message translates to:
  /// **'ISBN: {isbn}'**
  String sourceIsbnLine(String isbn);

  /// No description provided for @sourceAvailableAt.
  ///
  /// In en, this message translates to:
  /// **'Available at:'**
  String get sourceAvailableAt;

  /// No description provided for @sourceEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty reference'**
  String get sourceEmpty;

  /// No description provided for @sourceDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get sourceDiscardTitle;

  /// No description provided for @sourceDiscardMessage.
  ///
  /// In en, this message translates to:
  /// **'What you typed for this source will be lost.'**
  String get sourceDiscardMessage;

  /// No description provided for @sourceDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get sourceDiscardConfirm;

  /// No description provided for @sourceKind.
  ///
  /// In en, this message translates to:
  /// **'Kind of source'**
  String get sourceKind;

  /// No description provided for @sourceKindWork.
  ///
  /// In en, this message translates to:
  /// **'Book or article'**
  String get sourceKindWork;

  /// No description provided for @sourceKindWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get sourceKindWebsite;

  /// No description provided for @sourceKindVideo.
  ///
  /// In en, this message translates to:
  /// **'YouTube video'**
  String get sourceKindVideo;

  /// No description provided for @sourceWebsiteName.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get sourceWebsiteName;

  /// No description provided for @sourceWebsiteNameHint.
  ///
  /// In en, this message translates to:
  /// **'Its name, e.g. Wikipedia'**
  String get sourceWebsiteNameHint;

  /// No description provided for @sourcePageTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Title of the page'**
  String get sourcePageTitleHint;

  /// No description provided for @sourceChannel.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get sourceChannel;

  /// No description provided for @sourceChannelHint.
  ///
  /// In en, this message translates to:
  /// **'Who published it on YouTube'**
  String get sourceChannelHint;

  /// No description provided for @sourceVideoTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Title of the video'**
  String get sourceVideoTitleHint;

  /// No description provided for @sourceVideoLink.
  ///
  /// In en, this message translates to:
  /// **'Link to the video'**
  String get sourceVideoLink;

  /// No description provided for @sourceVideoLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not a link to a YouTube video'**
  String get sourceVideoLinkInvalid;

  /// No description provided for @sourcePlay.
  ///
  /// In en, this message translates to:
  /// **'Play video'**
  String get sourcePlay;

  /// No description provided for @stepConflict.
  ///
  /// In en, this message translates to:
  /// **'This step was changed differently on another device. Keep one version to go on writing.'**
  String get stepConflict;

  /// No description provided for @stepFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get stepFieldTitle;

  /// No description provided for @stepFieldBody.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get stepFieldBody;

  /// No description provided for @stepFieldExercise.
  ///
  /// In en, this message translates to:
  /// **'Exercise'**
  String get stepFieldExercise;

  /// No description provided for @stepFieldRightFeedback.
  ///
  /// In en, this message translates to:
  /// **'Feedback after a right answer'**
  String get stepFieldRightFeedback;

  /// No description provided for @stepFieldWrongFeedback.
  ///
  /// In en, this message translates to:
  /// **'Feedback after a wrong answer'**
  String get stepFieldWrongFeedback;

  /// No description provided for @stepFieldSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get stepFieldSources;

  /// No description provided for @runnerClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get runnerClose;

  /// No description provided for @runnerEditStep.
  ///
  /// In en, this message translates to:
  /// **'Edit step'**
  String get runnerEditStep;

  /// No description provided for @runnerBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get runnerBack;

  /// No description provided for @runnerCheck.
  ///
  /// In en, this message translates to:
  /// **'Check answers'**
  String get runnerCheck;

  /// No description provided for @runnerContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get runnerContinue;

  /// No description provided for @runnerFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get runnerFinish;

  /// No description provided for @runnerRight.
  ///
  /// In en, this message translates to:
  /// **'Correct!'**
  String get runnerRight;

  /// No description provided for @runnerWrong.
  ///
  /// In en, this message translates to:
  /// **'Not quite'**
  String get runnerWrong;

  /// No description provided for @runnerAlreadyRight.
  ///
  /// In en, this message translates to:
  /// **'You already answered this correctly.'**
  String get runnerAlreadyRight;

  /// No description provided for @runnerSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all that apply.'**
  String get runnerSelectAll;

  /// No description provided for @runnerDragHint.
  ///
  /// In en, this message translates to:
  /// **'Drag each item into the category it belongs to, or tap it and then the category. Tap a placed item to take it back.'**
  String get runnerDragHint;

  /// No description provided for @runnerBlankHint.
  ///
  /// In en, this message translates to:
  /// **'Drag a word into each gap, or tap it and then the gap. Tap a placed word to take it back.'**
  String get runnerBlankHint;

  /// No description provided for @runnerEmpty.
  ///
  /// In en, this message translates to:
  /// **'This path has no steps yet.'**
  String get runnerEmpty;

  /// No description provided for @runnerFinished.
  ///
  /// In en, this message translates to:
  /// **'You finished this path'**
  String get runnerFinished;

  /// No description provided for @runnerFinishedSteps.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 step complete.} other{{count} steps complete.}}'**
  String runnerFinishedSteps(int count);

  /// No description provided for @runnerNextPath.
  ///
  /// In en, this message translates to:
  /// **'Continue to next path'**
  String get runnerNextPath;

  /// No description provided for @runnerBackToStudyset.
  ///
  /// In en, this message translates to:
  /// **'Back to studyset'**
  String get runnerBackToStudyset;

  /// No description provided for @studysetCountPaths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 path} other{{count} paths}}'**
  String studysetCountPaths(int count);

  /// No description provided for @studysetCreateNote.
  ///
  /// In en, this message translates to:
  /// **'Create a note'**
  String get studysetCreateNote;

  /// No description provided for @notesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get notesEmpty;

  /// No description provided for @notesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Use \"Add material → Create a note\" to write one.'**
  String get notesEmptyHint;

  /// No description provided for @noteUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled note'**
  String get noteUntitled;

  /// No description provided for @noteEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited {when}'**
  String noteEdited(String when);

  /// No description provided for @timeJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute ago} other{{count} minutes ago}}'**
  String timeMinutesAgo(int count);

  /// No description provided for @timeHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour ago} other{{count} hours ago}}'**
  String timeHoursAgo(int count);

  /// No description provided for @timeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{yesterday} other{{count} days ago}}'**
  String timeDaysAgo(int count);

  /// No description provided for @noteOptions.
  ///
  /// In en, this message translates to:
  /// **'Note options'**
  String get noteOptions;

  /// No description provided for @noteEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get noteEdit;

  /// No description provided for @noteDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get noteDelete;

  /// No description provided for @noteDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete note?'**
  String get noteDeleteTitle;

  /// No description provided for @noteDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'This note will be removed from the studyset. You can undo this for a few seconds.'**
  String get noteDeleteMessage;

  /// No description provided for @noteDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get noteDeleteConfirm;

  /// No description provided for @noteDeleted.
  ///
  /// In en, this message translates to:
  /// **'Note deleted'**
  String get noteDeleted;

  /// No description provided for @noteTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get noteTitleHint;

  /// No description provided for @noteEditing.
  ///
  /// In en, this message translates to:
  /// **'Editing…'**
  String get noteEditing;

  /// No description provided for @noteSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get noteSaving;

  /// No description provided for @noteSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get noteSaved;

  /// No description provided for @noteSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed'**
  String get noteSaveFailed;

  /// No description provided for @noteConflict.
  ///
  /// In en, this message translates to:
  /// **'This note was changed differently on another device. Keep one version to go on writing.'**
  String get noteConflict;

  /// No description provided for @noteFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get noteFieldTitle;

  /// No description provided for @noteFieldBody.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get noteFieldBody;

  /// No description provided for @noteKeepThis.
  ///
  /// In en, this message translates to:
  /// **'Keep this'**
  String get noteKeepThis;

  /// No description provided for @noteAddTags.
  ///
  /// In en, this message translates to:
  /// **'Add tags'**
  String get noteAddTags;

  /// No description provided for @noteEditTags.
  ///
  /// In en, this message translates to:
  /// **'Edit tags'**
  String get noteEditTags;

  /// No description provided for @studysetFlashcardsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No flashcards yet'**
  String get studysetFlashcardsEmpty;

  /// No description provided for @studysetFlashcardsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Use \"Add material → Create flashcards\" to write some, or \"⋮ → Import content\" to bring in an Anki deck or a list.'**
  String get studysetFlashcardsEmptyHint;

  /// No description provided for @studysetAddMaterial.
  ///
  /// In en, this message translates to:
  /// **'Add material'**
  String get studysetAddMaterial;

  /// No description provided for @studysetPathsInTopics.
  ///
  /// In en, this message translates to:
  /// **'The paths are in its topics'**
  String get studysetPathsInTopics;

  /// No description provided for @studysetPathsInTopicsHint.
  ///
  /// In en, this message translates to:
  /// **'Or write one here: \"Add material → Create a path\".'**
  String get studysetPathsInTopicsHint;

  /// No description provided for @studysetFlashcardsInTopics.
  ///
  /// In en, this message translates to:
  /// **'The flashcards are in its topics'**
  String get studysetFlashcardsInTopics;

  /// No description provided for @studysetFlashcardsInTopicsHint.
  ///
  /// In en, this message translates to:
  /// **'Or add some here: \"Add material → Create flashcards\".'**
  String get studysetFlashcardsInTopicsHint;

  /// No description provided for @studysetNotesInTopics.
  ///
  /// In en, this message translates to:
  /// **'The notes are in its topics'**
  String get studysetNotesInTopics;

  /// No description provided for @studysetNotesInTopicsHint.
  ///
  /// In en, this message translates to:
  /// **'Or write one here: \"Add material → Create a note\".'**
  String get studysetNotesInTopicsHint;

  /// No description provided for @studysetFilesInTopics.
  ///
  /// In en, this message translates to:
  /// **'The files are in its topics'**
  String get studysetFilesInTopics;

  /// No description provided for @studysetFilesInTopicsHint.
  ///
  /// In en, this message translates to:
  /// **'Or add one here: \"Add material → Upload a file\".'**
  String get studysetFilesInTopicsHint;

  /// Opens the card browser on every flashcard of a studyset's topics.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Browse it} other{Browse all {count}}}'**
  String studysetBrowseAllFlashcards(int count);

  /// No description provided for @studysetCreateFlashcards.
  ///
  /// In en, this message translates to:
  /// **'Create flashcards'**
  String get studysetCreateFlashcards;

  /// No description provided for @studysetStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get studysetStudy;

  /// The study button once nothing is left within the day's limits: the session offers going past them
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get studysetKeepGoing;

  /// No description provided for @studysetLearnCount.
  ///
  /// In en, this message translates to:
  /// **'Learn {count}'**
  String studysetLearnCount(int count);

  /// No description provided for @studysetLearnFlashcards.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Learn 1 flashcard} other{Learn {count} flashcards}}'**
  String studysetLearnFlashcards(int count);

  /// No description provided for @studysetNothingToStudy.
  ///
  /// In en, this message translates to:
  /// **'Nothing to study yet'**
  String get studysetNothingToStudy;

  /// No description provided for @studysetStudyMode.
  ///
  /// In en, this message translates to:
  /// **'Study mode'**
  String get studysetStudyMode;

  /// No description provided for @studysetStartPath.
  ///
  /// In en, this message translates to:
  /// **'Start: {title}'**
  String studysetStartPath(String title);

  /// No description provided for @studysetContinuePath.
  ///
  /// In en, this message translates to:
  /// **'Continue: {title}'**
  String studysetContinuePath(String title);

  /// No description provided for @studysetStartPathHint.
  ///
  /// In en, this message translates to:
  /// **'Begin the first step of this path.'**
  String get studysetStartPathHint;

  /// No description provided for @studysetContinuePathHint.
  ///
  /// In en, this message translates to:
  /// **'Pick up the next path step where you left off.'**
  String get studysetContinuePathHint;

  /// No description provided for @studysetSpacedRepetition.
  ///
  /// In en, this message translates to:
  /// **'Spaced repetition'**
  String get studysetSpacedRepetition;

  /// No description provided for @studysetSpacedRepetitionHint.
  ///
  /// In en, this message translates to:
  /// **'Review the cards that are due, scheduled by FSRS.'**
  String get studysetSpacedRepetitionHint;

  /// No description provided for @studysetImportContent.
  ///
  /// In en, this message translates to:
  /// **'Import content'**
  String get studysetImportContent;

  /// No description provided for @studysetMenuExport.
  ///
  /// In en, this message translates to:
  /// **'Export content'**
  String get studysetMenuExport;

  /// No description provided for @exportedMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Exported as Markdown.'**
  String get exportedMarkdown;

  /// No description provided for @exportedZip.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Exported as Markdown with 1 file (.zip).} other{Exported as Markdown with {count} files (.zip).}}'**
  String exportedZip(int count);

  /// No description provided for @exportMissingFiles.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file wasn\'t on this device and is left out.} other{{count} files weren\'t on this device and are left out.}}'**
  String exportMissingFiles(int count);

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t export the studyset.'**
  String get exportFailed;

  /// No description provided for @exportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportTitle;

  /// No description provided for @exportArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get exportArchive;

  /// No description provided for @exportArchiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A .zip to import again: a backup, or a move to another instance.'**
  String get exportArchiveSubtitle;

  /// No description provided for @exportMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Markdown'**
  String get exportMarkdown;

  /// No description provided for @exportMarkdownSubtitle.
  ///
  /// In en, this message translates to:
  /// **'To read elsewhere. It can\'t be imported again.'**
  String get exportMarkdownSubtitle;

  /// No description provided for @exportWithProgress.
  ///
  /// In en, this message translates to:
  /// **'With my progress'**
  String get exportWithProgress;

  /// No description provided for @exportWithProgressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reviews, answers, pages read, the exam you\'re preparing for, your reports and reading deadlines'**
  String get exportWithProgressSubtitle;

  /// No description provided for @exportConfirm.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportConfirm;

  /// No description provided for @exportedArchive.
  ///
  /// In en, this message translates to:
  /// **'Exported as an archive (.zip).'**
  String get exportedArchive;

  /// No description provided for @exportArchiveFilesMissing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file isn\'t on this device and couldn\'t be downloaded.} other{{count} files aren\'t on this device and couldn\'t be downloaded.}} Connect to the internet and try again.'**
  String exportArchiveFilesMissing(int count);

  /// No description provided for @exportQuestion.
  ///
  /// In en, this message translates to:
  /// **'Q'**
  String get exportQuestion;

  /// No description provided for @exportAnswer.
  ///
  /// In en, this message translates to:
  /// **'A'**
  String get exportAnswer;

  /// No description provided for @exportHint.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get exportHint;

  /// No description provided for @exportIfRight.
  ///
  /// In en, this message translates to:
  /// **'If right'**
  String get exportIfRight;

  /// No description provided for @exportIfWrong.
  ///
  /// In en, this message translates to:
  /// **'If wrong'**
  String get exportIfWrong;

  /// No description provided for @exportSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get exportSound;

  /// No description provided for @exportVideo.
  ///
  /// In en, this message translates to:
  /// **'YouTube video'**
  String get exportVideo;

  /// No description provided for @exportSpoiler.
  ///
  /// In en, this message translates to:
  /// **'Spoiler'**
  String get exportSpoiler;

  /// No description provided for @exportUnavailable.
  ///
  /// In en, this message translates to:
  /// **'not available on this device'**
  String get exportUnavailable;

  /// No description provided for @studysetImportPath.
  ///
  /// In en, this message translates to:
  /// **'Learning paths'**
  String get studysetImportPath;

  /// No description provided for @studysetImportPathHint.
  ///
  /// In en, this message translates to:
  /// **'From Halkyon path JSON files, one path each'**
  String get studysetImportPathHint;

  /// No description provided for @studysetImportAnki.
  ///
  /// In en, this message translates to:
  /// **'Anki deck'**
  String get studysetImportAnki;

  /// No description provided for @studysetImportAnkiHint.
  ///
  /// In en, this message translates to:
  /// **'From an .apkg or .colpkg file'**
  String get studysetImportAnkiHint;

  /// No description provided for @studysetImportCards.
  ///
  /// In en, this message translates to:
  /// **'Flashcards'**
  String get studysetImportCards;

  /// No description provided for @studysetImportCardsHint.
  ///
  /// In en, this message translates to:
  /// **'Pasted, or from a CSV or TSV file'**
  String get studysetImportCardsHint;

  /// No description provided for @cardTextImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import flashcards'**
  String get cardTextImportTitle;

  /// No description provided for @cardTextImportDescription.
  ///
  /// In en, this message translates to:
  /// **'One card per line: its front, a separator, then its back. Each line is split at its first separator; lines without one are left out. A field in double quotes, as spreadsheets write them, may hold separators and line breaks.'**
  String get cardTextImportDescription;

  /// No description provided for @cardTextImportHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the cards here'**
  String get cardTextImportHint;

  /// No description provided for @cardTextImportLoadFile.
  ///
  /// In en, this message translates to:
  /// **'Load a CSV or TSV file'**
  String get cardTextImportLoadFile;

  /// No description provided for @cardTextImportFileType.
  ///
  /// In en, this message translates to:
  /// **'CSV or TSV files'**
  String get cardTextImportFileType;

  /// No description provided for @cardTextImportUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This file doesn\'t hold text.'**
  String get cardTextImportUnreadable;

  /// No description provided for @cardTextImportSeparator.
  ///
  /// In en, this message translates to:
  /// **'Separator'**
  String get cardTextImportSeparator;

  /// No description provided for @cardTextSeparatorTab.
  ///
  /// In en, this message translates to:
  /// **'Tab'**
  String get cardTextSeparatorTab;

  /// No description provided for @cardTextSeparatorComma.
  ///
  /// In en, this message translates to:
  /// **'Comma'**
  String get cardTextSeparatorComma;

  /// No description provided for @cardTextSeparatorSemicolon.
  ///
  /// In en, this message translates to:
  /// **'Semicolon'**
  String get cardTextSeparatorSemicolon;

  /// No description provided for @cardTextImportNone.
  ///
  /// In en, this message translates to:
  /// **'No cards found yet.'**
  String get cardTextImportNone;

  /// No description provided for @cardTextImportReady.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 card ready to import.} other{{count} cards ready to import.}}'**
  String cardTextImportReady(int count);

  /// No description provided for @cardTextImportSubmit.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get cardTextImportSubmit;

  /// No description provided for @cardTextImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 flashcard.} other{Imported {count} flashcards.}}'**
  String cardTextImported(int count);

  /// No description provided for @studysetReorder.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get studysetReorder;

  /// No description provided for @studysetReorderPaths.
  ///
  /// In en, this message translates to:
  /// **'Reorder paths'**
  String get studysetReorderPaths;

  /// No description provided for @studysetReorderNotes.
  ///
  /// In en, this message translates to:
  /// **'Reorder notes'**
  String get studysetReorderNotes;

  /// No description provided for @studysetReorderFiles.
  ///
  /// In en, this message translates to:
  /// **'Reorder files'**
  String get studysetReorderFiles;

  /// No description provided for @studysetReorderDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get studysetReorderDone;

  /// No description provided for @studysetOpenTopics.
  ///
  /// In en, this message translates to:
  /// **'Show topics'**
  String get studysetOpenTopics;

  /// No description provided for @studysetTopicCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 topic} other{{count} topics}}'**
  String studysetTopicCount(int count);

  /// No description provided for @studysetShowInnerTopics.
  ///
  /// In en, this message translates to:
  /// **'Show the topics inside'**
  String get studysetShowInnerTopics;

  /// No description provided for @studysetHideInnerTopics.
  ///
  /// In en, this message translates to:
  /// **'Hide the topics inside'**
  String get studysetHideInnerTopics;

  /// No description provided for @studysetTopics.
  ///
  /// In en, this message translates to:
  /// **'Topics'**
  String get studysetTopics;

  /// No description provided for @studysetAllTopics.
  ///
  /// In en, this message translates to:
  /// **'All topics'**
  String get studysetAllTopics;

  /// No description provided for @studysetNewSubStudyset.
  ///
  /// In en, this message translates to:
  /// **'New sub-studyset'**
  String get studysetNewSubStudyset;

  /// No description provided for @studysetSubStudysetsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sub-studysets yet.'**
  String get studysetSubStudysetsEmpty;

  /// No description provided for @studysetSubStudysetsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Break this studyset into milestones or lessons.'**
  String get studysetSubStudysetsEmptyHint;

  /// No description provided for @studysetDragToReorder.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder'**
  String get studysetDragToReorder;

  /// No description provided for @studysetMoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Move studyset to'**
  String get studysetMoveTitle;

  /// No description provided for @studysetMoveTopLevel.
  ///
  /// In en, this message translates to:
  /// **'Top level'**
  String get studysetMoveTopLevel;

  /// No description provided for @studysetMoveCurrent.
  ///
  /// In en, this message translates to:
  /// **'(current)'**
  String get studysetMoveCurrent;

  /// No description provided for @studysetMoveTopLevelRow.
  ///
  /// In en, this message translates to:
  /// **'Top level (no parent)'**
  String get studysetMoveTopLevelRow;

  /// No description provided for @studysetMoveArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get studysetMoveArchived;

  /// No description provided for @studysetMoveNew.
  ///
  /// In en, this message translates to:
  /// **'New studyset'**
  String get studysetMoveNew;

  /// No description provided for @studysetMoveSelectDestination.
  ///
  /// In en, this message translates to:
  /// **'Select a destination'**
  String get studysetMoveSelectDestination;

  /// No description provided for @studysetMoveDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination: {name}'**
  String studysetMoveDestination(String name);

  /// No description provided for @studysetMoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get studysetMoveConfirm;

  /// No description provided for @studysetPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search studysets'**
  String get studysetPickerSearch;

  /// No description provided for @studysetPickerNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No studyset matches your search'**
  String get studysetPickerNoMatches;

  /// No description provided for @studysetMoveShowInside.
  ///
  /// In en, this message translates to:
  /// **'Show sub-studysets'**
  String get studysetMoveShowInside;

  /// No description provided for @studysetMoveHideInside.
  ///
  /// In en, this message translates to:
  /// **'Hide sub-studysets'**
  String get studysetMoveHideInside;

  /// No description provided for @studysetMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved \"{title}\" to {destination}.'**
  String studysetMoved(String title, String destination);

  /// No description provided for @studysetReadMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get studysetReadMore;

  /// No description provided for @studysetDescriptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get studysetDescriptionTitle;

  /// No description provided for @studysetDescriptionEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit description'**
  String get studysetDescriptionEditTitle;

  /// No description provided for @richTextSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get richTextSave;

  /// No description provided for @studysetSheetDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get studysetSheetDescription;

  /// No description provided for @studysetSheetDescriptionAdd.
  ///
  /// In en, this message translates to:
  /// **'Tap to add a description'**
  String get studysetSheetDescriptionAdd;

  /// No description provided for @studysetSheetDescriptionAdded.
  ///
  /// In en, this message translates to:
  /// **'Description added — tap to edit'**
  String get studysetSheetDescriptionAdded;

  /// No description provided for @studysetSheetInheritColor.
  ///
  /// In en, this message translates to:
  /// **'Inherit'**
  String get studysetSheetInheritColor;

  /// No description provided for @studysetSheetLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get studysetSheetLanguages;

  /// No description provided for @studysetSheetSetLanguages.
  ///
  /// In en, this message translates to:
  /// **'Set languages'**
  String get studysetSheetSetLanguages;

  /// No description provided for @studysetSheetLanguagesHelper.
  ///
  /// In en, this message translates to:
  /// **'Which language each side of the cards is in. Chinese, Japanese and Korean then show in their own character shapes.'**
  String get studysetSheetLanguagesHelper;

  /// No description provided for @studysetSheetLanguagesInherited.
  ///
  /// In en, this message translates to:
  /// **'Off, or with neither side set, it takes the languages of the studyset it is in.'**
  String get studysetSheetLanguagesInherited;

  /// No description provided for @studysetSheetFrontLanguage.
  ///
  /// In en, this message translates to:
  /// **'Front language'**
  String get studysetSheetFrontLanguage;

  /// No description provided for @studysetSheetBackLanguage.
  ///
  /// In en, this message translates to:
  /// **'Back language'**
  String get studysetSheetBackLanguage;

  /// No description provided for @studysetSheetLanguageNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get studysetSheetLanguageNotSet;

  /// No description provided for @studysetSheetLicense.
  ///
  /// In en, this message translates to:
  /// **'Licence'**
  String get studysetSheetLicense;

  /// No description provided for @studysetSheetLicenseHelp.
  ///
  /// In en, this message translates to:
  /// **'Help me choose'**
  String get studysetSheetLicenseHelp;

  /// No description provided for @studysetSheetLicenseLabel.
  ///
  /// In en, this message translates to:
  /// **'Licence'**
  String get studysetSheetLicenseLabel;

  /// No description provided for @studysetSheetLicenseHelper.
  ///
  /// In en, this message translates to:
  /// **'The terms others may use the content under, shown below the studyset with a link to them. Examples: CC-BY-4.0, CC-BY-SA-4.0, MIT, All Rights Reserved.'**
  String get studysetSheetLicenseHelper;

  /// No description provided for @studysetSheetLicenseYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get studysetSheetLicenseYear;

  /// No description provided for @studysetSheetLicenseYearHelper.
  ///
  /// In en, this message translates to:
  /// **'The copyright year, shown as “© 2019 Name”. Optional.'**
  String get studysetSheetLicenseYearHelper;

  /// No description provided for @studysetSheetLicenseYearInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a year between {min} and {max}.'**
  String studysetSheetLicenseYearInvalid(int min, int max);

  /// No description provided for @studysetSheetLicenseHolder.
  ///
  /// In en, this message translates to:
  /// **'Licence holder'**
  String get studysetSheetLicenseHolder;

  /// No description provided for @studysetSheetLicenseHolderHelper.
  ///
  /// In en, this message translates to:
  /// **'Who to credit: a name or an organisation.'**
  String get studysetSheetLicenseHolderHelper;

  /// No description provided for @studysetSheetLicenseNewer.
  ///
  /// In en, this message translates to:
  /// **'{license} is an older Creative Commons licence. Its current version, {current}, may fit better.'**
  String studysetSheetLicenseNewer(String license, String current);

  /// No description provided for @licenseChooserTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a licence'**
  String get licenseChooserTitle;

  /// No description provided for @licenseChooserSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A few questions to find the Creative Commons licence that fits how you want your work shared.'**
  String get licenseChooserSubtitle;

  /// No description provided for @licenseChooserIntroPrompt.
  ///
  /// In en, this message translates to:
  /// **'Do you want to keep any rights to your work?'**
  String get licenseChooserIntroPrompt;

  /// No description provided for @licenseChooserIntroYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, share it under a licence'**
  String get licenseChooserIntroYes;

  /// No description provided for @licenseChooserIntroYesDetail.
  ///
  /// In en, this message translates to:
  /// **'Others must follow the conditions you choose next.'**
  String get licenseChooserIntroYesDetail;

  /// No description provided for @licenseChooserIntroNo.
  ///
  /// In en, this message translates to:
  /// **'No, dedicate it to the public domain'**
  String get licenseChooserIntroNo;

  /// No description provided for @licenseChooserIntroNoDetail.
  ///
  /// In en, this message translates to:
  /// **'CC0: anyone may use it for anything, without conditions.'**
  String get licenseChooserIntroNoDetail;

  /// No description provided for @licenseChooserCommercialPrompt.
  ///
  /// In en, this message translates to:
  /// **'Allow others to use your work commercially?'**
  String get licenseChooserCommercialPrompt;

  /// No description provided for @licenseChooserYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get licenseChooserYes;

  /// No description provided for @licenseChooserCommercialYesDetail.
  ///
  /// In en, this message translates to:
  /// **'Including for profit.'**
  String get licenseChooserCommercialYesDetail;

  /// No description provided for @licenseChooserNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get licenseChooserNo;

  /// No description provided for @licenseChooserCommercialNoDetail.
  ///
  /// In en, this message translates to:
  /// **'Non-commercial uses only (NC).'**
  String get licenseChooserCommercialNoDetail;

  /// No description provided for @licenseChooserAdaptationsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Allow others to adapt or build upon your work?'**
  String get licenseChooserAdaptationsPrompt;

  /// No description provided for @licenseChooserAdaptationsYesDetail.
  ///
  /// In en, this message translates to:
  /// **'Remixes and adaptations are allowed.'**
  String get licenseChooserAdaptationsYesDetail;

  /// No description provided for @licenseChooserAdaptationsShareAlike.
  ///
  /// In en, this message translates to:
  /// **'Yes, if they share alike'**
  String get licenseChooserAdaptationsShareAlike;

  /// No description provided for @licenseChooserAdaptationsShareAlikeDetail.
  ///
  /// In en, this message translates to:
  /// **'Adaptations carry this same licence (SA).'**
  String get licenseChooserAdaptationsShareAlikeDetail;

  /// No description provided for @licenseChooserAdaptationsNoDetail.
  ///
  /// In en, this message translates to:
  /// **'Sharing only, no adaptations (ND).'**
  String get licenseChooserAdaptationsNoDetail;

  /// No description provided for @licenseChooserBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get licenseChooserBack;

  /// No description provided for @licenseChooserRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended licence'**
  String get licenseChooserRecommended;

  /// No description provided for @licenseChooserUse.
  ///
  /// In en, this message translates to:
  /// **'Use this licence'**
  String get licenseChooserUse;

  /// No description provided for @licenseSummaryCc0.
  ///
  /// In en, this message translates to:
  /// **'Anyone may use it for anything, without conditions or credit.'**
  String get licenseSummaryCc0;

  /// No description provided for @licenseSummaryBy.
  ///
  /// In en, this message translates to:
  /// **'Others may share and adapt it, even commercially, as long as they credit you.'**
  String get licenseSummaryBy;

  /// No description provided for @licenseSummaryBySa.
  ///
  /// In en, this message translates to:
  /// **'Others may share and adapt it, even commercially, if they credit you and license their adaptations the same way.'**
  String get licenseSummaryBySa;

  /// No description provided for @licenseSummaryByNc.
  ///
  /// In en, this message translates to:
  /// **'Others may share and adapt it for non-commercial purposes, with credit to you.'**
  String get licenseSummaryByNc;

  /// No description provided for @licenseSummaryByNcSa.
  ///
  /// In en, this message translates to:
  /// **'Others may share and adapt it non-commercially, with credit and the same licence on adaptations.'**
  String get licenseSummaryByNcSa;

  /// No description provided for @licenseSummaryByNd.
  ///
  /// In en, this message translates to:
  /// **'Others may share it, even commercially, with credit, but may not share adaptations.'**
  String get licenseSummaryByNd;

  /// No description provided for @licenseSummaryByNcNd.
  ///
  /// In en, this message translates to:
  /// **'Others may share it non-commercially, with credit, but may not adapt it: the strictest Creative Commons licence.'**
  String get licenseSummaryByNcNd;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get languageArabic;

  /// No description provided for @languageGerman.
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get languageGerman;

  /// No description provided for @languageGreek.
  ///
  /// In en, this message translates to:
  /// **'Greek'**
  String get languageGreek;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Spanish'**
  String get languageSpanish;

  /// No description provided for @languageFrench.
  ///
  /// In en, this message translates to:
  /// **'French'**
  String get languageFrench;

  /// No description provided for @languageHebrew.
  ///
  /// In en, this message translates to:
  /// **'Hebrew'**
  String get languageHebrew;

  /// No description provided for @languageHindi.
  ///
  /// In en, this message translates to:
  /// **'Hindi'**
  String get languageHindi;

  /// No description provided for @languageItalian.
  ///
  /// In en, this message translates to:
  /// **'Italian'**
  String get languageItalian;

  /// No description provided for @languageJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get languageJapanese;

  /// No description provided for @languageKorean.
  ///
  /// In en, this message translates to:
  /// **'Korean'**
  String get languageKorean;

  /// No description provided for @languageDutch.
  ///
  /// In en, this message translates to:
  /// **'Dutch'**
  String get languageDutch;

  /// No description provided for @languagePolish.
  ///
  /// In en, this message translates to:
  /// **'Polish'**
  String get languagePolish;

  /// No description provided for @languagePortuguese.
  ///
  /// In en, this message translates to:
  /// **'Portuguese'**
  String get languagePortuguese;

  /// No description provided for @languageRussian.
  ///
  /// In en, this message translates to:
  /// **'Russian'**
  String get languageRussian;

  /// No description provided for @languageSwedish.
  ///
  /// In en, this message translates to:
  /// **'Swedish'**
  String get languageSwedish;

  /// No description provided for @languageThai.
  ///
  /// In en, this message translates to:
  /// **'Thai'**
  String get languageThai;

  /// No description provided for @languageTurkish.
  ///
  /// In en, this message translates to:
  /// **'Turkish'**
  String get languageTurkish;

  /// No description provided for @languageUkrainian.
  ///
  /// In en, this message translates to:
  /// **'Ukrainian'**
  String get languageUkrainian;

  /// No description provided for @languageVietnamese.
  ///
  /// In en, this message translates to:
  /// **'Vietnamese'**
  String get languageVietnamese;

  /// No description provided for @languageChineseSimplified.
  ///
  /// In en, this message translates to:
  /// **'Chinese (Simplified)'**
  String get languageChineseSimplified;

  /// No description provided for @languageChineseTraditional.
  ///
  /// In en, this message translates to:
  /// **'Chinese (Traditional)'**
  String get languageChineseTraditional;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'required'**
  String get fieldRequired;

  /// No description provided for @exploreTitle.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get exploreTitle;

  /// No description provided for @exploreEmpty.
  ///
  /// In en, this message translates to:
  /// **'Studysets that others share will appear here.'**
  String get exploreEmpty;

  /// No description provided for @profileTabStatistics.
  ///
  /// In en, this message translates to:
  /// **'My progress'**
  String get profileTabStatistics;

  /// No description provided for @statisticsTotal.
  ///
  /// In en, this message translates to:
  /// **'In total'**
  String get statisticsTotal;

  /// No description provided for @statisticsPerDay.
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get statisticsPerDay;

  /// No description provided for @statisticsRecord.
  ///
  /// In en, this message translates to:
  /// **'Daily record'**
  String get statisticsRecord;

  /// No description provided for @statisticsStudyTime.
  ///
  /// In en, this message translates to:
  /// **'Study time'**
  String get statisticsStudyTime;

  /// No description provided for @statisticsMinutesInfo.
  ///
  /// In en, this message translates to:
  /// **'In minutes, each card counted for at most a minute'**
  String get statisticsMinutesInfo;

  /// No description provided for @statisticsHoursInfo.
  ///
  /// In en, this message translates to:
  /// **'In hours, each card counted for at most a minute'**
  String get statisticsHoursInfo;

  /// No description provided for @statisticsRatings.
  ///
  /// In en, this message translates to:
  /// **'Ratings'**
  String get statisticsRatings;

  /// No description provided for @statisticsRatingsInfo.
  ///
  /// In en, this message translates to:
  /// **'How you rated the flashcards you studied'**
  String get statisticsRatingsInfo;

  /// No description provided for @statisticsRated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No cards rated} =1{1 card rated} other{{count} cards rated}}'**
  String statisticsRated(int count);

  /// No description provided for @statisticsNothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing studied yet. Your study time and ratings show here once you study flashcards.'**
  String get statisticsNothingYet;

  /// My progress by weeks.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get myProgressWeek;

  /// My progress by months.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get myProgressMonth;

  /// My progress by years.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get myProgressYear;

  /// Steps My progress back a period.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get myProgressEarlier;

  /// Steps My progress forward a period.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get myProgressLater;

  /// My progress of every studyset.
  ///
  /// In en, this message translates to:
  /// **'All studysets'**
  String get myProgressAllStudysets;

  /// The dropdown narrowing My progress to a studyset.
  ///
  /// In en, this message translates to:
  /// **'Studyset'**
  String get myProgressStudyset;

  /// The study time's change against the period before, such as +50 %.
  ///
  /// In en, this message translates to:
  /// **'{change} vs {range, select, week{the week before} month{the month before} other{the year before}}'**
  String myProgressVs(String change, String range);

  /// The dashed line's legend.
  ///
  /// In en, this message translates to:
  /// **'{range, select, week{The week before} month{The month before} other{The year before}}'**
  String myProgressBefore(String range);

  /// Shows the study time as bars.
  ///
  /// In en, this message translates to:
  /// **'Bars'**
  String get myProgressBars;

  /// Shows the study time as a line.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get myProgressLine;

  /// How many flashcards were rated in the period, each once.
  ///
  /// In en, this message translates to:
  /// **'Cards learned'**
  String get myProgressCardsLearned;

  /// The days studied in the period.
  ///
  /// In en, this message translates to:
  /// **'Learning days'**
  String get myProgressLearningDays;

  /// Days studied of the days so far.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total}'**
  String myProgressDaysOf(int count, int total);

  /// The study time of each top-level studyset.
  ///
  /// In en, this message translates to:
  /// **'By studyset'**
  String get myProgressByStudyset;

  /// The time studied ever.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get myProgressAllTime;

  /// Profile's study time card: this week against the last.
  ///
  /// In en, this message translates to:
  /// **'{time} more than last week'**
  String profileStudyTimeMore(String time);

  /// Profile's study time card: this week against the last.
  ///
  /// In en, this message translates to:
  /// **'{time} less than last week'**
  String profileStudyTimeLess(String time);

  /// Profile's study time card: the time studied this week.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get profileStudyTimeThisWeek;

  /// Opens My progress.
  ///
  /// In en, this message translates to:
  /// **'See trends'**
  String get profileSeeTrends;

  /// No description provided for @profileSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileSheetTitle;

  /// No description provided for @profileSheetNotFound.
  ///
  /// In en, this message translates to:
  /// **'Nobody on this instance has this handle.'**
  String get profileSheetNotFound;

  /// No description provided for @profileSheetUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The profile couldn’t be loaded. Check your connection.'**
  String get profileSheetUnreachable;

  /// The reading companion's sidebar while no studyset is chosen.
  ///
  /// In en, this message translates to:
  /// **'Choose the studyset you\'re reading for.'**
  String get companionChooseStudyset;

  /// What the sidebar says while nothing was sent from a page yet
  ///
  /// In en, this message translates to:
  /// **'Select text on a page, right-click it and send it to a question, an answer or a note.'**
  String get companionSendHint;

  /// Tooltip of the button choosing the web source a page goes to
  ///
  /// In en, this message translates to:
  /// **'Web source'**
  String get companionWebSource;

  /// The choice making a new web source for the page
  ///
  /// In en, this message translates to:
  /// **'New web source'**
  String get companionNewWebSource;

  /// No description provided for @companionModeCard.
  ///
  /// In en, this message translates to:
  /// **'Flashcard'**
  String get companionModeCard;

  /// No description provided for @companionModeNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get companionModeNote;

  /// No description provided for @companionNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get companionNoteTitle;

  /// No description provided for @companionNoteBody.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get companionNoteBody;

  /// No description provided for @companionSaveNote.
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get companionSaveNote;

  /// No description provided for @companionNoteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get companionNoteSaved;

  /// No description provided for @companionChangeStudyset.
  ///
  /// In en, this message translates to:
  /// **'Change the studyset'**
  String get companionChangeStudyset;

  /// No description provided for @companionSearch.
  ///
  /// In en, this message translates to:
  /// **'Search studysets'**
  String get companionSearch;

  /// Above the reading companion's studysets while this browser's first sync still brings them.
  ///
  /// In en, this message translates to:
  /// **'Your studysets are still arriving; more may appear.'**
  String get companionStillArriving;

  /// The reading companion's button opening the chosen studyset, or the library, in the instance's web app in a new tab.
  ///
  /// In en, this message translates to:
  /// **'Open in the web app'**
  String get companionOpenInWebApp;

  /// No description provided for @companionNoStudysets.
  ///
  /// In en, this message translates to:
  /// **'No studysets yet. Create one in the Halkyon app.'**
  String get companionNoStudysets;

  /// No description provided for @companionNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No studyset matches.'**
  String get companionNoMatches;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsAccount;

  /// No description provided for @instanceWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Halkyon'**
  String get instanceWelcome;

  /// No description provided for @startSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out'**
  String get startSignedOut;

  /// No description provided for @startOn.
  ///
  /// In en, this message translates to:
  /// **'Start on {instance}:'**
  String startOn(String instance);

  /// No description provided for @startOtherInstance.
  ///
  /// In en, this message translates to:
  /// **'Use another instance'**
  String get startOtherInstance;

  /// No description provided for @instanceFirstStartSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the instance to keep your studysets on. Someone runs each one; you can add others later.'**
  String get instanceFirstStartSubtitle;

  /// No description provided for @instanceAddress.
  ///
  /// In en, this message translates to:
  /// **'Instance address'**
  String get instanceAddress;

  /// No description provided for @instanceUseBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Use {name}'**
  String instanceUseBuiltIn(String name);

  /// No description provided for @instanceBuiltInTagline.
  ///
  /// In en, this message translates to:
  /// **'Comes with the app'**
  String get instanceBuiltInTagline;

  /// No description provided for @instanceAnother.
  ///
  /// In en, this message translates to:
  /// **'Another instance'**
  String get instanceAnother;

  /// No description provided for @instanceAnotherTagline.
  ///
  /// In en, this message translates to:
  /// **'Enter its address'**
  String get instanceAnotherTagline;

  /// No description provided for @instanceDataAndBackupsIn.
  ///
  /// In en, this message translates to:
  /// **'Data and backups: {place}'**
  String instanceDataAndBackupsIn(String place);

  /// No description provided for @instanceDataIn.
  ///
  /// In en, this message translates to:
  /// **'Data: {place}'**
  String instanceDataIn(String place);

  /// No description provided for @instanceBackupsIn.
  ///
  /// In en, this message translates to:
  /// **'Backups: {place}'**
  String instanceBackupsIn(String place);

  /// No description provided for @instanceNoBackups.
  ///
  /// In en, this message translates to:
  /// **'No backups'**
  String get instanceNoBackups;

  /// No description provided for @instanceEuropeanUnion.
  ///
  /// In en, this message translates to:
  /// **'European Union'**
  String get instanceEuropeanUnion;

  /// No description provided for @instanceContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get instanceContinue;

  /// No description provided for @instanceAddressRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the address of an instance.'**
  String get instanceAddressRequired;

  /// No description provided for @instanceAddressInvalid.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t an address.'**
  String get instanceAddressInvalid;

  /// No description provided for @instanceUnreachable.
  ///
  /// In en, this message translates to:
  /// **'No instance of Halkyon answers at {name}.'**
  String instanceUnreachable(String name);

  /// No description provided for @instanceOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the app on {name}.'**
  String instanceOpenFailed(String name);

  /// No description provided for @accountSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get accountSignedIn;

  /// No description provided for @accountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accountsTitle;

  /// No description provided for @accountAdd.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get accountAdd;

  /// No description provided for @accountAddSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the instance for the account to add.'**
  String get accountAddSubtitle;

  /// No description provided for @accountRemoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove account'**
  String get accountRemoveTooltip;

  /// No description provided for @accountRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove account?'**
  String get accountRemoveTitle;

  /// No description provided for @accountRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'Removes the account on {name} from this device, with all the device holds of it. What it synced stays on {name}: sign in there again to have it. An anonymous account can\'t be signed into again.'**
  String accountRemoveMessage(String name);

  /// No description provided for @accountRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get accountRemoveConfirm;

  /// No description provided for @settingsDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Everything you have, your studysets, cards and reviews, is deleted on the server and on all your devices. This can\'t be undone.'**
  String get settingsDeleteMessage;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About Halkyon'**
  String get settingsAbout;

  /// No description provided for @aboutLegalese.
  ///
  /// In en, this message translates to:
  /// **'Free software: the app is under the GNU Affero General Public License, version 3 or any later version, the server under the Server Side Public License, version 1.'**
  String get aboutLegalese;

  /// No description provided for @settingsCitations.
  ///
  /// In en, this message translates to:
  /// **'Citations'**
  String get settingsCitations;

  /// No description provided for @settingsCitationsDescription.
  ///
  /// In en, this message translates to:
  /// **'How sources and studysets\' bibliographies are cited on this device. Type authors\' full names: each style abbreviates and orders them itself.'**
  String get settingsCitationsDescription;

  /// No description provided for @settingsCitationStyle.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get settingsCitationStyle;

  /// No description provided for @settingsCitationStyleApa.
  ///
  /// In en, this message translates to:
  /// **'APA (7th edition)'**
  String get settingsCitationStyleApa;

  /// No description provided for @settingsCitationStyleMla.
  ///
  /// In en, this message translates to:
  /// **'MLA (9th edition)'**
  String get settingsCitationStyleMla;

  /// No description provided for @settingsCitationStyleChicago.
  ///
  /// In en, this message translates to:
  /// **'Chicago (18th edition)'**
  String get settingsCitationStyleChicago;

  /// No description provided for @settingsCitationPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get settingsCitationPreview;

  /// No description provided for @settingsCitationGuide.
  ///
  /// In en, this message translates to:
  /// **'Official guide'**
  String get settingsCitationGuide;

  /// No description provided for @settingsStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get settingsStudy;

  /// No description provided for @settingsStudyPomodoroTitle.
  ///
  /// In en, this message translates to:
  /// **'Show the Pomodoro timer while studying'**
  String get settingsStudyPomodoroTitle;

  /// No description provided for @settingsStudyPomodoroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show the focus / break countdown inside the study session, so you can see the time left without opening the notification.'**
  String get settingsStudyPomodoroSubtitle;

  /// Settings' card on checking what is written (ADR 0024).
  ///
  /// In en, this message translates to:
  /// **'Writing'**
  String get settingsWriting;

  /// No description provided for @settingsGrammarTitle.
  ///
  /// In en, this message translates to:
  /// **'Check grammar while writing'**
  String get settingsGrammarTitle;

  /// No description provided for @settingsGrammarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Underline possible spelling and grammar mistakes in flashcards and notes, with one-tap fixes. Checks run when you pause, in the studyset\'s languages.'**
  String get settingsGrammarSubtitle;

  /// Below the switch where the instance runs no LanguageTool.
  ///
  /// In en, this message translates to:
  /// **'This instance has no spelling and grammar check set up yet, so nothing is underlined. Left on, checking starts once it has one.'**
  String get settingsGrammarUnavailable;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version} (build {build})'**
  String settingsVersion(String version, String build);

  /// No description provided for @syncTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncTitle;

  /// No description provided for @syncStateSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncStateSyncing;

  /// No description provided for @syncStateSynced.
  ///
  /// In en, this message translates to:
  /// **'Everything synced'**
  String get syncStateSynced;

  /// No description provided for @syncStateNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get syncStateNotYet;

  /// No description provided for @syncStateFailing.
  ///
  /// In en, this message translates to:
  /// **'Sync is failing'**
  String get syncStateFailing;

  /// No description provided for @syncStateMismatch.
  ///
  /// In en, this message translates to:
  /// **'This app can\'t sync with {server}'**
  String syncStateMismatch(String server);

  /// No description provided for @syncMismatchDetail.
  ///
  /// In en, this message translates to:
  /// **'Update the app. If it is up to date, the server needs an update. What you do meanwhile stays on this device and syncs afterwards.'**
  String get syncMismatchDetail;

  /// No description provided for @syncLastCompleted.
  ///
  /// In en, this message translates to:
  /// **'Last completed at {time}'**
  String syncLastCompleted(String time);

  /// No description provided for @syncNoRunYet.
  ///
  /// In en, this message translates to:
  /// **'No sync has completed since the app started'**
  String get syncNoRunYet;

  /// No description provided for @syncLastFailed.
  ///
  /// In en, this message translates to:
  /// **'Last attempt failed at {time}'**
  String syncLastFailed(String time);

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waits to sync} other{{count} changes wait to sync}}'**
  String syncPending(int count);

  /// No description provided for @syncTroubleLabel.
  ///
  /// In en, this message translates to:
  /// **'Sync needs attention'**
  String get syncTroubleLabel;

  /// No description provided for @syncMismatchBanner.
  ///
  /// In en, this message translates to:
  /// **'This app can\'t sync with {server} any more. Update it to keep syncing.'**
  String syncMismatchBanner(String server);

  /// No description provided for @syncMismatchMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get syncMismatchMore;

  /// No description provided for @tagsReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the tags.'**
  String get tagsReadFailed;

  /// No description provided for @notesReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the notes.'**
  String get notesReadFailed;

  /// No description provided for @pathsReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the learning paths.'**
  String get pathsReadFailed;

  /// No description provided for @filesReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the files.'**
  String get filesReadFailed;

  /// No description provided for @tagPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagPickerTitle;

  /// No description provided for @tagPickerManage.
  ///
  /// In en, this message translates to:
  /// **'Manage tags'**
  String get tagPickerManage;

  /// No description provided for @tagPickerSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search or create a tag'**
  String get tagPickerSearchLabel;

  /// No description provided for @tagPickerCreate.
  ///
  /// In en, this message translates to:
  /// **'Create \"{name}\"'**
  String tagPickerCreate(String name);

  /// No description provided for @tagSheetCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create tag'**
  String get tagSheetCreateTitle;

  /// No description provided for @tagSheetEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit tag'**
  String get tagSheetEditTitle;

  /// No description provided for @tagSheetNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get tagSheetNameLabel;

  /// No description provided for @tagSheetNameHelper.
  ///
  /// In en, this message translates to:
  /// **'Capitals don\'t make another tag: \'Noun\' and \'noun\' are one.'**
  String get tagSheetNameHelper;

  /// No description provided for @tagSheetNameExists.
  ///
  /// In en, this message translates to:
  /// **'The tag \'{name}\' exists already.'**
  String tagSheetNameExists(String name);

  /// No description provided for @tagSheetNameMerges.
  ///
  /// In en, this message translates to:
  /// **'There is a tag \'{name}\' already: saving merges this one into it.'**
  String tagSheetNameMerges(String name);

  /// No description provided for @tagSheetColor.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get tagSheetColor;

  /// No description provided for @tagSheetCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get tagSheetCreate;

  /// No description provided for @tagSheetSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get tagSheetSave;

  /// No description provided for @tagManageTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage tags'**
  String get tagManageTitle;

  /// No description provided for @tagManageEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tags yet. Add one below.'**
  String get tagManageEmpty;

  /// No description provided for @tagManageAdd.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get tagManageAdd;

  /// A tag in the list of tags, with how many flashcards, notes and learning paths have it.
  ///
  /// In en, this message translates to:
  /// **'{name} ({count})'**
  String tagManageRow(String name, int count);

  /// No description provided for @tagManageEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit tag'**
  String get tagManageEdit;

  /// No description provided for @tagManageHideJellyfin.
  ///
  /// In en, this message translates to:
  /// **'Hide tags from Jellyfin while studying'**
  String get tagManageHideJellyfin;

  /// No description provided for @tagManageHideJellyfinHint.
  ///
  /// In en, this message translates to:
  /// **'The shows, episodes, artists and songs words were met in. They stay on the cards, to filter and study by.'**
  String get tagManageHideJellyfinHint;

  /// No description provided for @tagManageDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete tag'**
  String get tagManageDelete;

  /// No description provided for @tagDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the tag \'{name}\'?'**
  String tagDeleteTitle(String name);

  /// No description provided for @tagDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{It isn\'t on any flashcards.} =1{It is removed from 1 flashcard, on all your devices.} other{It is removed from {count} flashcards, on all your devices.}}'**
  String tagDeleteMessage(int count);

  /// No description provided for @tagDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get tagDeleteConfirm;

  /// No description provided for @tagDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted the tag \'{name}\''**
  String tagDeleted(String name);

  /// Switch in a study session's settings: the device's Do Not Disturb (Android) or no notification banners (GNOME) while a session is open
  ///
  /// In en, this message translates to:
  /// **'Quiet while studying'**
  String get studyQuiet;

  /// No description provided for @studyQuietHint.
  ///
  /// In en, this message translates to:
  /// **'Notifications keep quiet while a session is open, as they were again after it. On this device.'**
  String get studyQuietHint;

  /// In place of the switch where the system lets no app turn Do Not Disturb or Focus on (Windows, macOS, iOS)
  ///
  /// In en, this message translates to:
  /// **'Apps can\'t turn on Do Not Disturb or Focus here: turn it on yourself before you start.'**
  String get studyQuietElsewhere;

  /// No description provided for @studySettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Session settings'**
  String get studySettingsTitle;

  /// No description provided for @studySettingsFilterByTags.
  ///
  /// In en, this message translates to:
  /// **'Filter by tags'**
  String get studySettingsFilterByTags;

  /// No description provided for @studySettingsNoTags.
  ///
  /// In en, this message translates to:
  /// **'No content tags yet. Add tags to your cards to filter them here.'**
  String get studySettingsNoTags;

  /// No description provided for @studySettingsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get studySettingsReset;

  /// No description provided for @studySettingsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get studySettingsSave;

  /// No description provided for @studySettingsHeadsUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Heads up!'**
  String get studySettingsHeadsUpTitle;

  /// No description provided for @studySettingsHeadsUpBody.
  ///
  /// In en, this message translates to:
  /// **'The changes you’ve made will reload the session, and you’ll lose your current progress.'**
  String get studySettingsHeadsUpBody;

  /// No description provided for @studySettingsApplyChanges.
  ///
  /// In en, this message translates to:
  /// **'Apply changes'**
  String get studySettingsApplyChanges;

  /// No description provided for @studySettingsPerDay.
  ///
  /// In en, this message translates to:
  /// **' / day'**
  String get studySettingsPerDay;

  /// No description provided for @studySettingsMoreTags.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String studySettingsMoreTags(int count);

  /// No description provided for @cardTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get cardTagsLabel;

  /// No description provided for @cardTagsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add tags'**
  String get cardTagsAdd;

  /// No description provided for @cardTagsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit tags'**
  String get cardTagsEdit;

  /// No description provided for @tagChipsOverflow.
  ///
  /// In en, this message translates to:
  /// **'+{count, plural, =1{1 tag} other{{count} tags}}'**
  String tagChipsOverflow(int count);

  /// No description provided for @cardHints.
  ///
  /// In en, this message translates to:
  /// **'Hints'**
  String get cardHints;

  /// No description provided for @cardHint.
  ///
  /// In en, this message translates to:
  /// **'Hint {number}'**
  String cardHint(int number);

  /// No description provided for @cardAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add hint'**
  String get cardAddHint;

  /// No description provided for @cardRemoveHint.
  ///
  /// In en, this message translates to:
  /// **'Remove hint'**
  String get cardRemoveHint;

  /// No description provided for @cardExplanation.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get cardExplanation;

  /// No description provided for @cardAddExplanation.
  ///
  /// In en, this message translates to:
  /// **'Add explanation'**
  String get cardAddExplanation;

  /// No description provided for @cardRemoveExplanation.
  ///
  /// In en, this message translates to:
  /// **'Remove explanation'**
  String get cardRemoveExplanation;

  /// No description provided for @cardHintsSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Hint} other{Hints}}'**
  String cardHintsSheetTitle(int count);

  /// No description provided for @cardPreviousHint.
  ///
  /// In en, this message translates to:
  /// **'Previous hint'**
  String get cardPreviousHint;

  /// No description provided for @cardNextHint.
  ///
  /// In en, this message translates to:
  /// **'Next hint'**
  String get cardNextHint;

  /// No description provided for @cardReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get cardReport;

  /// No description provided for @cardSenses.
  ///
  /// In en, this message translates to:
  /// **'Senses'**
  String get cardSenses;

  /// No description provided for @cardDictionaryEntry.
  ///
  /// In en, this message translates to:
  /// **'Dictionary entry'**
  String get cardDictionaryEntry;

  /// No description provided for @cardDictionaryVersion.
  ///
  /// In en, this message translates to:
  /// **'Dictionary version'**
  String get cardDictionaryVersion;

  /// No description provided for @dictionaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Dictionary'**
  String get dictionaryTitle;

  /// A dictionary's title, by the language of its words and that of its meanings.
  ///
  /// In en, this message translates to:
  /// **'{words}–{meanings} dictionary'**
  String dictionaryNamed(String words, String meanings);

  /// Add material's entry opening the studyset's dictionary, named by its languages.
  ///
  /// In en, this message translates to:
  /// **'From the {words}–{meanings} dictionary'**
  String studysetFromDictionaryNamed(String words, String meanings);

  /// A language's name, by its primary language subtag; the tag itself for others.
  ///
  /// In en, this message translates to:
  /// **'{language, select, de{German} el{Greek} en{English} ja{Japanese} ko{Korean} zh{Chinese} other{{language}}}'**
  String languageName(String language);

  /// No description provided for @dictionarySearchHint.
  ///
  /// In en, this message translates to:
  /// **'A word in kanji, kana or romaji, or a meaning'**
  String get dictionarySearchHint;

  /// No description provided for @dictionarySearchHintWords.
  ///
  /// In en, this message translates to:
  /// **'A word, any form of it, or a meaning'**
  String get dictionarySearchHintWords;

  /// No description provided for @dictionaryNothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found for “{query}”.'**
  String dictionaryNothingFound(String query);

  /// No description provided for @dictionaryUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The dictionary can\'t be reached right now.'**
  String get dictionaryUnreachable;

  /// No description provided for @dictionaryRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get dictionaryRetry;

  /// No description provided for @dictionaryAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add the words. Try again.'**
  String get dictionaryAddFailed;

  /// No description provided for @addDestination.
  ///
  /// In en, this message translates to:
  /// **'Adds to {studyset}'**
  String addDestination(String studyset);

  /// No description provided for @addDestinationHint.
  ///
  /// In en, this message translates to:
  /// **'Where new cards go: this studyset or one of its topics'**
  String get addDestinationHint;

  /// No description provided for @dictionaryMakingCards.
  ///
  /// In en, this message translates to:
  /// **'Making the cards…'**
  String get dictionaryMakingCards;

  /// No description provided for @dictionaryNone.
  ///
  /// In en, this message translates to:
  /// **'This studyset\'s language has no dictionary on this instance.'**
  String get dictionaryNone;

  /// No description provided for @dictionaryAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get dictionaryAdd;

  /// No description provided for @dictionaryInStudyset.
  ///
  /// In en, this message translates to:
  /// **'In this studyset'**
  String get dictionaryInStudyset;

  /// No description provided for @dictionaryAdded.
  ///
  /// In en, this message translates to:
  /// **'Added “{word}”.'**
  String dictionaryAdded(String word);

  /// No description provided for @dictionaryLevels.
  ///
  /// In en, this message translates to:
  /// **'Add a whole level'**
  String get dictionaryLevels;

  /// No description provided for @dictionaryLevelsHint.
  ///
  /// In en, this message translates to:
  /// **'Every word of a level becomes a flashcard, in the order of the level\'s list, tagged with its level and word class. Words already in this studyset are left out.'**
  String get dictionaryLevelsHint;

  /// No description provided for @dictionaryLabelCommon.
  ///
  /// In en, this message translates to:
  /// **'Common'**
  String get dictionaryLabelCommon;

  /// No description provided for @dictionaryAddLevel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 word} other{Add {count} words}}'**
  String dictionaryAddLevel(int count);

  /// No description provided for @dictionaryAddingLevel.
  ///
  /// In en, this message translates to:
  /// **'Adding… {done} of {count}'**
  String dictionaryAddingLevel(int done, int count);

  /// No description provided for @dictionaryWordsAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new words.} =1{Added 1 word.} other{Added {count} words.}}'**
  String dictionaryWordsAdded(int count);

  /// No description provided for @dictionaryWordsSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 was in this studyset already.} other{{count} were in this studyset already.}}'**
  String dictionaryWordsSkipped(int count);

  /// No description provided for @dictionaryConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Add {count} words?'**
  String dictionaryConfirmTitle(int count);

  /// No description provided for @dictionaryConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Each becomes a flashcard in this studyset.'**
  String get dictionaryConfirmMessage;

  /// No description provided for @dictionaryConfirmAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get dictionaryConfirmAdd;

  /// No description provided for @dictionaryCredits.
  ///
  /// In en, this message translates to:
  /// **'Words from {sources}.'**
  String dictionaryCredits(String sources);

  /// No description provided for @dictionarySourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get dictionarySourcesTitle;

  /// No description provided for @dictionaryLookUp.
  ///
  /// In en, this message translates to:
  /// **'Look up in the dictionary'**
  String get dictionaryLookUp;

  /// No description provided for @dictionaryCharacterSearchHint.
  ///
  /// In en, this message translates to:
  /// **'A kanji or kana, a reading in kana or romaji, or a meaning'**
  String get dictionaryCharacterSearchHint;

  /// No description provided for @dictionaryTabWords.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get dictionaryTabWords;

  /// No description provided for @dictionaryTabCharacters.
  ///
  /// In en, this message translates to:
  /// **'Kanji & kana'**
  String get dictionaryTabCharacters;

  /// The tab of Chinese characters in a dictionary of Chinese.
  ///
  /// In en, this message translates to:
  /// **'Hanzi'**
  String get dictionaryTabCharactersChinese;

  /// The tab of Korean letters and Hanja in a dictionary of Korean.
  ///
  /// In en, this message translates to:
  /// **'Hangul & Hanja'**
  String get dictionaryTabCharactersKorean;

  /// The tab of Greek's letters in a dictionary of Greek.
  ///
  /// In en, this message translates to:
  /// **'Alphabet'**
  String get dictionaryTabCharactersGreek;

  /// No description provided for @dictionaryCharacterSearchHintChinese.
  ///
  /// In en, this message translates to:
  /// **'A character, its pinyin, or a meaning'**
  String get dictionaryCharacterSearchHintChinese;

  /// No description provided for @dictionaryCharacterSearchHintKorean.
  ///
  /// In en, this message translates to:
  /// **'A Hanja or Hangul letter, its sound, or a meaning'**
  String get dictionaryCharacterSearchHintKorean;

  /// No description provided for @dictionaryCharacterSearchHintGreek.
  ///
  /// In en, this message translates to:
  /// **'A letter or its name'**
  String get dictionaryCharacterSearchHintGreek;

  /// No description provided for @dictionaryGroupHsk.
  ///
  /// In en, this message translates to:
  /// **'HSK levels'**
  String get dictionaryGroupHsk;

  /// No description provided for @dictionaryGroupCommonCharacters.
  ///
  /// In en, this message translates to:
  /// **'In common use'**
  String get dictionaryGroupCommonCharacters;

  /// No description provided for @dictionaryGroupHongKongGrades.
  ///
  /// In en, this message translates to:
  /// **'Hong Kong school grades'**
  String get dictionaryGroupHongKongGrades;

  /// No description provided for @dictionaryGroupHangul.
  ///
  /// In en, this message translates to:
  /// **'Hangul'**
  String get dictionaryGroupHangul;

  /// No description provided for @dictionaryGroupEducationHanja.
  ///
  /// In en, this message translates to:
  /// **'Hanja taught in schools'**
  String get dictionaryGroupEducationHanja;

  /// No description provided for @dictionaryGroupGreek.
  ///
  /// In en, this message translates to:
  /// **'Letters'**
  String get dictionaryGroupGreek;

  /// No description provided for @dictionaryLabelHangul.
  ///
  /// In en, this message translates to:
  /// **'Hangul letters'**
  String get dictionaryLabelHangul;

  /// No description provided for @dictionaryLabelEducationHanja.
  ///
  /// In en, this message translates to:
  /// **'1,800 basic Hanja'**
  String get dictionaryLabelEducationHanja;

  /// No description provided for @dictionaryLabelGreek.
  ///
  /// In en, this message translates to:
  /// **'Greek alphabet'**
  String get dictionaryLabelGreek;

  /// No description provided for @dictionaryLabelCommonCharacters.
  ///
  /// In en, this message translates to:
  /// **'3,500 common characters'**
  String get dictionaryLabelCommonCharacters;

  /// No description provided for @dictionaryLabelHiragana.
  ///
  /// In en, this message translates to:
  /// **'Hiragana'**
  String get dictionaryLabelHiragana;

  /// No description provided for @dictionaryLabelKatakana.
  ///
  /// In en, this message translates to:
  /// **'Katakana'**
  String get dictionaryLabelKatakana;

  /// No description provided for @dictionaryGrade.
  ///
  /// In en, this message translates to:
  /// **'Grade {grade}'**
  String dictionaryGrade(int grade);

  /// No description provided for @dictionaryLabelSecondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary school'**
  String get dictionaryLabelSecondary;

  /// No description provided for @dictionaryGroupKana.
  ///
  /// In en, this message translates to:
  /// **'Kana'**
  String get dictionaryGroupKana;

  /// No description provided for @dictionaryGroupJlpt.
  ///
  /// In en, this message translates to:
  /// **'JLPT levels'**
  String get dictionaryGroupJlpt;

  /// No description provided for @dictionaryGroupGrades.
  ///
  /// In en, this message translates to:
  /// **'School grades'**
  String get dictionaryGroupGrades;

  /// No description provided for @dictionaryStrokes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 stroke} other{{count} strokes}}'**
  String dictionaryStrokes(int count);

  /// No description provided for @dictionaryTabRadicals.
  ///
  /// In en, this message translates to:
  /// **'Radicals'**
  String get dictionaryTabRadicals;

  /// No description provided for @dictionaryRadicalsHint.
  ///
  /// In en, this message translates to:
  /// **'The 214 radicals that dictionaries order kanji by, grouped by their strokes. Choose one for the kanji written with it.'**
  String get dictionaryRadicalsHint;

  /// No description provided for @dictionaryAllRadicals.
  ///
  /// In en, this message translates to:
  /// **'All radicals'**
  String get dictionaryAllRadicals;

  /// No description provided for @dictionaryRadicalNumber.
  ///
  /// In en, this message translates to:
  /// **'Radical {number}'**
  String dictionaryRadicalNumber(int number);

  /// No description provided for @dictionaryRadicalKanjiCount.
  ///
  /// In en, this message translates to:
  /// **'{count} kanji'**
  String dictionaryRadicalKanjiCount(int count);

  /// No description provided for @dictionaryRadicalNone.
  ///
  /// In en, this message translates to:
  /// **'The instance\'s dictionary has no kanji under this radical yet.'**
  String get dictionaryRadicalNone;

  /// No description provided for @dictionaryCharacterLevelsHint.
  ///
  /// In en, this message translates to:
  /// **'Every character of a level becomes a flashcard, in the order of the level\'s list, tagged with its level, school grade or script. Characters already in this studyset are left out.'**
  String get dictionaryCharacterLevelsHint;

  /// No description provided for @dictionaryAddCharacters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 character} other{Add {count} characters}}'**
  String dictionaryAddCharacters(int count);

  /// No description provided for @dictionaryCharactersAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new characters.} =1{Added 1 character.} other{Added {count} characters.}}'**
  String dictionaryCharactersAdded(int count);

  /// No description provided for @dictionaryConfirmCharactersTitle.
  ///
  /// In en, this message translates to:
  /// **'Add {count} characters?'**
  String dictionaryConfirmCharactersTitle(int count);

  /// No description provided for @dictionaryCharacterCredits.
  ///
  /// In en, this message translates to:
  /// **'Characters from {sources}.'**
  String dictionaryCharacterCredits(String sources);

  /// No description provided for @dictionaryUpdatesBehind.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 card is behind the dictionary: its entry was corrected since it was made.} other{{count} cards are behind the dictionary: their entries were corrected since they were made.}}'**
  String dictionaryUpdatesBehind(int count);

  /// No description provided for @dictionaryUpdatesTake.
  ///
  /// In en, this message translates to:
  /// **'Take the corrections'**
  String get dictionaryUpdatesTake;

  /// No description provided for @dictionaryUpdatesTaken.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 card updated.} other{{count} cards updated.}}'**
  String dictionaryUpdatesTaken(int count);

  /// No description provided for @dictionaryUpdatesToSettle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One has a change of yours there too: open it to choose.} other{{count} have a change of yours there too: open them to choose.}}'**
  String dictionaryUpdatesToSettle(int count);

  /// No description provided for @dictionaryUpdatesFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t take the corrections. Try again.'**
  String get dictionaryUpdatesFailed;

  /// No description provided for @kanjiStrokeOrder.
  ///
  /// In en, this message translates to:
  /// **'Stroke order'**
  String get kanjiStrokeOrder;

  /// No description provided for @kanjiPlayAgain.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get kanjiPlayAgain;

  /// No description provided for @kanjiNoStrokes.
  ///
  /// In en, this message translates to:
  /// **'There\'s no stroke order for this character.'**
  String get kanjiNoStrokes;

  /// No description provided for @kanjiComponents.
  ///
  /// In en, this message translates to:
  /// **'Components'**
  String get kanjiComponents;

  /// No description provided for @studySettingsCharacters.
  ///
  /// In en, this message translates to:
  /// **'Characters'**
  String get studySettingsCharacters;

  /// No description provided for @studySettingsWriteByHand.
  ///
  /// In en, this message translates to:
  /// **'Write by hand'**
  String get studySettingsWriteByHand;

  /// No description provided for @studySettingsWriteByHandDescription.
  ///
  /// In en, this message translates to:
  /// **'Kanji, hanzi, Hanja, kana, Hangul and words written with them are written stroke by stroke and checked as you go, on a schedule of their own (a Korean word letter by letter). Words written aren\'t quizzed or typed.'**
  String get studySettingsWriteByHandDescription;

  /// No description provided for @writingHint.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get writingHint;

  /// No description provided for @writingShow.
  ///
  /// In en, this message translates to:
  /// **'Show it'**
  String get writingShow;

  /// No description provided for @writingMistakes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No mistakes} =1{1 mistake} other{{count} mistakes}}'**
  String writingMistakes(int count);

  /// No description provided for @writingWrongOrder.
  ///
  /// In en, this message translates to:
  /// **'Not yet: that stroke comes later.'**
  String get writingWrongOrder;

  /// No description provided for @writingWrong.
  ///
  /// In en, this message translates to:
  /// **'That isn\'t the next stroke.'**
  String get writingWrong;

  /// No description provided for @writingSuggested.
  ///
  /// In en, this message translates to:
  /// **'{rating} suggested'**
  String writingSuggested(String rating);

  /// No description provided for @writingNoStrokes.
  ///
  /// In en, this message translates to:
  /// **'There\'s no stroke order for these characters: rate how well you knew them.'**
  String get writingNoStrokes;

  /// No description provided for @aboutDictionaries.
  ///
  /// In en, this message translates to:
  /// **'Dictionaries on this instance'**
  String get aboutDictionaries;

  /// No description provided for @aboutAppData.
  ///
  /// In en, this message translates to:
  /// **'Data in the app'**
  String get aboutAppData;

  /// No description provided for @cardReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report an error'**
  String get cardReportTitle;

  /// No description provided for @cardReportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Flag this card so you can find and fix it later.'**
  String get cardReportSubtitle;

  /// No description provided for @cardReportTypo.
  ///
  /// In en, this message translates to:
  /// **'Typo'**
  String get cardReportTypo;

  /// No description provided for @cardReportGrammar.
  ///
  /// In en, this message translates to:
  /// **'Grammar'**
  String get cardReportGrammar;

  /// No description provided for @cardReportContent.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get cardReportContent;

  /// No description provided for @cardReportOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get cardReportOther;

  /// No description provided for @cardReportNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get cardReportNote;

  /// No description provided for @cardReportNoteHint.
  ///
  /// In en, this message translates to:
  /// **'What needs fixing?'**
  String get cardReportNoteHint;

  /// No description provided for @cardReportSubmit.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get cardReportSubmit;

  /// No description provided for @cardReported.
  ///
  /// In en, this message translates to:
  /// **'Flagged for fixing'**
  String get cardReported;

  /// No description provided for @cardResolveReport.
  ///
  /// In en, this message translates to:
  /// **'Resolve report'**
  String get cardResolveReport;

  /// No description provided for @cardReportResolved.
  ///
  /// In en, this message translates to:
  /// **'Report resolved'**
  String get cardReportResolved;

  /// No description provided for @cardBuriedBadge.
  ///
  /// In en, this message translates to:
  /// **'Buried'**
  String get cardBuriedBadge;

  /// No description provided for @cardMadeByAssistant.
  ///
  /// In en, this message translates to:
  /// **'Made by an assistant. The mark goes once the card is edited.'**
  String get cardMadeByAssistant;

  /// No description provided for @cardUnbury.
  ///
  /// In en, this message translates to:
  /// **'Unbury'**
  String get cardUnbury;

  /// No description provided for @cardTileBuried.
  ///
  /// In en, this message translates to:
  /// **'Flashcard buried until tomorrow'**
  String get cardTileBuried;

  /// No description provided for @cardTileUnburied.
  ///
  /// In en, this message translates to:
  /// **'Flashcard unburied'**
  String get cardTileUnburied;

  /// No description provided for @cardDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete flashcard?'**
  String get cardDeleteTitle;

  /// No description provided for @cardDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'This flashcard will be removed from the studyset. You can undo this for a few seconds.'**
  String get cardDeleteMessage;

  /// No description provided for @cardDeleted.
  ///
  /// In en, this message translates to:
  /// **'Flashcard deleted'**
  String get cardDeleted;

  /// No description provided for @cardFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get cardFilter;

  /// No description provided for @cardFilterAllTags.
  ///
  /// In en, this message translates to:
  /// **'All tags'**
  String get cardFilterAllTags;

  /// No description provided for @cardFilterOff.
  ///
  /// In en, this message translates to:
  /// **'Remove filter'**
  String get cardFilterOff;

  /// No description provided for @cardFiltersClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get cardFiltersClear;

  /// No description provided for @cardFilterNothing.
  ///
  /// In en, this message translates to:
  /// **'No flashcards match the filters.'**
  String get cardFilterNothing;

  /// No description provided for @cardListFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the cards.'**
  String get cardListFailed;

  /// No description provided for @cardListMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get cardListMore;

  /// No description provided for @cardListManageTags.
  ///
  /// In en, this message translates to:
  /// **'Manage tags'**
  String get cardListManageTags;

  /// No description provided for @composerTitle.
  ///
  /// In en, this message translates to:
  /// **'Create flashcards'**
  String get composerTitle;

  /// No description provided for @composerTitleFor.
  ///
  /// In en, this message translates to:
  /// **'Create flashcards for \"{title}\"'**
  String composerTitleFor(String title);

  /// No description provided for @composerEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit flashcards'**
  String get composerEditTitle;

  /// No description provided for @composerEditTitleFor.
  ///
  /// In en, this message translates to:
  /// **'Edit flashcards in \"{title}\"'**
  String composerEditTitleFor(String title);

  /// No description provided for @composerSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get composerSaving;

  /// No description provided for @composerSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed — retry'**
  String get composerSaveFailed;

  /// No description provided for @composerAllSaved.
  ///
  /// In en, this message translates to:
  /// **'All changes saved'**
  String get composerAllSaved;

  /// No description provided for @composerNewFlashcard.
  ///
  /// In en, this message translates to:
  /// **'New flashcard'**
  String get composerNewFlashcard;

  /// No description provided for @composerCollapseStack.
  ///
  /// In en, this message translates to:
  /// **'Collapse stack'**
  String get composerCollapseStack;

  /// No description provided for @composerExpandStack.
  ///
  /// In en, this message translates to:
  /// **'Expand stack'**
  String get composerExpandStack;

  /// No description provided for @composerStatusSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get composerStatusSaving;

  /// No description provided for @composerStatusSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get composerStatusSaved;

  /// No description provided for @composerStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed'**
  String get composerStatusFailed;

  /// No description provided for @composerStatusUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Not finished'**
  String get composerStatusUnfinished;

  /// No description provided for @composerUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Not finished, so kept on this device alone and not studied yet. {reason}'**
  String composerUnfinished(String reason);

  /// No description provided for @composerGapField.
  ///
  /// In en, this message translates to:
  /// **'Fill in “{field}”.'**
  String composerGapField(String field);

  /// No description provided for @composerGapAnswers.
  ///
  /// In en, this message translates to:
  /// **'Add at least two answers.'**
  String get composerGapAnswers;

  /// No description provided for @composerGapEmptyAnswer.
  ///
  /// In en, this message translates to:
  /// **'Fill in every answer.'**
  String get composerGapEmptyAnswer;

  /// No description provided for @composerGapRightAnswer.
  ///
  /// In en, this message translates to:
  /// **'Mark at least one answer as correct.'**
  String get composerGapRightAnswer;

  /// No description provided for @composerGapRegion.
  ///
  /// In en, this message translates to:
  /// **'Pick the region on the map.'**
  String get composerGapRegion;

  /// No description provided for @composerGapMeaning.
  ///
  /// In en, this message translates to:
  /// **'Add a meaning.'**
  String get composerGapMeaning;

  /// No description provided for @composerGapMatching.
  ///
  /// In en, this message translates to:
  /// **'Add at least two categories and two items, and sort every item into a category so that none is empty.'**
  String get composerGapMatching;

  /// No description provided for @composerGapRecall.
  ///
  /// In en, this message translates to:
  /// **'Add a meaning or a reading.'**
  String get composerGapRecall;

  /// No description provided for @composerGapConflict.
  ///
  /// In en, this message translates to:
  /// **'Choose the version to keep of each part below.'**
  String get composerGapConflict;

  /// No description provided for @composerKeepWritten.
  ///
  /// In en, this message translates to:
  /// **'Keep what I wrote'**
  String get composerKeepWritten;

  /// No description provided for @composerWritten.
  ///
  /// In en, this message translates to:
  /// **'{field}: what you wrote'**
  String composerWritten(String field);

  /// No description provided for @composerSaveFailedInline.
  ///
  /// In en, this message translates to:
  /// **'Save failed.'**
  String get composerSaveFailedInline;

  /// No description provided for @composerRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get composerRetry;

  /// No description provided for @composerEmptyPane.
  ///
  /// In en, this message translates to:
  /// **'Add a flashcard to get started.'**
  String get composerEmptyPane;

  /// No description provided for @composerKindFlashcard.
  ///
  /// In en, this message translates to:
  /// **'Flashcard'**
  String get composerKindFlashcard;

  /// No description provided for @composerKindVocabulary.
  ///
  /// In en, this message translates to:
  /// **'Vocabulary'**
  String get composerKindVocabulary;

  /// No description provided for @composerKindMatching.
  ///
  /// In en, this message translates to:
  /// **'Matching'**
  String get composerKindMatching;

  /// No description provided for @composerKindMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get composerKindMap;

  /// No description provided for @composerKindCharacter.
  ///
  /// In en, this message translates to:
  /// **'Character'**
  String get composerKindCharacter;

  /// No description provided for @composerLabelFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get composerLabelFront;

  /// No description provided for @composerLabelQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get composerLabelQuestion;

  /// No description provided for @composerLabelExpression.
  ///
  /// In en, this message translates to:
  /// **'Expression'**
  String get composerLabelExpression;

  /// No description provided for @composerLabelPrompt.
  ///
  /// In en, this message translates to:
  /// **'Prompt'**
  String get composerLabelPrompt;

  /// No description provided for @composerLabelCharacter.
  ///
  /// In en, this message translates to:
  /// **'Character'**
  String get composerLabelCharacter;

  /// No description provided for @composerLabelBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get composerLabelBack;

  /// No description provided for @composerLabelAnswers.
  ///
  /// In en, this message translates to:
  /// **'Answers'**
  String get composerLabelAnswers;

  /// No description provided for @composerLabelAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get composerLabelAnswer;

  /// No description provided for @composerPlaceholderFront.
  ///
  /// In en, this message translates to:
  /// **'Add question'**
  String get composerPlaceholderFront;

  /// No description provided for @composerPlaceholderExpression.
  ///
  /// In en, this message translates to:
  /// **'Add expression'**
  String get composerPlaceholderExpression;

  /// No description provided for @composerPlaceholderPrompt.
  ///
  /// In en, this message translates to:
  /// **'Add prompt'**
  String get composerPlaceholderPrompt;

  /// No description provided for @composerPlaceholderCharacter.
  ///
  /// In en, this message translates to:
  /// **'Add a kanji or kana'**
  String get composerPlaceholderCharacter;

  /// No description provided for @composerAddAnswer.
  ///
  /// In en, this message translates to:
  /// **'Add answer'**
  String get composerAddAnswer;

  /// No description provided for @composerCorrectAnswer.
  ///
  /// In en, this message translates to:
  /// **'Correct answer'**
  String get composerCorrectAnswer;

  /// No description provided for @composerWrongAnswer.
  ///
  /// In en, this message translates to:
  /// **'Wrong answer'**
  String get composerWrongAnswer;

  /// Said when the person tries to turn the only right answer of a multiple-choice card wrong.
  ///
  /// In en, this message translates to:
  /// **'At least one answer must be right.'**
  String get composerOneAnswerRight;

  /// No description provided for @composerRemoveAnswer.
  ///
  /// In en, this message translates to:
  /// **'Remove answer'**
  String get composerRemoveAnswer;

  /// No description provided for @composerPin.
  ///
  /// In en, this message translates to:
  /// **'Pin {field}: keep it for the next card'**
  String composerPin(String field);

  /// No description provided for @composerUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin {field}: clear it for the next card'**
  String composerUnpin(String field);

  /// No description provided for @composerTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get composerTags;

  /// No description provided for @composerAddTags.
  ///
  /// In en, this message translates to:
  /// **'Add tags'**
  String get composerAddTags;

  /// No description provided for @composerMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get composerMoreActions;

  /// No description provided for @composerDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get composerDuplicate;

  /// No description provided for @composerClearFields.
  ///
  /// In en, this message translates to:
  /// **'Clear fields'**
  String get composerClearFields;

  /// No description provided for @composerDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get composerDelete;

  /// No description provided for @composerDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this flashcard?'**
  String get composerDeleteTitle;

  /// No description provided for @composerDeleteDraftMessage.
  ///
  /// In en, this message translates to:
  /// **'The draft will be removed from this session. It has not been saved.'**
  String get composerDeleteDraftMessage;

  /// No description provided for @composerDeleteSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'The flashcard will be removed from the studyset, on all your devices.'**
  String get composerDeleteSavedMessage;

  /// No description provided for @composerDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Discard unsaved flashcard?} other{Discard unsaved flashcards?}}'**
  String composerDiscardTitle(int count);

  /// No description provided for @composerDiscardMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 flashcard hasn\'t been saved yet. Leaving now will discard it.} other{{count} flashcards haven\'t been saved yet. Leaving now will discard them.}}'**
  String composerDiscardMessage(int count);

  /// No description provided for @composerDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get composerDiscardConfirm;

  /// No description provided for @composerStillSavingTitle.
  ///
  /// In en, this message translates to:
  /// **'Still saving'**
  String get composerStillSavingTitle;

  /// No description provided for @composerStillSavingMessage.
  ///
  /// In en, this message translates to:
  /// **'Your change is being saved, which takes longer than usual, as during a large sync. You can leave: your change is kept on this device, and saved at the latest when you next open these flashcards.'**
  String get composerStillSavingMessage;

  /// No description provided for @composerStillSavingLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get composerStillSavingLeave;

  /// No description provided for @composerStillSavingStay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get composerStillSavingStay;

  /// No description provided for @composerConflict.
  ///
  /// In en, this message translates to:
  /// **'This flashcard was changed in two ways at once: on two of your devices, or by you and by a correction from the dictionary or a new release of what it was copied from. Choose the version to keep of each part below.'**
  String get composerConflict;

  /// No description provided for @composerKeepThis.
  ///
  /// In en, this message translates to:
  /// **'Keep this'**
  String get composerKeepThis;

  /// No description provided for @formatRuby.
  ///
  /// In en, this message translates to:
  /// **'Text above (a pronunciation, a translation)'**
  String get formatRuby;

  /// No description provided for @formatRubyFurigana.
  ///
  /// In en, this message translates to:
  /// **'Furigana (a reading above the text)'**
  String get formatRubyFurigana;

  /// No description provided for @formatRubyPinyin.
  ///
  /// In en, this message translates to:
  /// **'Pinyin (above the characters)'**
  String get formatRubyPinyin;

  /// The format bar button over Chinese written in Taiwan: zhuyin (bopomofo) readings.
  ///
  /// In en, this message translates to:
  /// **'Zhuyin (above the characters)'**
  String get formatRubyZhuyin;

  /// The format bar button over Korean: a Hangul reading above Hanja.
  ///
  /// In en, this message translates to:
  /// **'Hangul (a reading above the Hanja)'**
  String get formatRubyHangul;

  /// No description provided for @rubyTitle.
  ///
  /// In en, this message translates to:
  /// **'Text above'**
  String get rubyTitle;

  /// No description provided for @rubyTitleFurigana.
  ///
  /// In en, this message translates to:
  /// **'Furigana'**
  String get rubyTitleFurigana;

  /// No description provided for @rubyTitlePinyin.
  ///
  /// In en, this message translates to:
  /// **'Pinyin'**
  String get rubyTitlePinyin;

  /// No description provided for @rubyTitleZhuyin.
  ///
  /// In en, this message translates to:
  /// **'Zhuyin'**
  String get rubyTitleZhuyin;

  /// No description provided for @rubyTitleHangul.
  ///
  /// In en, this message translates to:
  /// **'Hangul reading'**
  String get rubyTitleHangul;

  /// No description provided for @rubyText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get rubyText;

  /// No description provided for @rubyHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. a pronunciation or a translation'**
  String get rubyHint;

  /// No description provided for @rubyReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get rubyReading;

  /// No description provided for @rubyReadingHint.
  ///
  /// In en, this message translates to:
  /// **'In kana, e.g. かんじ'**
  String get rubyReadingHint;

  /// No description provided for @rubyHintPinyin.
  ///
  /// In en, this message translates to:
  /// **'With tone marks, e.g. hànzì'**
  String get rubyHintPinyin;

  /// No description provided for @rubyHintZhuyin.
  ///
  /// In en, this message translates to:
  /// **'With tone marks, e.g. ㄏㄢˋ ㄗˋ'**
  String get rubyHintZhuyin;

  /// No description provided for @rubyHintHangul.
  ///
  /// In en, this message translates to:
  /// **'In Hangul, e.g. 한자'**
  String get rubyHintHangul;

  /// No description provided for @rubySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get rubySave;

  /// No description provided for @rubyRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get rubyRemove;

  /// No description provided for @vocabularyReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get vocabularyReading;

  /// No description provided for @vocabularyReadingHint.
  ///
  /// In en, this message translates to:
  /// **'Kana reading'**
  String get vocabularyReadingHint;

  /// No description provided for @vocabularyMeanings.
  ///
  /// In en, this message translates to:
  /// **'Meanings'**
  String get vocabularyMeanings;

  /// No description provided for @vocabularyPrimaryMeaningHint.
  ///
  /// In en, this message translates to:
  /// **'Primary meaning'**
  String get vocabularyPrimaryMeaningHint;

  /// No description provided for @vocabularyMeaningHint.
  ///
  /// In en, this message translates to:
  /// **'Meaning'**
  String get vocabularyMeaningHint;

  /// No description provided for @vocabularyAddMeaning.
  ///
  /// In en, this message translates to:
  /// **'Add meaning'**
  String get vocabularyAddMeaning;

  /// No description provided for @vocabularyRemoveMeaning.
  ///
  /// In en, this message translates to:
  /// **'Remove meaning'**
  String get vocabularyRemoveMeaning;

  /// No description provided for @vocabularyGlossHint.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get vocabularyGlossHint;

  /// No description provided for @vocabularyAddGloss.
  ///
  /// In en, this message translates to:
  /// **'Add translation'**
  String get vocabularyAddGloss;

  /// No description provided for @vocabularyRemoveGloss.
  ///
  /// In en, this message translates to:
  /// **'Remove translation'**
  String get vocabularyRemoveGloss;

  /// No description provided for @vocabularyAddSense.
  ///
  /// In en, this message translates to:
  /// **'Add sense'**
  String get vocabularyAddSense;

  /// No description provided for @vocabularyRemoveSense.
  ///
  /// In en, this message translates to:
  /// **'Remove sense'**
  String get vocabularyRemoveSense;

  /// No description provided for @characterPrimaryMeaningHint.
  ///
  /// In en, this message translates to:
  /// **'Primary meaning, or a kana\'s romaji'**
  String get characterPrimaryMeaningHint;

  /// No description provided for @characterOnReadings.
  ///
  /// In en, this message translates to:
  /// **'On readings'**
  String get characterOnReadings;

  /// No description provided for @characterOnReadingsHint.
  ///
  /// In en, this message translates to:
  /// **'From Chinese, in katakana: ショク、ジキ'**
  String get characterOnReadingsHint;

  /// No description provided for @characterKunReadings.
  ///
  /// In en, this message translates to:
  /// **'Kun readings'**
  String get characterKunReadings;

  /// No description provided for @characterKunReadingsHint.
  ///
  /// In en, this message translates to:
  /// **'Japanese, in hiragana, okurigana after a dot: た.べる'**
  String get characterKunReadingsHint;

  /// No description provided for @characterOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get characterOn;

  /// No description provided for @characterKun.
  ///
  /// In en, this message translates to:
  /// **'Kun'**
  String get characterKun;

  /// No description provided for @characterPinyin.
  ///
  /// In en, this message translates to:
  /// **'Pinyin'**
  String get characterPinyin;

  /// No description provided for @characterEum.
  ///
  /// In en, this message translates to:
  /// **'Eum'**
  String get characterEum;

  /// No description provided for @characterHun.
  ///
  /// In en, this message translates to:
  /// **'Hun'**
  String get characterHun;

  /// No description provided for @characterPinyinReadings.
  ///
  /// In en, this message translates to:
  /// **'Pinyin'**
  String get characterPinyinReadings;

  /// No description provided for @characterPinyinReadingsHint.
  ///
  /// In en, this message translates to:
  /// **'With tone marks or numbers: shuǐ, shui3'**
  String get characterPinyinReadingsHint;

  /// No description provided for @characterEumReadings.
  ///
  /// In en, this message translates to:
  /// **'Sounds (eum)'**
  String get characterEumReadings;

  /// No description provided for @characterEumReadingsHint.
  ///
  /// In en, this message translates to:
  /// **'Sino-Korean, in Hangul: 수'**
  String get characterEumReadingsHint;

  /// No description provided for @characterHunReadings.
  ///
  /// In en, this message translates to:
  /// **'Native meanings (hun)'**
  String get characterHunReadings;

  /// No description provided for @characterHunReadingsHint.
  ///
  /// In en, this message translates to:
  /// **'Korean words for its meaning, in Hangul: 물'**
  String get characterHunReadingsHint;

  /// No description provided for @characterPrimaryMeaningHintLetter.
  ///
  /// In en, this message translates to:
  /// **'Primary meaning, or a letter\'s sound'**
  String get characterPrimaryMeaningHintLetter;

  /// No description provided for @composerPlaceholderCharacterChinese.
  ///
  /// In en, this message translates to:
  /// **'Add a character'**
  String get composerPlaceholderCharacterChinese;

  /// No description provided for @composerPlaceholderCharacterKorean.
  ///
  /// In en, this message translates to:
  /// **'Add a Hanja or Hangul letter'**
  String get composerPlaceholderCharacterKorean;

  /// No description provided for @composerPlaceholderCharacterGreek.
  ///
  /// In en, this message translates to:
  /// **'Add a letter'**
  String get composerPlaceholderCharacterGreek;

  /// No description provided for @vocabularyReadingHintPinyin.
  ///
  /// In en, this message translates to:
  /// **'Pinyin, with tone marks or numbers'**
  String get vocabularyReadingHintPinyin;

  /// No description provided for @vocabularyReadingHintPronunciation.
  ///
  /// In en, this message translates to:
  /// **'Pronunciation, where it differs from the spelling'**
  String get vocabularyReadingHintPronunciation;

  /// No description provided for @matchingCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get matchingCategories;

  /// No description provided for @matchingCategoriesHint.
  ///
  /// In en, this message translates to:
  /// **'The drop-zone cards learners drag items onto. Each category needs at least one item, so a card can\'t have more categories than items.'**
  String get matchingCategoriesHint;

  /// No description provided for @matchingCategory.
  ///
  /// In en, this message translates to:
  /// **'Category {number}'**
  String matchingCategory(int number);

  /// No description provided for @matchingAddCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get matchingAddCategory;

  /// No description provided for @matchingAddCategoryBlocked.
  ///
  /// In en, this message translates to:
  /// **'Add an item first: a card can\'t have more categories than items'**
  String get matchingAddCategoryBlocked;

  /// No description provided for @matchingRemoveCategory.
  ///
  /// In en, this message translates to:
  /// **'Remove category'**
  String get matchingRemoveCategory;

  /// No description provided for @matchingMinCategories.
  ///
  /// In en, this message translates to:
  /// **'At least two categories required'**
  String get matchingMinCategories;

  /// No description provided for @matchingItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get matchingItems;

  /// No description provided for @matchingItemsHint.
  ///
  /// In en, this message translates to:
  /// **'The draggable items. Assign every item to its correct category: an unassigned item can never be placed right.'**
  String get matchingItemsHint;

  /// No description provided for @matchingItem.
  ///
  /// In en, this message translates to:
  /// **'Item {number}'**
  String matchingItem(int number);

  /// No description provided for @matchingAddItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get matchingAddItem;

  /// No description provided for @matchingUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get matchingUnassigned;

  /// No description provided for @matchingRemoveItem.
  ///
  /// In en, this message translates to:
  /// **'Remove item'**
  String get matchingRemoveItem;

  /// No description provided for @matchingMinItems.
  ///
  /// In en, this message translates to:
  /// **'At least two items required'**
  String get matchingMinItems;

  /// No description provided for @cardTileOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get cardTileOptions;

  /// No description provided for @cardTileEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get cardTileEdit;

  /// No description provided for @cardTileDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get cardTileDelete;

  /// No description provided for @cardTileUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get cardTileUntitled;

  /// No description provided for @cardTileConflict.
  ///
  /// In en, this message translates to:
  /// **'Changed on two devices'**
  String get cardTileConflict;

  /// No description provided for @studyClose.
  ///
  /// In en, this message translates to:
  /// **'Close session'**
  String get studyClose;

  /// No description provided for @studyReviewsDueTitle.
  ///
  /// In en, this message translates to:
  /// **'You have reviews due'**
  String get studyReviewsDueTitle;

  /// No description provided for @studyReviewsDueBody.
  ///
  /// In en, this message translates to:
  /// **'{reviews, plural, =1{1 card is} other{{reviews} cards are}} due for review. Learning {news, plural, =1{1 new card} other{{news} new cards}} now will add to your review load.'**
  String studyReviewsDueBody(int reviews, int news);

  /// No description provided for @studyReviewsDueAllTagsNote.
  ///
  /// In en, this message translates to:
  /// **'“Review first” studies the whole backlog across every tag — your tag filter doesn\'t apply until it\'s clear.'**
  String get studyReviewsDueAllTagsNote;

  /// No description provided for @studyReviewFirst.
  ///
  /// In en, this message translates to:
  /// **'Review first'**
  String get studyReviewFirst;

  /// No description provided for @studyLearnAnyway.
  ///
  /// In en, this message translates to:
  /// **'Learn anyway'**
  String get studyLearnAnyway;

  /// No description provided for @studySettingsTagFilterPausedForBacklog.
  ///
  /// In en, this message translates to:
  /// **'This session is clearing your review backlog across every tag, so these tags aren\'t narrowing it. They apply again to your next session.'**
  String get studySettingsTagFilterPausedForBacklog;

  /// No description provided for @studyBuryCard.
  ///
  /// In en, this message translates to:
  /// **'Bury until tomorrow'**
  String get studyBuryCard;

  /// No description provided for @studyCardBuried.
  ///
  /// In en, this message translates to:
  /// **'Card buried until tomorrow'**
  String get studyCardBuried;

  /// No description provided for @studyUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get studyUndo;

  /// No description provided for @studyLockScreen.
  ///
  /// In en, this message translates to:
  /// **'Lock screen'**
  String get studyLockScreen;

  /// No description provided for @studyUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get studyUnlock;

  /// No description provided for @studyTapToUnlock.
  ///
  /// In en, this message translates to:
  /// **'Tap to unlock'**
  String get studyTapToUnlock;

  /// No description provided for @studyLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read this session.'**
  String get studyLoadFailed;

  /// No description provided for @studyRatingFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t keep your rating. Rate the card again.'**
  String get studyRatingFailed;

  /// No description provided for @studyRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get studyRetry;

  /// No description provided for @studyScopeTitle.
  ///
  /// In en, this message translates to:
  /// **'Study scope'**
  String get studyScopeTitle;

  /// No description provided for @studyScopeDescription.
  ///
  /// In en, this message translates to:
  /// **'This studyset has sub-studysets. Pick which cards to review.'**
  String get studyScopeDescription;

  /// No description provided for @studyScopeEverythingTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get studyScopeEverythingTitle;

  /// No description provided for @studyScopeEverythingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This studyset and all sub-studysets'**
  String get studyScopeEverythingSubtitle;

  /// No description provided for @studyScopeSelfTitle.
  ///
  /// In en, this message translates to:
  /// **'This studyset only'**
  String get studyScopeSelfTitle;

  /// No description provided for @studyScopeSelfSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Skip cards in sub-studysets'**
  String get studyScopeSelfSubtitle;

  /// No description provided for @studyBackFirstOn.
  ///
  /// In en, this message translates to:
  /// **'Showing the back of cards first: tap to revert'**
  String get studyBackFirstOn;

  /// No description provided for @studyBackFirstOff.
  ///
  /// In en, this message translates to:
  /// **'Show the back of cards first'**
  String get studyBackFirstOff;

  /// Above a study session's button under the mouse: the key doing the same.
  ///
  /// In en, this message translates to:
  /// **'Shortcut: [{key}]'**
  String studyShortcut(String key);

  /// The space bar, as a shortcut names it.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get studyKeySpace;

  /// No description provided for @studyShowAnswer.
  ///
  /// In en, this message translates to:
  /// **'Show answer'**
  String get studyShowAnswer;

  /// No description provided for @studyCheck.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get studyCheck;

  /// No description provided for @studyComesBackIn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in 1 card} other{in {count} cards}}'**
  String studyComesBackIn(int count);

  /// No description provided for @studyComesBackAtEnd.
  ///
  /// In en, this message translates to:
  /// **'at the end'**
  String get studyComesBackAtEnd;

  /// No description provided for @studyComesBackNow.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get studyComesBackNow;

  /// No description provided for @studySelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all that apply'**
  String get studySelectAll;

  /// No description provided for @studySelectOne.
  ///
  /// In en, this message translates to:
  /// **'Select the correct answer'**
  String get studySelectOne;

  /// No description provided for @studyMatchingInstructions.
  ///
  /// In en, this message translates to:
  /// **'DRAG AND DROP ONTO CARDS ABOVE'**
  String get studyMatchingInstructions;

  /// No description provided for @studyMatchingAllPlaced.
  ///
  /// In en, this message translates to:
  /// **'All placed'**
  String get studyMatchingAllPlaced;

  /// No description provided for @studyMatchingDropHere.
  ///
  /// In en, this message translates to:
  /// **'Drop here'**
  String get studyMatchingDropHere;

  /// No description provided for @studyMapTapPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap a region to answer'**
  String get studyMapTapPrompt;

  /// No description provided for @studyMapSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected: {label}'**
  String studyMapSelected(String label);

  /// No description provided for @studyCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get studyCorrect;

  /// No description provided for @studyCorrectLabel.
  ///
  /// In en, this message translates to:
  /// **'Correct — {label}'**
  String studyCorrectLabel(String label);

  /// No description provided for @studyMapAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer: {answer}'**
  String studyMapAnswer(String answer);

  /// No description provided for @studyMapPickedAnswer.
  ///
  /// In en, this message translates to:
  /// **'You picked {picked} · Answer: {answer}'**
  String studyMapPickedAnswer(String picked, String answer);

  /// No description provided for @studyRatingBad.
  ///
  /// In en, this message translates to:
  /// **'Bad'**
  String get studyRatingBad;

  /// No description provided for @studyRatingOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get studyRatingOk;

  /// No description provided for @studyRatingGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get studyRatingGood;

  /// No description provided for @studyRatingPerfect.
  ///
  /// In en, this message translates to:
  /// **'Perfect'**
  String get studyRatingPerfect;

  /// Above the buttons going on past the day's limits, once a session has nothing left within them
  ///
  /// In en, this message translates to:
  /// **'That\'s today\'s limit. Keep going?'**
  String get studyPastLimits;

  /// Starts more new cards past the day's limit, for this session alone
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One more round: 1 new card} other{One more round: {count} new cards}}'**
  String studyMoreNew(int count);

  /// Reviews the cards due by the end of tomorrow now, for this session alone
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Review 1 card ahead} other{Review {count} cards ahead}}'**
  String studyReviewAhead(int count);

  /// No description provided for @studyNothingTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to study right now'**
  String get studyNothingTitle;

  /// No description provided for @studyNothingBody.
  ///
  /// In en, this message translates to:
  /// **'Come back later when more cards are due.'**
  String get studyNothingBody;

  /// No description provided for @studyNextDue.
  ///
  /// In en, this message translates to:
  /// **'The next card is due in {interval}.'**
  String studyNextDue(String interval);

  /// No description provided for @studyDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get studyDone;

  /// No description provided for @studySessionComplete.
  ///
  /// In en, this message translates to:
  /// **'Session complete'**
  String get studySessionComplete;

  /// No description provided for @studyProgressReviewed.
  ///
  /// In en, this message translates to:
  /// **'{reviewed} / {total} reviewed'**
  String studyProgressReviewed(int reviewed, int total);

  /// No description provided for @studyReviewedCount.
  ///
  /// In en, this message translates to:
  /// **'{reviewed} reviewed'**
  String studyReviewedCount(int reviewed);

  /// No description provided for @studyStatCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get studyStatCards;

  /// No description provided for @studyStatAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get studyStatAccuracy;

  /// No description provided for @studyStatTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get studyStatTime;

  /// No description provided for @studyDurationSec.
  ///
  /// In en, this message translates to:
  /// **'{sec} sec'**
  String studyDurationSec(int sec);

  /// No description provided for @studyDurationMin.
  ///
  /// In en, this message translates to:
  /// **'{min} min'**
  String studyDurationMin(int min);

  /// No description provided for @studyDurationMinSec.
  ///
  /// In en, this message translates to:
  /// **'{min} min {sec} sec'**
  String studyDurationMinSec(int min, int sec);

  /// No description provided for @studyLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this study session?'**
  String get studyLeaveTitle;

  /// No description provided for @studyLeaveRated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Your ratings so far are saved, but the last card in this round will be discarded if you leave now.} other{Your ratings so far are saved, but the {count} cards still left in this round will be discarded if you leave now.}}'**
  String studyLeaveRated(int count);

  /// No description provided for @studyLeaveUnrated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You haven’t rated this card yet — leaving ends the session without recording any progress for this round.} other{You haven’t rated any of the {count} cards in this round yet — leaving ends the session without recording any progress for it.}}'**
  String studyLeaveUnrated(int count);

  /// No description provided for @studyLeaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get studyLeaveConfirm;

  /// No description provided for @studyKeepStudying.
  ///
  /// In en, this message translates to:
  /// **'Keep studying'**
  String get studyKeepStudying;

  /// No description provided for @studyInMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in 1 min} other{in {count} min}}'**
  String studyInMinutes(int count);

  /// No description provided for @studyInHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in 1 hour} other{in {count} hours}}'**
  String studyInHours(int count);

  /// No description provided for @studyInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in 1 day} other{in {count} days}}'**
  String studyInDays(int count);

  /// No description provided for @studyInMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in 1 month} other{in {count} months}}'**
  String studyInMonths(int count);

  /// No description provided for @studyInYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in 1 year} other{in {count} years}}'**
  String studyInYears(int count);

  /// No description provided for @studyContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue learning'**
  String get studyContinue;

  /// No description provided for @studyPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous card'**
  String get studyPrevious;

  /// No description provided for @studySkipCard.
  ///
  /// In en, this message translates to:
  /// **'Skip card'**
  String get studySkipCard;

  /// No description provided for @studyMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String studyMinutes(int count);

  /// No description provided for @studyHours.
  ///
  /// In en, this message translates to:
  /// **'{count} h'**
  String studyHours(int count);

  /// No description provided for @studyDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String studyDays(int count);

  /// No description provided for @studyMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month} other{{count} months}}'**
  String studyMonths(int count);

  /// No description provided for @studyYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year} other{{count} years}}'**
  String studyYears(int count);

  /// No description provided for @studyFilteredBy.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Narrowed to 1 tag} other{Narrowed to {count} tags}}'**
  String studyFilteredBy(int count);

  /// No description provided for @studySettingsCardsPerRound.
  ///
  /// In en, this message translates to:
  /// **'Cards per round'**
  String get studySettingsCardsPerRound;

  /// No description provided for @studySettingsNewPerDay.
  ///
  /// In en, this message translates to:
  /// **'New cards per day'**
  String get studySettingsNewPerDay;

  /// No description provided for @studyOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Study options'**
  String get studyOptionsTitle;

  /// No description provided for @studyOptionsDescription.
  ///
  /// In en, this message translates to:
  /// **'How many cards this studyset brings a day, and which come first, on every device. The studysets inside it keep their own.'**
  String get studyOptionsDescription;

  /// No description provided for @studyOptionsReviewsPerDay.
  ///
  /// In en, this message translates to:
  /// **'Reviews per day'**
  String get studyOptionsReviewsPerDay;

  /// No description provided for @studyOptionsOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get studyOptionsOrder;

  /// No description provided for @studyOptionsReviewsFirst.
  ///
  /// In en, this message translates to:
  /// **'Reviews first'**
  String get studyOptionsReviewsFirst;

  /// No description provided for @studyOptionsMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get studyOptionsMixed;

  /// No description provided for @studyOptionsNewFirst.
  ///
  /// In en, this message translates to:
  /// **'New first'**
  String get studyOptionsNewFirst;

  /// No description provided for @studyOptionsReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to defaults'**
  String get studyOptionsReset;

  /// No description provided for @studySettingsUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get studySettingsUnlimited;

  /// No description provided for @studySettingsSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get studySettingsSortBy;

  /// No description provided for @studySettingsLearnMode.
  ///
  /// In en, this message translates to:
  /// **'Learn mode'**
  String get studySettingsLearnMode;

  /// No description provided for @studyModeSpaced.
  ///
  /// In en, this message translates to:
  /// **'Spaced repetition'**
  String get studyModeSpaced;

  /// No description provided for @studyModeSpacedHint.
  ///
  /// In en, this message translates to:
  /// **'Due cards on their schedules; ratings move them.'**
  String get studyModeSpacedHint;

  /// No description provided for @studyModeCram.
  ///
  /// In en, this message translates to:
  /// **'Cram'**
  String get studyModeCram;

  /// No description provided for @studyModeCramHint.
  ///
  /// In en, this message translates to:
  /// **'Walk every card without touching the schedules.'**
  String get studyModeCramHint;

  /// No description provided for @studySettingsVocabulary.
  ///
  /// In en, this message translates to:
  /// **'Vocabulary'**
  String get studySettingsVocabulary;

  /// No description provided for @studySettingsMultipleChoice.
  ///
  /// In en, this message translates to:
  /// **'Multiple choice'**
  String get studySettingsMultipleChoice;

  /// No description provided for @studySettingsQuizMcDescription.
  ///
  /// In en, this message translates to:
  /// **'Show vocabulary cards as a multiple-choice question, with wrong answers drawn from other vocabulary in this set.'**
  String get studySettingsQuizMcDescription;

  /// No description provided for @studySettingsTypeReading.
  ///
  /// In en, this message translates to:
  /// **'Type the reading'**
  String get studySettingsTypeReading;

  /// No description provided for @studySettingsTypeReadingDescription.
  ///
  /// In en, this message translates to:
  /// **'Words with kanji ask for their reading, typed in kana (romaji turn into kana as you type); Chinese words for their pinyin (tone numbers turn into marks: ni3 becomes nǐ).'**
  String get studySettingsTypeReadingDescription;

  /// No description provided for @studyTypedHint.
  ///
  /// In en, this message translates to:
  /// **'The reading, in kana or romaji'**
  String get studyTypedHint;

  /// No description provided for @studyTypedHintPinyin.
  ///
  /// In en, this message translates to:
  /// **'The pinyin, with tone numbers or marks'**
  String get studyTypedHintPinyin;

  /// No description provided for @studyTypedRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get studyTypedRight;

  /// No description provided for @studyTypedWrong.
  ///
  /// In en, this message translates to:
  /// **'You typed {answer}'**
  String studyTypedWrong(String answer);

  /// No description provided for @studyAspectMeaning.
  ///
  /// In en, this message translates to:
  /// **'Meaning'**
  String get studyAspectMeaning;

  /// No description provided for @studyAspectReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get studyAspectReading;

  /// No description provided for @studyAspectExpression.
  ///
  /// In en, this message translates to:
  /// **'Expression'**
  String get studyAspectExpression;

  /// No description provided for @studyAspectMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get studyAspectMixed;

  /// No description provided for @studySettingsAspectDescription.
  ///
  /// In en, this message translates to:
  /// **'What to recall — the meaning, the reading (kana, pinyin), or the expression itself (shown the meaning). Mixed varies meaning and reading per card; cards that can’t be quizzed stay a normal flip.'**
  String get studySettingsAspectDescription;

  /// No description provided for @studySortOldestFirst.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get studySortOldestFirst;

  /// No description provided for @studySortRandom.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get studySortRandom;

  /// No description provided for @studySortNewestFirst.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get studySortNewestFirst;

  /// No description provided for @studyLimitNewPerDay.
  ///
  /// In en, this message translates to:
  /// **'Limit new cards per day'**
  String get studyLimitNewPerDay;

  /// No description provided for @studyLimitReviewsPerDay.
  ///
  /// In en, this message translates to:
  /// **'Limit reviews per day'**
  String get studyLimitReviewsPerDay;

  /// No description provided for @studysetMenuReset.
  ///
  /// In en, this message translates to:
  /// **'Reset progress'**
  String get studysetMenuReset;

  /// No description provided for @studysetResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset progress?'**
  String get studysetResetTitle;

  /// No description provided for @studysetResetMessage.
  ///
  /// In en, this message translates to:
  /// **'What you choose starts afresh, in it and in the studysets inside it, on all your devices. Your study history stays. You can undo this for a few seconds.'**
  String get studysetResetMessage;

  /// No description provided for @studysetResetCards.
  ///
  /// In en, this message translates to:
  /// **'Flashcards'**
  String get studysetResetCards;

  /// No description provided for @studysetResetCardsDetail.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 flashcard starts again as new} other{{count} flashcards start again as new}}'**
  String studysetResetCardsDetail(int count);

  /// No description provided for @studysetResetPdfs.
  ///
  /// In en, this message translates to:
  /// **'Reading of PDFs'**
  String get studysetResetPdfs;

  /// No description provided for @studysetResetPdfsDetail.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 PDF is read from its first page again} other{{count} PDFs are read from their first page again}}'**
  String studysetResetPdfsDetail(int count);

  /// No description provided for @studysetResetPaths.
  ///
  /// In en, this message translates to:
  /// **'Learning paths'**
  String get studysetResetPaths;

  /// No description provided for @studysetResetPathsDetail.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 learning path starts from its first step again} other{{count} learning paths start from their first step again}}'**
  String studysetResetPathsDetail(int count);

  /// No description provided for @studysetResetNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing in it has progress yet.'**
  String get studysetResetNothing;

  /// No description provided for @studysetResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get studysetResetConfirm;

  /// No description provided for @studysetResetDone.
  ///
  /// In en, this message translates to:
  /// **'Progress reset'**
  String get studysetResetDone;

  /// No description provided for @mapUnknown.
  ///
  /// In en, this message translates to:
  /// **'This map needs a newer version of the app.'**
  String get mapUnknown;

  /// No description provided for @mapPickRegion.
  ///
  /// In en, this message translates to:
  /// **'Choose a part of the map, then tap the region that answers the question. Tiny places have a ring; where rings crowd, zoom in.'**
  String get mapPickRegion;

  /// No description provided for @mapNonePicked.
  ///
  /// In en, this message translates to:
  /// **'No region picked yet'**
  String get mapNonePicked;

  /// No description provided for @mapPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick the region'**
  String get mapPickTitle;

  /// No description provided for @mapNameJapan.
  ///
  /// In en, this message translates to:
  /// **'Japan'**
  String get mapNameJapan;

  /// No description provided for @mapNameWorld.
  ///
  /// In en, this message translates to:
  /// **'World'**
  String get mapNameWorld;

  /// No description provided for @mapPrefectures.
  ///
  /// In en, this message translates to:
  /// **'Prefectures'**
  String get mapPrefectures;

  /// No description provided for @mapZoomNote.
  ///
  /// In en, this message translates to:
  /// **'Ctrl + scroll to zoom'**
  String get mapZoomNote;

  /// No description provided for @mapZoomNoteMac.
  ///
  /// In en, this message translates to:
  /// **'⌘ + scroll to zoom'**
  String get mapZoomNoteMac;

  /// No description provided for @mapGroupHokkaido.
  ///
  /// In en, this message translates to:
  /// **'Hokkaidō'**
  String get mapGroupHokkaido;

  /// No description provided for @mapGroupTohoku.
  ///
  /// In en, this message translates to:
  /// **'Tōhoku'**
  String get mapGroupTohoku;

  /// No description provided for @mapGroupKanto.
  ///
  /// In en, this message translates to:
  /// **'Kantō'**
  String get mapGroupKanto;

  /// No description provided for @mapGroupChubu.
  ///
  /// In en, this message translates to:
  /// **'Chūbu'**
  String get mapGroupChubu;

  /// No description provided for @mapGroupKansai.
  ///
  /// In en, this message translates to:
  /// **'Kansai'**
  String get mapGroupKansai;

  /// No description provided for @mapGroupChugoku.
  ///
  /// In en, this message translates to:
  /// **'Chūgoku'**
  String get mapGroupChugoku;

  /// No description provided for @mapGroupShikoku.
  ///
  /// In en, this message translates to:
  /// **'Shikoku'**
  String get mapGroupShikoku;

  /// No description provided for @mapGroupKyushu.
  ///
  /// In en, this message translates to:
  /// **'Kyūshū'**
  String get mapGroupKyushu;

  /// No description provided for @mapGroupOkinawa.
  ///
  /// In en, this message translates to:
  /// **'Okinawa'**
  String get mapGroupOkinawa;

  /// No description provided for @mapGroupEurope.
  ///
  /// In en, this message translates to:
  /// **'Europe'**
  String get mapGroupEurope;

  /// No description provided for @mapGroupAfrica.
  ///
  /// In en, this message translates to:
  /// **'Africa'**
  String get mapGroupAfrica;

  /// No description provided for @mapGroupWestAsia.
  ///
  /// In en, this message translates to:
  /// **'Western Asia'**
  String get mapGroupWestAsia;

  /// No description provided for @mapGroupSouthAsia.
  ///
  /// In en, this message translates to:
  /// **'Central and South Asia'**
  String get mapGroupSouthAsia;

  /// No description provided for @mapGroupEastAsia.
  ///
  /// In en, this message translates to:
  /// **'East Asia'**
  String get mapGroupEastAsia;

  /// No description provided for @mapGroupSoutheastAsia.
  ///
  /// In en, this message translates to:
  /// **'Southeast Asia'**
  String get mapGroupSoutheastAsia;

  /// No description provided for @mapGroupNorthAmerica.
  ///
  /// In en, this message translates to:
  /// **'North America'**
  String get mapGroupNorthAmerica;

  /// No description provided for @mapGroupCentralAmerica.
  ///
  /// In en, this message translates to:
  /// **'Central America and the Caribbean'**
  String get mapGroupCentralAmerica;

  /// No description provided for @mapGroupSouthAmerica.
  ///
  /// In en, this message translates to:
  /// **'South America'**
  String get mapGroupSouthAmerica;

  /// No description provided for @mapGroupOceania.
  ///
  /// In en, this message translates to:
  /// **'Oceania'**
  String get mapGroupOceania;

  /// No description provided for @composerPlaceholderQuestion.
  ///
  /// In en, this message translates to:
  /// **'Add question'**
  String get composerPlaceholderQuestion;

  /// No description provided for @composerLabelRegion.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get composerLabelRegion;

  /// No description provided for @composerRegionPick.
  ///
  /// In en, this message translates to:
  /// **'Tap to pick the region on the map'**
  String get composerRegionPick;

  /// No description provided for @homeStreakTooltip.
  ///
  /// In en, this message translates to:
  /// **'Study streak'**
  String get homeStreakTooltip;

  /// No description provided for @homeEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Home'**
  String get homeEditTitle;

  /// No description provided for @homeArrange.
  ///
  /// In en, this message translates to:
  /// **'Arrange widgets'**
  String get homeArrange;

  /// No description provided for @homeDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get homeDone;

  /// No description provided for @homeDragToReorder.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder'**
  String get homeDragToReorder;

  /// No description provided for @homeShowWidget.
  ///
  /// In en, this message translates to:
  /// **'Show {label}'**
  String homeShowWidget(String label);

  /// No description provided for @homeHideWidget.
  ///
  /// In en, this message translates to:
  /// **'Hide {label}'**
  String homeHideWidget(String label);

  /// No description provided for @homeAllHidden.
  ///
  /// In en, this message translates to:
  /// **'All widgets are hidden'**
  String get homeAllHidden;

  /// No description provided for @homeAllHiddenBody.
  ///
  /// In en, this message translates to:
  /// **'Bring some back to fill your dashboard.'**
  String get homeAllHiddenBody;

  /// No description provided for @homeCustomise.
  ///
  /// In en, this message translates to:
  /// **'Customise'**
  String get homeCustomise;

  /// No description provided for @homeWidgetGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get homeWidgetGoal;

  /// No description provided for @homeWidgetWeek.
  ///
  /// In en, this message translates to:
  /// **'Week overview'**
  String get homeWidgetWeek;

  /// No description provided for @homeWidgetActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity heatmap'**
  String get homeWidgetActivity;

  /// No description provided for @homeActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Your activity'**
  String get homeActivityTitle;

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day streak} other{{count} day streak}}'**
  String streakDays(num count);

  /// No description provided for @streakStart.
  ///
  /// In en, this message translates to:
  /// **'Study today to start your streak.'**
  String get streakStart;

  /// No description provided for @streakGrow.
  ///
  /// In en, this message translates to:
  /// **'Keep it going: study at least once a day to grow your streak.'**
  String get streakGrow;

  /// No description provided for @streakFirstDay.
  ///
  /// In en, this message translates to:
  /// **'Review some cards today to light the first day.'**
  String get streakFirstDay;

  /// No description provided for @streakComeBack.
  ///
  /// In en, this message translates to:
  /// **'Come back tomorrow to keep your streak.'**
  String get streakComeBack;

  /// No description provided for @streakKeepAlive.
  ///
  /// In en, this message translates to:
  /// **'Study today to keep your streak alive.'**
  String get streakKeepAlive;

  /// No description provided for @goalEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit study goal'**
  String get goalEditTitle;

  /// No description provided for @goalSetTitle.
  ///
  /// In en, this message translates to:
  /// **'Set a study goal'**
  String get goalSetTitle;

  /// No description provided for @goalDescriptionDaily.
  ///
  /// In en, this message translates to:
  /// **'Review a number of flashcards each day. Every card you rate counts.'**
  String get goalDescriptionDaily;

  /// No description provided for @goalDescriptionWeekly.
  ///
  /// In en, this message translates to:
  /// **'Review a number of flashcards each week, from Monday. Every card you rate counts.'**
  String get goalDescriptionWeekly;

  /// No description provided for @goalPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get goalPeriod;

  /// No description provided for @goalPerDay.
  ///
  /// In en, this message translates to:
  /// **'Per day'**
  String get goalPerDay;

  /// No description provided for @goalPerWeek.
  ///
  /// In en, this message translates to:
  /// **'Per week'**
  String get goalPerWeek;

  /// No description provided for @goalCardsPerDay.
  ///
  /// In en, this message translates to:
  /// **'Cards per day'**
  String get goalCardsPerDay;

  /// No description provided for @goalCardsPerWeek.
  ///
  /// In en, this message translates to:
  /// **'Cards per week'**
  String get goalCardsPerWeek;

  /// No description provided for @goalSave.
  ///
  /// In en, this message translates to:
  /// **'Save goal'**
  String get goalSave;

  /// No description provided for @goalRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove goal'**
  String get goalRemove;

  /// No description provided for @goalEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review a set number of cards each day or week.'**
  String get goalEmptySubtitle;

  /// No description provided for @goalDailyHeadline.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get goalDailyHeadline;

  /// No description provided for @goalWeeklyHeadline.
  ///
  /// In en, this message translates to:
  /// **'Weekly goal'**
  String get goalWeeklyHeadline;

  /// No description provided for @goalProgressToday.
  ///
  /// In en, this message translates to:
  /// **'{reviewed} of {target} cards today'**
  String goalProgressToday(int reviewed, int target);

  /// No description provided for @goalProgressThisWeek.
  ///
  /// In en, this message translates to:
  /// **'{reviewed} of {target} cards this week'**
  String goalProgressThisWeek(int reviewed, int target);

  /// No description provided for @goalMet.
  ///
  /// In en, this message translates to:
  /// **'Goal met: nice work!'**
  String get goalMet;

  /// No description provided for @goalRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count} to go'**
  String goalRemaining(int count);

  /// No description provided for @weekToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get weekToday;

  /// No description provided for @weekPreviousDay.
  ///
  /// In en, this message translates to:
  /// **'Previous day'**
  String get weekPreviousDay;

  /// No description provided for @weekNextDay.
  ///
  /// In en, this message translates to:
  /// **'Next day'**
  String get weekNextDay;

  /// No description provided for @weekRestDay.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get weekRestDay;

  /// No description provided for @heatmapLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get heatmapLess;

  /// No description provided for @heatmapMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get heatmapMore;

  /// No description provided for @heatmapTotal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 activity in the last year} other{{count} activities in the last year}}'**
  String heatmapTotal(int count);

  /// No description provided for @heatmapDay.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 activity} other{{count} activities}} · {date}'**
  String heatmapDay(int count, String date);

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @moreInfo.
  ///
  /// In en, this message translates to:
  /// **'More info'**
  String get moreInfo;

  /// No description provided for @moreInfoCreated.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get moreInfoCreated;

  /// No description provided for @moreInfoModified.
  ///
  /// In en, this message translates to:
  /// **'Last modified'**
  String get moreInfoModified;

  /// No description provided for @moreInfoItemId.
  ///
  /// In en, this message translates to:
  /// **'Item ID'**
  String get moreInfoItemId;

  /// No description provided for @moreInfoStudysetId.
  ///
  /// In en, this message translates to:
  /// **'Studyset ID'**
  String get moreInfoStudysetId;

  /// No description provided for @moreInfoPdfId.
  ///
  /// In en, this message translates to:
  /// **'PDF source ID'**
  String get moreInfoPdfId;

  /// No description provided for @moreInfoParentId.
  ///
  /// In en, this message translates to:
  /// **'Parent ID'**
  String get moreInfoParentId;

  /// No description provided for @moreInfoFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get moreInfoFile;

  /// No description provided for @moreInfoReviews.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get moreInfoReviews;

  /// No description provided for @moreInfoReviewCount.
  ///
  /// In en, this message translates to:
  /// **'Review count'**
  String get moreInfoReviewCount;

  /// No description provided for @moreInfoLastReviewed.
  ///
  /// In en, this message translates to:
  /// **'Last reviewed'**
  String get moreInfoLastReviewed;

  /// No description provided for @commonTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonTryAgain;

  /// No description provided for @personDataFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this device\'s data.'**
  String get personDataFailed;

  /// No description provided for @sessionUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the server.'**
  String get sessionUnreachable;

  /// No description provided for @notFoundGone.
  ///
  /// In en, this message translates to:
  /// **'This no longer exists. It may have been deleted on another device.'**
  String get notFoundGone;

  /// No description provided for @studysetBackToLibrary.
  ///
  /// In en, this message translates to:
  /// **'Back to library'**
  String get studysetBackToLibrary;

  /// No description provided for @fileImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get fileImage;

  /// No description provided for @fileSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get fileSound;

  /// No description provided for @fileImageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This image isn\'t on this device yet. It shows once it\'s uploaded and you\'re online.'**
  String get fileImageUnavailable;

  /// No description provided for @fileImageUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This image can\'t be shown. Its file may be damaged, or in a format this device can\'t read.'**
  String get fileImageUnreadable;

  /// No description provided for @fileFromElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Files from the web aren\'t shown.'**
  String get fileFromElsewhere;

  /// No description provided for @filePlaySound.
  ///
  /// In en, this message translates to:
  /// **'Play sound'**
  String get filePlaySound;

  /// No description provided for @fileStopSound.
  ///
  /// In en, this message translates to:
  /// **'Stop sound'**
  String get fileStopSound;

  /// No description provided for @fileSoundUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This sound isn\'t on this device yet. It plays once it\'s uploaded and you\'re online.'**
  String get fileSoundUnavailable;

  /// No description provided for @fileSoundUnplayable.
  ///
  /// In en, this message translates to:
  /// **'This sound can\'t be played. Its file may be damaged, or in a format this device can\'t play.'**
  String get fileSoundUnplayable;

  /// No description provided for @fileImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get fileImages;

  /// No description provided for @fileSounds.
  ///
  /// In en, this message translates to:
  /// **'Sounds'**
  String get fileSounds;

  /// No description provided for @fileNotAnImage.
  ///
  /// In en, this message translates to:
  /// **'This file isn\'t an image the app can show.'**
  String get fileNotAnImage;

  /// No description provided for @fileNotASound.
  ///
  /// In en, this message translates to:
  /// **'This file isn\'t a sound the app can play.'**
  String get fileNotASound;

  /// No description provided for @fileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This file is larger than {megabytes} MB.'**
  String fileTooLarge(int megabytes);

  /// No description provided for @fileAfterCreate.
  ///
  /// In en, this message translates to:
  /// **'Pictures and sounds can be added once the studyset is made.'**
  String get fileAfterCreate;

  /// No description provided for @fileNotKept.
  ///
  /// In en, this message translates to:
  /// **'The file couldn\'t be kept on this device.'**
  String get fileNotKept;

  /// No description provided for @fileRemoveImage.
  ///
  /// In en, this message translates to:
  /// **'Remove image'**
  String get fileRemoveImage;

  /// No description provided for @fileRemoveSound.
  ///
  /// In en, this message translates to:
  /// **'Remove sound'**
  String get fileRemoveSound;

  /// No description provided for @blockCallout.
  ///
  /// In en, this message translates to:
  /// **'Callout'**
  String get blockCallout;

  /// No description provided for @blockSpoiler.
  ///
  /// In en, this message translates to:
  /// **'Spoiler'**
  String get blockSpoiler;

  /// No description provided for @calloutNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get calloutNote;

  /// No description provided for @calloutInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get calloutInfo;

  /// No description provided for @calloutTip.
  ///
  /// In en, this message translates to:
  /// **'Tip'**
  String get calloutTip;

  /// No description provided for @calloutSuccess.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get calloutSuccess;

  /// No description provided for @calloutQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get calloutQuestion;

  /// No description provided for @calloutWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get calloutWarning;

  /// No description provided for @calloutDanger.
  ///
  /// In en, this message translates to:
  /// **'Danger'**
  String get calloutDanger;

  /// No description provided for @calloutQuote.
  ///
  /// In en, this message translates to:
  /// **'Quote'**
  String get calloutQuote;

  /// No description provided for @calloutOptions.
  ///
  /// In en, this message translates to:
  /// **'Callout options'**
  String get calloutOptions;

  /// No description provided for @calloutEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit title…'**
  String get calloutEditTitle;

  /// No description provided for @calloutFoldedAtFirst.
  ///
  /// In en, this message translates to:
  /// **'Folded at first'**
  String get calloutFoldedAtFirst;

  /// No description provided for @calloutRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove callout'**
  String get calloutRemove;

  /// No description provided for @calloutShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get calloutShow;

  /// No description provided for @calloutHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get calloutHide;

  /// No description provided for @calloutWriteInside.
  ///
  /// In en, this message translates to:
  /// **'Write inside'**
  String get calloutWriteInside;

  /// No description provided for @calloutTitleDialog.
  ///
  /// In en, this message translates to:
  /// **'Callout title'**
  String get calloutTitleDialog;

  /// No description provided for @calloutTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get calloutTitleLabel;

  /// No description provided for @calloutTitleHelper.
  ///
  /// In en, this message translates to:
  /// **'Leave it empty to show the kind\'s name.'**
  String get calloutTitleHelper;

  /// No description provided for @spoilerReveal.
  ///
  /// In en, this message translates to:
  /// **'Reveal'**
  String get spoilerReveal;

  /// No description provided for @spoilerPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Hidden text, revealed on a tap'**
  String get spoilerPlaceholder;

  /// No description provided for @blockFormula.
  ///
  /// In en, this message translates to:
  /// **'Formula'**
  String get blockFormula;

  /// No description provided for @formatInlineMath.
  ///
  /// In en, this message translates to:
  /// **'Formula in the line'**
  String get formatInlineMath;

  /// No description provided for @formulaTitle.
  ///
  /// In en, this message translates to:
  /// **'Formula'**
  String get formulaTitle;

  /// No description provided for @formulaInLineTitle.
  ///
  /// In en, this message translates to:
  /// **'Formula in the line'**
  String get formulaInLineTitle;

  /// No description provided for @formulaPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get formulaPreview;

  /// No description provided for @formulaPreviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'The formula shows here'**
  String get formulaPreviewEmpty;

  /// No description provided for @formulaLatex.
  ///
  /// In en, this message translates to:
  /// **'LaTeX'**
  String get formulaLatex;

  /// No description provided for @formulaLatexHelper.
  ///
  /// In en, this message translates to:
  /// **'\\\\ starts a new line in aligned, cases or a matrix.'**
  String get formulaLatexHelper;

  /// No description provided for @formulaEmpty.
  ///
  /// In en, this message translates to:
  /// **'An empty formula. Tap to write it.'**
  String get formulaEmpty;

  /// No description provided for @formulaEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit formula'**
  String get formulaEdit;

  /// No description provided for @formulaRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove formula'**
  String get formulaRemove;

  /// No description provided for @blockYoutube.
  ///
  /// In en, this message translates to:
  /// **'YouTube video'**
  String get blockYoutube;

  /// No description provided for @youtubeLink.
  ///
  /// In en, this message translates to:
  /// **'YouTube link'**
  String get youtubeLink;

  /// No description provided for @youtubeLinkHelper.
  ///
  /// In en, this message translates to:
  /// **'Paste a link from YouTube.'**
  String get youtubeLinkHelper;

  /// No description provided for @youtubeNotFound.
  ///
  /// In en, this message translates to:
  /// **'No YouTube video in this link.'**
  String get youtubeNotFound;

  /// No description provided for @youtubeFound.
  ///
  /// In en, this message translates to:
  /// **'Found the video.'**
  String get youtubeFound;

  /// No description provided for @youtubeFoundFrom.
  ///
  /// In en, this message translates to:
  /// **'Found the video, starting at {time}.'**
  String youtubeFoundFrom(String time);

  /// No description provided for @youtubeCaption.
  ///
  /// In en, this message translates to:
  /// **'Caption'**
  String get youtubeCaption;

  /// No description provided for @youtubeCaptionHelper.
  ///
  /// In en, this message translates to:
  /// **'Shown in place of the video until it plays.'**
  String get youtubeCaptionHelper;

  /// No description provided for @youtubeVideo.
  ///
  /// In en, this message translates to:
  /// **'YouTube video'**
  String get youtubeVideo;

  /// No description provided for @youtubeSource.
  ///
  /// In en, this message translates to:
  /// **'YouTube'**
  String get youtubeSource;

  /// No description provided for @youtubeFrom.
  ///
  /// In en, this message translates to:
  /// **'YouTube · from {time}'**
  String youtubeFrom(String time);

  /// No description provided for @youtubeEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit video'**
  String get youtubeEdit;

  /// No description provided for @youtubePlay.
  ///
  /// In en, this message translates to:
  /// **'Play video'**
  String get youtubePlay;

  /// No description provided for @youtubeOpen.
  ///
  /// In en, this message translates to:
  /// **'Open on YouTube'**
  String get youtubeOpen;

  /// No description provided for @youtubeRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove video'**
  String get youtubeRemove;

  /// No description provided for @youtubeBroken.
  ///
  /// In en, this message translates to:
  /// **'This video\'s link can\'t be read.'**
  String get youtubeBroken;

  /// No description provided for @youtubeNotOpened.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open YouTube.'**
  String get youtubeNotOpened;

  /// No description provided for @blockStudyButton.
  ///
  /// In en, this message translates to:
  /// **'Study button'**
  String get blockStudyButton;

  /// No description provided for @studyButtonDefaultLabel.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get studyButtonDefaultLabel;

  /// No description provided for @studyButtonStudyset.
  ///
  /// In en, this message translates to:
  /// **'Studyset to study'**
  String get studyButtonStudyset;

  /// No description provided for @studyButtonTag.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get studyButtonTag;

  /// No description provided for @studyButtonAllCards.
  ///
  /// In en, this message translates to:
  /// **'All cards'**
  String get studyButtonAllCards;

  /// No description provided for @studyButtonLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get studyButtonLabel;

  /// No description provided for @studyButtonTopics.
  ///
  /// In en, this message translates to:
  /// **'With its topics'**
  String get studyButtonTopics;

  /// No description provided for @studyButtonBackFirst.
  ///
  /// In en, this message translates to:
  /// **'Back first'**
  String get studyButtonBackFirst;

  /// No description provided for @studyButtonBackFirstHelper.
  ///
  /// In en, this message translates to:
  /// **'Front/back and vocabulary cards ask their back.'**
  String get studyButtonBackFirstHelper;

  /// No description provided for @studyButtonWithTag.
  ///
  /// In en, this message translates to:
  /// **'Tagged {tag}'**
  String studyButtonWithTag(String tag);

  /// No description provided for @studyButtonAlone.
  ///
  /// In en, this message translates to:
  /// **'Without its topics'**
  String get studyButtonAlone;

  /// No description provided for @studyButtonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit study button'**
  String get studyButtonEdit;

  /// No description provided for @studyButtonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove study button'**
  String get studyButtonRemove;

  /// No description provided for @studyButtonBroken.
  ///
  /// In en, this message translates to:
  /// **'This study button doesn\'t say what to study.'**
  String get studyButtonBroken;

  /// No description provided for @studyButtonGone.
  ///
  /// In en, this message translates to:
  /// **'That studyset no longer exists.'**
  String get studyButtonGone;

  /// No description provided for @pdfPageField.
  ///
  /// In en, this message translates to:
  /// **'PDF page'**
  String get pdfPageField;

  /// No description provided for @webPassageField.
  ///
  /// In en, this message translates to:
  /// **'Passage on the web'**
  String get webPassageField;

  /// No description provided for @webSourceAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get webSourceAddress;

  /// No description provided for @studysetTabFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get studysetTabFiles;

  /// No description provided for @pdfUploadMenu.
  ///
  /// In en, this message translates to:
  /// **'Upload a file'**
  String get pdfUploadMenu;

  /// No description provided for @pdfFileType.
  ///
  /// In en, this message translates to:
  /// **'PDFs and Markdown'**
  String get pdfFileType;

  /// No description provided for @pdfAdded.
  ///
  /// In en, this message translates to:
  /// **'Added \"{title}\".'**
  String pdfAdded(String title);

  /// No description provided for @pdfNotPdf.
  ///
  /// In en, this message translates to:
  /// **'This file isn\'t a PDF.'**
  String get pdfNotPdf;

  /// No description provided for @pdfTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This PDF is larger than {megabytes} MB.'**
  String pdfTooLarge(int megabytes);

  /// No description provided for @pdfDuplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'PDF already here'**
  String get pdfDuplicateTitle;

  /// No description provided for @pdfDuplicateMessage.
  ///
  /// In en, this message translates to:
  /// **'This file is \"{title}\", which this studyset holds already. Add it as a copy, or keep the one there?'**
  String pdfDuplicateMessage(String title);

  /// No description provided for @pdfDuplicateKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep the one there'**
  String get pdfDuplicateKeep;

  /// No description provided for @pdfDuplicateAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a copy'**
  String get pdfDuplicateAdd;

  /// No description provided for @filesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No files yet'**
  String get filesEmpty;

  /// No description provided for @filesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Use \"Add material → Upload a file\" to add one.'**
  String get filesEmptyHint;

  /// No description provided for @filesSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get filesSort;

  /// No description provided for @filesSortCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom order'**
  String get filesSortCustom;

  /// No description provided for @filesSortName.
  ///
  /// In en, this message translates to:
  /// **'Name (A–Z)'**
  String get filesSortName;

  /// No description provided for @filesSortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get filesSortNewest;

  /// No description provided for @filesSortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get filesSortOldest;

  /// No description provided for @filesSortLargest.
  ///
  /// In en, this message translates to:
  /// **'Largest first'**
  String get filesSortLargest;

  /// No description provided for @pdfPages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String pdfPages(int count);

  /// No description provided for @pdfPercentRead.
  ///
  /// In en, this message translates to:
  /// **'{percent}% read'**
  String pdfPercentRead(int percent);

  /// No description provided for @pdfDeadlineMet.
  ///
  /// In en, this message translates to:
  /// **'Reading deadline met'**
  String get pdfDeadlineMet;

  /// No description provided for @pdfDeadlineUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Starts in {days, plural, =1{1 day} other{{days} days}} — {pages}/day planned'**
  String pdfDeadlineUpcoming(int days, int pages);

  /// No description provided for @pdfDeadlinePassed.
  ///
  /// In en, this message translates to:
  /// **'Deadline passed — {pages, plural, =1{1 page} other{{pages} pages}} left'**
  String pdfDeadlinePassed(int pages);

  /// No description provided for @pdfDeadlineToday.
  ///
  /// In en, this message translates to:
  /// **'Due today — {pages, plural, =1{1 page} other{{pages} pages}} left'**
  String pdfDeadlineToday(int pages);

  /// No description provided for @pdfDeadlinePace.
  ///
  /// In en, this message translates to:
  /// **'{pages}/day to reach page {target} in {days, plural, =1{1 day} other{{days} days}}'**
  String pdfDeadlinePace(int pages, int target, int days);

  /// No description provided for @pdfOptions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get pdfOptions;

  /// No description provided for @pdfRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get pdfRename;

  /// No description provided for @pdfRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename PDF'**
  String get pdfRenameTitle;

  /// No description provided for @pdfRenameLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get pdfRenameLabel;

  /// No description provided for @pdfSetDeadline.
  ///
  /// In en, this message translates to:
  /// **'Set reading deadline'**
  String get pdfSetDeadline;

  /// No description provided for @pdfEditDeadline.
  ///
  /// In en, this message translates to:
  /// **'Edit reading deadline'**
  String get pdfEditDeadline;

  /// No description provided for @pdfMarkFinished.
  ///
  /// In en, this message translates to:
  /// **'Mark as finished'**
  String get pdfMarkFinished;

  /// No description provided for @pdfResetReading.
  ///
  /// In en, this message translates to:
  /// **'Reset reading progress'**
  String get pdfResetReading;

  /// No description provided for @pdfResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset reading progress?'**
  String get pdfResetTitle;

  /// No description provided for @pdfResetMessage.
  ///
  /// In en, this message translates to:
  /// **'How far you\'ve read \"{title}\" is forgotten. The PDF, its flashcards and notes stay.'**
  String pdfResetMessage(String title);

  /// No description provided for @pdfResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get pdfResetConfirm;

  /// No description provided for @pdfMoreInfo.
  ///
  /// In en, this message translates to:
  /// **'More info'**
  String get pdfMoreInfo;

  /// No description provided for @pdfInfoFileName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get pdfInfoFileName;

  /// No description provided for @pdfInfoSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get pdfInfoSize;

  /// No description provided for @pdfInfoPages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get pdfInfoPages;

  /// No description provided for @pdfInfoUnknown.
  ///
  /// In en, this message translates to:
  /// **'Known once it is opened'**
  String get pdfInfoUnknown;

  /// No description provided for @pdfDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get pdfDelete;

  /// No description provided for @pdfDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete PDF?'**
  String get pdfDeleteTitle;

  /// No description provided for @pdfDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" is removed from this studyset, with how far it was read. Flashcards and notes made from it stay.'**
  String pdfDeleteMessage(String title);

  /// No description provided for @pdfDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get pdfDeleteConfirm;

  /// No description provided for @pdfDeleted.
  ///
  /// In en, this message translates to:
  /// **'PDF deleted'**
  String get pdfDeleted;

  /// No description provided for @deadlineSheetSet.
  ///
  /// In en, this message translates to:
  /// **'Set a reading deadline'**
  String get deadlineSheetSet;

  /// No description provided for @deadlineSheetEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit reading deadline'**
  String get deadlineSheetEdit;

  /// No description provided for @deadlineSheetHelp.
  ///
  /// In en, this message translates to:
  /// **'Reach a page by a day. Progress follows the furthest page you reach as you read.'**
  String get deadlineSheetHelp;

  /// No description provided for @deadlineReachPageOf.
  ///
  /// In en, this message translates to:
  /// **'Reach page (of {count})'**
  String deadlineReachPageOf(int count);

  /// No description provided for @deadlineReachPage.
  ///
  /// In en, this message translates to:
  /// **'Reach page'**
  String get deadlineReachPage;

  /// No description provided for @deadlineDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get deadlineDecrease;

  /// No description provided for @deadlineIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get deadlineIncrease;

  /// No description provided for @deadlineChapter.
  ///
  /// In en, this message translates to:
  /// **'Or finish a chapter'**
  String get deadlineChapter;

  /// No description provided for @deadlineChapterEntry.
  ///
  /// In en, this message translates to:
  /// **'{title}  ·  to p.{page}'**
  String deadlineChapterEntry(String title, int page);

  /// No description provided for @deadlineBy.
  ///
  /// In en, this message translates to:
  /// **'By'**
  String get deadlineBy;

  /// No description provided for @deadlineStart.
  ///
  /// In en, this message translates to:
  /// **'Start on'**
  String get deadlineStart;

  /// No description provided for @deadlineStartToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get deadlineStartToday;

  /// No description provided for @deadlineStartReset.
  ///
  /// In en, this message translates to:
  /// **'Start today'**
  String get deadlineStartReset;

  /// No description provided for @deadlineStartHelp.
  ///
  /// In en, this message translates to:
  /// **'The daily pace counts from this day on. Until then the PDF waits under \"Upcoming\".'**
  String get deadlineStartHelp;

  /// No description provided for @deadlineSave.
  ///
  /// In en, this message translates to:
  /// **'Save deadline'**
  String get deadlineSave;

  /// No description provided for @deadlineRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove deadline'**
  String get deadlineRemove;

  /// No description provided for @readerMissing.
  ///
  /// In en, this message translates to:
  /// **'This PDF isn\'t on this device yet. It\'s still waiting to be uploaded from the device that added it; it opens once that\'s done and you\'re online.'**
  String get readerMissing;

  /// A book of the person's Jellyfin server whose file wasn't downloaded: declined on mobile data, or the download failed
  ///
  /// In en, this message translates to:
  /// **'This book isn\'t on this device yet. Try again to download it from your Jellyfin.'**
  String get bookNotFetched;

  /// Above a button: a PDF this device lacks seems to be on the person's Jellyfin server, by its file name and size
  ///
  /// In en, this message translates to:
  /// **'Found on your Jellyfin'**
  String get readerFoundOnJellyfin;

  /// Downloads a PDF this device lacks from the person's Jellyfin server; its content is checked to be the PDF added
  ///
  /// In en, this message translates to:
  /// **'Download it from there'**
  String get readerTakeFromJellyfin;

  /// The file downloaded from Jellyfin by its name and size turned out to be another
  ///
  /// In en, this message translates to:
  /// **'The file on your Jellyfin isn\'t this PDF: its content differs from the one added.'**
  String get readerJellyfinOther;

  /// Above a row of books on the person's Jellyfin that fit a new, empty studyset's title; each opens its sheet, nothing is added unasked
  ///
  /// In en, this message translates to:
  /// **'Suggested from your Jellyfin'**
  String get booksSuggested;

  /// No description provided for @booksSuggestedAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get booksSuggestedAdd;

  /// No description provided for @booksSuggestedBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse in Jellyfin'**
  String get booksSuggestedBrowse;

  /// Tooltip of the × sending away the suggestions from Jellyfin for this studyset
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get booksSuggestedDismiss;

  /// No description provided for @readerUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This file can\'t be read as a PDF.'**
  String get readerUnreadable;

  /// No description provided for @readerBack.
  ///
  /// In en, this message translates to:
  /// **'Back to studyset'**
  String get readerBack;

  /// No description provided for @readerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search PDF'**
  String get readerSearch;

  /// No description provided for @readerFitWidth.
  ///
  /// In en, this message translates to:
  /// **'Fit width'**
  String get readerFitWidth;

  /// No description provided for @readerFitHeight.
  ///
  /// In en, this message translates to:
  /// **'Fit height'**
  String get readerFitHeight;

  /// No description provided for @readerZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get readerZoomIn;

  /// No description provided for @readerZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get readerZoomOut;

  /// No description provided for @readerSetZoom.
  ///
  /// In en, this message translates to:
  /// **'Set zoom'**
  String get readerSetZoom;

  /// No description provided for @readerZoomTitle.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get readerZoomTitle;

  /// No description provided for @readerZoomApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get readerZoomApply;

  /// No description provided for @readerFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Fullscreen'**
  String get readerFullscreen;

  /// No description provided for @readerExitFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Exit fullscreen'**
  String get readerExitFullscreen;

  /// No description provided for @readerPreviousPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get readerPreviousPage;

  /// No description provided for @readerNextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get readerNextPage;

  /// No description provided for @readerPageOf.
  ///
  /// In en, this message translates to:
  /// **'/ {count}'**
  String readerPageOf(int count);

  /// No description provided for @readerFindHint.
  ///
  /// In en, this message translates to:
  /// **'Find in PDF'**
  String get readerFindHint;

  /// No description provided for @readerMatchOf.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String readerMatchOf(int current, int total);

  /// No description provided for @readerPreviousMatch.
  ///
  /// In en, this message translates to:
  /// **'Previous match'**
  String get readerPreviousMatch;

  /// No description provided for @readerNextMatch.
  ///
  /// In en, this message translates to:
  /// **'Next match'**
  String get readerNextMatch;

  /// No description provided for @readerCloseSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get readerCloseSearch;

  /// No description provided for @readerExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get readerExpand;

  /// No description provided for @readerCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get readerCollapse;

  /// No description provided for @readerTabFlashcards.
  ///
  /// In en, this message translates to:
  /// **'Flashcards'**
  String get readerTabFlashcards;

  /// No description provided for @readerTabNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get readerTabNotes;

  /// No description provided for @readerCardCreated.
  ///
  /// In en, this message translates to:
  /// **'Flashcard created'**
  String get readerCardCreated;

  /// No description provided for @readerCardDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete flashcard?'**
  String get readerCardDeleteTitle;

  /// No description provided for @readerCardDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The flashcard is deleted, with how it was studied.'**
  String get readerCardDeleteMessage;

  /// No description provided for @readerCardDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get readerCardDeleteConfirm;

  /// No description provided for @readerFrontMatter.
  ///
  /// In en, this message translates to:
  /// **'Front matter'**
  String get readerFrontMatter;

  /// No description provided for @readerPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String readerPage(int page);

  /// No description provided for @readerByPage.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get readerByPage;

  /// No description provided for @readerByChapter.
  ///
  /// In en, this message translates to:
  /// **'Chapter'**
  String get readerByChapter;

  /// No description provided for @readerCardsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Select text to make flashcards in no time'**
  String get readerCardsEmpty;

  /// No description provided for @readerCardsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Select the lines that matter and send them to a question or an answer, or press \"Create flashcard\".'**
  String get readerCardsEmptyHint;

  /// No description provided for @readerCreateCard.
  ///
  /// In en, this message translates to:
  /// **'Create flashcard'**
  String get readerCreateCard;

  /// No description provided for @readerEditCard.
  ///
  /// In en, this message translates to:
  /// **'Edit flashcard'**
  String get readerEditCard;

  /// No description provided for @readerBackToCards.
  ///
  /// In en, this message translates to:
  /// **'Back to flashcards'**
  String get readerBackToCards;

  /// No description provided for @readerReferencedPage.
  ///
  /// In en, this message translates to:
  /// **'Referenced page: {page}'**
  String readerReferencedPage(int page);

  /// No description provided for @readerUseCurrentPage.
  ///
  /// In en, this message translates to:
  /// **'Use current ({page})'**
  String readerUseCurrentPage(int page);

  /// No description provided for @readerQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get readerQuestion;

  /// No description provided for @readerAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get readerAnswer;

  /// No description provided for @readerKeepOpen.
  ///
  /// In en, this message translates to:
  /// **'Keep creation mode open'**
  String get readerKeepOpen;

  /// No description provided for @readerClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get readerClear;

  /// No description provided for @readerCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get readerCreate;

  /// No description provided for @readerUntitledCard.
  ///
  /// In en, this message translates to:
  /// **'Untitled flashcard'**
  String get readerUntitledCard;

  /// No description provided for @readerCardOptions.
  ///
  /// In en, this message translates to:
  /// **'Card options'**
  String get readerCardOptions;

  /// No description provided for @readerNoteSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get readerNoteSaved;

  /// No description provided for @readerNoteEditing.
  ///
  /// In en, this message translates to:
  /// **'Editing…'**
  String get readerNoteEditing;

  /// No description provided for @readerNoteSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get readerNoteSaving;

  /// No description provided for @readerNoteFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed'**
  String get readerNoteFailed;

  /// No description provided for @readerToQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get readerToQuestion;

  /// No description provided for @readerToAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get readerToAnswer;

  /// No description provided for @readerToNote.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get readerToNote;

  /// No description provided for @readerLineBreaksJoined.
  ///
  /// In en, this message translates to:
  /// **'Line breaks joined (tap to keep)'**
  String get readerLineBreaksJoined;

  /// No description provided for @readerLineBreaksKept.
  ///
  /// In en, this message translates to:
  /// **'Line breaks kept (tap to join)'**
  String get readerLineBreaksKept;

  /// No description provided for @blockScreenshot.
  ///
  /// In en, this message translates to:
  /// **'Screenshot of the page'**
  String get blockScreenshot;

  /// No description provided for @readerCaptureCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel screenshot'**
  String get readerCaptureCancel;

  /// No description provided for @readerCaptureHint.
  ///
  /// In en, this message translates to:
  /// **'Drag over the part of the page to keep'**
  String get readerCaptureHint;

  /// No description provided for @readerCaptureFailed.
  ///
  /// In en, this message translates to:
  /// **'The page couldn\'t be drawn. Try again once it has loaded.'**
  String get readerCaptureFailed;

  /// No description provided for @readerScreenshotSaved.
  ///
  /// In en, this message translates to:
  /// **'Screenshot saved'**
  String get readerScreenshotSaved;

  /// No description provided for @imageOpenPdfPage.
  ///
  /// In en, this message translates to:
  /// **'Open the PDF at this page'**
  String get imageOpenPdfPage;

  /// No description provided for @homeWidgetPickUp.
  ///
  /// In en, this message translates to:
  /// **'Pick up learning'**
  String get homeWidgetPickUp;

  /// No description provided for @homePickUpPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'The studysets you study, the latest first'**
  String get homePickUpPlaceholder;

  /// No description provided for @homePickUpStudied.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Studied today} =1{Studied yesterday} other{Studied {days} days ago}}'**
  String homePickUpStudied(int days);

  /// No description provided for @homePickUpLearned.
  ///
  /// In en, this message translates to:
  /// **'{percent} % learned'**
  String homePickUpLearned(int percent);

  /// No description provided for @homePickUpReview.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Review 1 card} other{Review {count} cards}}'**
  String homePickUpReview(int count);

  /// No description provided for @homePickUpLearn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Learn 1 new card} other{Learn {count} new cards}}'**
  String homePickUpLearn(int count);

  /// No description provided for @homePickUpReviewAndLearn.
  ///
  /// In en, this message translates to:
  /// **'Review {reviews}, learn {fresh} new'**
  String homePickUpReviewAndLearn(int reviews, int fresh);

  /// No description provided for @homePickUpDone.
  ///
  /// In en, this message translates to:
  /// **'Done for today'**
  String get homePickUpDone;

  /// Beside Done for today on Home: opens the studyset's session, which offers going on past the day's limits
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get homePickUpKeepGoing;

  /// No description provided for @homePickUpMore.
  ///
  /// In en, this message translates to:
  /// **'Show {count} more'**
  String homePickUpMore(int count);

  /// No description provided for @homePickUpFewer.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get homePickUpFewer;

  /// No description provided for @homeWidgetDeadlines.
  ///
  /// In en, this message translates to:
  /// **'PDF reading deadlines'**
  String get homeWidgetDeadlines;

  /// No description provided for @deadlinesTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading deadlines'**
  String get deadlinesTitle;

  /// No description provided for @deadlinesCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get deadlinesCurrent;

  /// No description provided for @deadlinesUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get deadlinesUpcoming;

  /// No description provided for @deadlinesProgress.
  ///
  /// In en, this message translates to:
  /// **'p.{furthest}/{target} · {when}'**
  String deadlinesProgress(int furthest, int target, String when);

  /// No description provided for @deadlinePassedShort.
  ///
  /// In en, this message translates to:
  /// **'deadline passed'**
  String get deadlinePassedShort;

  /// No description provided for @deadlineDueTodayShort.
  ///
  /// In en, this message translates to:
  /// **'due today'**
  String get deadlineDueTodayShort;

  /// No description provided for @deadlineDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day left} other{{days} days left}}'**
  String deadlineDaysLeft(int days);

  /// No description provided for @deadlineToPageToday.
  ///
  /// In en, this message translates to:
  /// **'to p.{page} today'**
  String deadlineToPageToday(int page);

  /// No description provided for @deadlineStartsIn.
  ///
  /// In en, this message translates to:
  /// **'Starts in {days, plural, =1{1 day} other{{days} days}}'**
  String deadlineStartsIn(int days);

  /// No description provided for @deadlinesPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Appears when you have reading deadlines'**
  String get deadlinesPlaceholder;

  /// No description provided for @deadlinesOpenTimeline.
  ///
  /// In en, this message translates to:
  /// **'Open the timeline'**
  String get deadlinesOpenTimeline;

  /// No description provided for @timelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading timeline'**
  String get timelineTitle;

  /// No description provided for @timelineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reading deadlines yet'**
  String get timelineEmpty;

  /// No description provided for @timelineEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Set a reading deadline on a PDF to see it here.'**
  String get timelineEmptyHint;

  /// No description provided for @timelineToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get timelineToday;

  /// No description provided for @timelinePages.
  ///
  /// In en, this message translates to:
  /// **'p.{furthest}/{target}'**
  String timelinePages(int furthest, int target);

  /// No description provided for @chapterFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished “{chapter}” — study the {count, plural, =1{card} other{{count} cards}} you made?'**
  String chapterFinished(String chapter, int count);

  /// No description provided for @chapterStudyNow.
  ///
  /// In en, this message translates to:
  /// **'Study now'**
  String get chapterStudyNow;

  /// No description provided for @chapterDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get chapterDismiss;

  /// No description provided for @deadlineChapterLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading chapters…'**
  String get deadlineChapterLoading;

  /// No description provided for @fileSizeKb.
  ///
  /// In en, this message translates to:
  /// **'{size} KB'**
  String fileSizeKb(int size);

  /// No description provided for @fileSizeMb.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String fileSizeMb(String size);

  /// No description provided for @pdfPageShort.
  ///
  /// In en, this message translates to:
  /// **'p. {page}'**
  String pdfPageShort(int page);

  /// No description provided for @ankiImportMenu.
  ///
  /// In en, this message translates to:
  /// **'Import from Anki'**
  String get ankiImportMenu;

  /// No description provided for @ankiImportFileType.
  ///
  /// In en, this message translates to:
  /// **'Anki decks'**
  String get ankiImportFileType;

  /// No description provided for @ankiImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Anki deck'**
  String get ankiImportTitle;

  /// No description provided for @ankiImportOptionsTitle.
  ///
  /// In en, this message translates to:
  /// **'How should subdecks be imported?'**
  String get ankiImportOptionsTitle;

  /// No description provided for @ankiImportReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the deck…'**
  String get ankiImportReading;

  /// No description provided for @ankiImportSummary.
  ///
  /// In en, this message translates to:
  /// **'{cards, plural, =1{1 card.} other{{cards} cards.}}'**
  String ankiImportSummary(int cards);

  /// No description provided for @ankiImportSummaryDecks.
  ///
  /// In en, this message translates to:
  /// **'{cards, plural, =1{1 card} other{{cards} cards}} across {decks} subdecks.'**
  String ankiImportSummaryDecks(int cards, int decks);

  /// No description provided for @ankiImportModeFlatten.
  ///
  /// In en, this message translates to:
  /// **'Flatten into this studyset'**
  String get ankiImportModeFlatten;

  /// No description provided for @ankiImportModeFlattenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import every card here and ignore the subdecks.'**
  String get ankiImportModeFlattenSubtitle;

  /// No description provided for @ankiImportModeSubStudysets.
  ///
  /// In en, this message translates to:
  /// **'Recreate as sub-studysets'**
  String get ankiImportModeSubStudysets;

  /// No description provided for @ankiImportModeSubStudysetsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mirror the subdeck tree: each subdeck becomes a nested studyset.'**
  String get ankiImportModeSubStudysetsSubtitle;

  /// No description provided for @ankiImportModeTag.
  ///
  /// In en, this message translates to:
  /// **'Tag cards by subdeck'**
  String get ankiImportModeTag;

  /// No description provided for @ankiImportModeTagSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep every card here, tagged with each subdeck it came from.'**
  String get ankiImportModeTagSubtitle;

  /// No description provided for @ankiImportProgress.
  ///
  /// In en, this message translates to:
  /// **'Import study progress'**
  String get ankiImportProgress;

  /// No description provided for @ankiImportProgressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Bring Anki\'s review history over: cards continue where they left off. New cards stay new.'**
  String get ankiImportProgressSubtitle;

  /// No description provided for @ankiImportMedia.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Include media (1 file)} other{Include media ({count} files)}}'**
  String ankiImportMedia(int count);

  /// No description provided for @ankiImportMediaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep the deck\'s images and sounds on the cards.'**
  String get ankiImportMediaSubtitle;

  /// No description provided for @ankiImportMediaMayNotFit.
  ///
  /// In en, this message translates to:
  /// **'Its files take {size} MB, more than the {left} MB you have left: those that don\'t fit stay on this device, and your other devices won\'t show them.'**
  String ankiImportMediaMayNotFit(String size, String left);

  /// No description provided for @ankiImportConfirm.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get ankiImportConfirm;

  /// No description provided for @ankiImportNotAPackage.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t an Anki deck. In Anki, export a deck as an .apkg file and import that.'**
  String get ankiImportNotAPackage;

  /// No description provided for @ankiImportNewerFormat.
  ///
  /// In en, this message translates to:
  /// **'This deck comes from a newer Anki than this app knows. Export it again with “Support older Anki versions”.'**
  String get ankiImportNewerFormat;

  /// No description provided for @ankiImportUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This deck is damaged and can\'t be read.'**
  String get ankiImportUnreadable;

  /// No description provided for @ankiImportNeedsWebAssembly.
  ///
  /// In en, this message translates to:
  /// **'This browser runs Halkyon without WebAssembly, which reading an Anki deck needs. Import it in a current Firefox, Chrome or Safari, or in the app on a device.'**
  String get ankiImportNeedsWebAssembly;

  /// No description provided for @ankiImportBrokeOff.
  ///
  /// In en, this message translates to:
  /// **'The import broke off. The cards it brought in so far stay.'**
  String get ankiImportBrokeOff;

  /// No description provided for @ankiImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 flashcard from Anki.} other{Imported {count} flashcards from Anki.}}'**
  String ankiImported(int count);

  /// No description provided for @ankiImportedSubStudysets.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 card into sub-studysets.} other{Imported {count} cards into sub-studysets.}}'**
  String ankiImportedSubStudysets(int count);

  /// No description provided for @ankiImportedTagged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 card, tagged by subdeck.} other{Imported {count} cards, tagged by subdeck.}}'**
  String ankiImportedTagged(int count);

  /// No description provided for @ankiImportFilesSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 media file couldn\'t be imported.} other{{count} media files couldn\'t be imported.}}'**
  String ankiImportFilesSkipped(int count);

  /// No description provided for @pomodoroTitle.
  ///
  /// In en, this message translates to:
  /// **'Pomodoro'**
  String get pomodoroTitle;

  /// No description provided for @pomodoroFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get pomodoroFocus;

  /// No description provided for @pomodoroShortBreak.
  ///
  /// In en, this message translates to:
  /// **'Short break'**
  String get pomodoroShortBreak;

  /// No description provided for @pomodoroLongBreak.
  ///
  /// In en, this message translates to:
  /// **'Long break'**
  String get pomodoroLongBreak;

  /// No description provided for @pomodoroFocusOf.
  ///
  /// In en, this message translates to:
  /// **'Focus {done} of {total}'**
  String pomodoroFocusOf(int done, int total);

  /// No description provided for @pomodoroStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get pomodoroStart;

  /// No description provided for @pomodoroPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pomodoroPause;

  /// No description provided for @pomodoroResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get pomodoroResume;

  /// No description provided for @pomodoroSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get pomodoroSkip;

  /// No description provided for @pomodoroStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get pomodoroStop;

  /// No description provided for @pomodoroPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get pomodoroPaused;

  /// No description provided for @pomodoroPausedProfile.
  ///
  /// In en, this message translates to:
  /// **'Paused · {profile}'**
  String pomodoroPausedProfile(String profile);

  /// No description provided for @pomodoroClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get pomodoroClassic;

  /// No description provided for @pomodoroUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Unnamed profile'**
  String get pomodoroUnnamed;

  /// No description provided for @pomodoroProfiles.
  ///
  /// In en, this message translates to:
  /// **'Pomodoro profiles'**
  String get pomodoroProfiles;

  /// No description provided for @pomodoroChooseProfile.
  ///
  /// In en, this message translates to:
  /// **'Choose a profile'**
  String get pomodoroChooseProfile;

  /// No description provided for @pomodoroAddProfile.
  ///
  /// In en, this message translates to:
  /// **'Add a profile'**
  String get pomodoroAddProfile;

  /// No description provided for @pomodoroEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get pomodoroEditProfile;

  /// No description provided for @pomodoroName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get pomodoroName;

  /// No description provided for @pomodoroFocusLength.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get pomodoroFocusLength;

  /// No description provided for @pomodoroShortBreakLength.
  ///
  /// In en, this message translates to:
  /// **'Short break'**
  String get pomodoroShortBreakLength;

  /// No description provided for @pomodoroLongBreakLength.
  ///
  /// In en, this message translates to:
  /// **'Long break'**
  String get pomodoroLongBreakLength;

  /// No description provided for @pomodoroMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String pomodoroMinutes(int count);

  /// No description provided for @pomodoroNoLongBreak.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get pomodoroNoLongBreak;

  /// No description provided for @pomodoroLongBreakAfter.
  ///
  /// In en, this message translates to:
  /// **'Focus phases before a long break'**
  String get pomodoroLongBreakAfter;

  /// No description provided for @pomodoroAutoStartBreaks.
  ///
  /// In en, this message translates to:
  /// **'Start breaks by themselves'**
  String get pomodoroAutoStartBreaks;

  /// No description provided for @pomodoroAutoStartFocus.
  ///
  /// In en, this message translates to:
  /// **'Start focus by itself after a break'**
  String get pomodoroAutoStartFocus;

  /// No description provided for @pomodoroDoNotDisturb.
  ///
  /// In en, this message translates to:
  /// **'Do Not Disturb while focusing'**
  String get pomodoroDoNotDisturb;

  /// No description provided for @pomodoroDoNotDisturbHint.
  ///
  /// In en, this message translates to:
  /// **'The device keeps quiet while you focus; the alert at its end still sounds.'**
  String get pomodoroDoNotDisturbHint;

  /// No description provided for @pomodoroDoNotDisturbDenied.
  ///
  /// In en, this message translates to:
  /// **'The app may not keep this device quiet. Allow it in the system\'s settings.'**
  String get pomodoroDoNotDisturbDenied;

  /// No description provided for @pomodoroDeleteProfile.
  ///
  /// In en, this message translates to:
  /// **'Delete profile'**
  String get pomodoroDeleteProfile;

  /// No description provided for @pomodoroSummary.
  ///
  /// In en, this message translates to:
  /// **'{focus} min focus, {shortBreak} min break'**
  String pomodoroSummary(int focus, int shortBreak);

  /// No description provided for @pomodoroSummaryLong.
  ///
  /// In en, this message translates to:
  /// **'{focus} min focus, {shortBreak} min break, {longBreak} min after {after}'**
  String pomodoroSummaryLong(
    int focus,
    int shortBreak,
    int longBreak,
    int after,
  );

  /// No description provided for @pomodoroAlertFocusDone.
  ///
  /// In en, this message translates to:
  /// **'Time for a break'**
  String get pomodoroAlertFocusDone;

  /// No description provided for @pomodoroAlertBreakDone.
  ///
  /// In en, this message translates to:
  /// **'Back to focus'**
  String get pomodoroAlertBreakDone;

  /// No description provided for @pomodoroAlertStarts.
  ///
  /// In en, this message translates to:
  /// **'{phase} has started.'**
  String pomodoroAlertStarts(String phase);

  /// No description provided for @pomodoroAlertWaits.
  ///
  /// In en, this message translates to:
  /// **'{phase} is ready when you are.'**
  String pomodoroAlertWaits(String phase);

  /// No description provided for @homeWidgetPomodoro.
  ///
  /// In en, this message translates to:
  /// **'Pomodoro timer'**
  String get homeWidgetPomodoro;

  /// No description provided for @pomodoroAlerts.
  ///
  /// In en, this message translates to:
  /// **'Pomodoro alerts'**
  String get pomodoroAlerts;

  /// No description provided for @pomodoroUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {time}'**
  String pomodoroUntil(String time);

  /// No description provided for @pomodoroLeft.
  ///
  /// In en, this message translates to:
  /// **'{left} left'**
  String pomodoroLeft(String left);

  /// No description provided for @pathImportAtStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step}: {problem}'**
  String pathImportAtStep(int step, String problem);

  /// No description provided for @pathImportNotJson.
  ///
  /// In en, this message translates to:
  /// **'This is no JSON: {detail}'**
  String pathImportNotJson(String detail);

  /// No description provided for @pathImportNoPath.
  ///
  /// In en, this message translates to:
  /// **'a \"path\" object is missing.'**
  String get pathImportNoPath;

  /// No description provided for @pathImportNoTitle.
  ///
  /// In en, this message translates to:
  /// **'the path has no \"title\".'**
  String get pathImportNoTitle;

  /// No description provided for @pathImportDescriptionNotText.
  ///
  /// In en, this message translates to:
  /// **'the path\'s \"description\" is no text.'**
  String get pathImportDescriptionNotText;

  /// No description provided for @pathImportNotAnObject.
  ///
  /// In en, this message translates to:
  /// **'no object.'**
  String get pathImportNotAnObject;

  /// No description provided for @pathImportUnknownStepType.
  ///
  /// In en, this message translates to:
  /// **'unknown \"type\": {detail}.'**
  String pathImportUnknownStepType(String detail);

  /// No description provided for @pathImportRightOptionMissing.
  ///
  /// In en, this message translates to:
  /// **'its right option {detail} is not among its options.'**
  String pathImportRightOptionMissing(String detail);

  /// No description provided for @pathImportRightOptionsMissing.
  ///
  /// In en, this message translates to:
  /// **'it names a right option that is not among its options.'**
  String get pathImportRightOptionsMissing;

  /// No description provided for @pathImportNoPairing.
  ///
  /// In en, this message translates to:
  /// **'no \"correct_pairing\".'**
  String get pathImportNoPairing;

  /// No description provided for @pathImportPairingTargetMissing.
  ///
  /// In en, this message translates to:
  /// **'it pairs items with a target that isn\'t there: {detail}.'**
  String pathImportPairingTargetMissing(String detail);

  /// No description provided for @pathImportPairingIncomplete.
  ///
  /// In en, this message translates to:
  /// **'every item must be paired with one target.'**
  String get pathImportPairingIncomplete;

  /// No description provided for @pathImportNoPassage.
  ///
  /// In en, this message translates to:
  /// **'no \"passage\".'**
  String get pathImportNoPassage;

  /// No description provided for @pathImportBlanksMismatch.
  ///
  /// In en, this message translates to:
  /// **'it needs one word in \"blanks\" for each ___ in its passage.'**
  String get pathImportBlanksMismatch;

  /// No description provided for @pathImportBlockWithoutType.
  ///
  /// In en, this message translates to:
  /// **'a block without \"type\".'**
  String get pathImportBlockWithoutType;

  /// No description provided for @pathImportMalformedLevel.
  ///
  /// In en, this message translates to:
  /// **'a heading with a malformed level.'**
  String get pathImportMalformedLevel;

  /// No description provided for @pathImportMalformedListItem.
  ///
  /// In en, this message translates to:
  /// **'a malformed list item.'**
  String get pathImportMalformedListItem;

  /// No description provided for @pathImportMalformedMath.
  ///
  /// In en, this message translates to:
  /// **'a malformed math block.'**
  String get pathImportMalformedMath;

  /// No description provided for @pathImportMalformedCode.
  ///
  /// In en, this message translates to:
  /// **'a malformed code block.'**
  String get pathImportMalformedCode;

  /// No description provided for @pathImportUnknownBlock.
  ///
  /// In en, this message translates to:
  /// **'an unknown block: {detail}.'**
  String pathImportUnknownBlock(String detail);

  /// No description provided for @pathImportTextlessBlock.
  ///
  /// In en, this message translates to:
  /// **'a {detail} without \"text\" or \"runs\".'**
  String pathImportTextlessBlock(String detail);

  /// No description provided for @pathImportMalformedRun.
  ///
  /// In en, this message translates to:
  /// **'a malformed run of text.'**
  String get pathImportMalformedRun;

  /// No description provided for @pathImportListExpected.
  ///
  /// In en, this message translates to:
  /// **'a list was expected.'**
  String get pathImportListExpected;

  /// No description provided for @pathImportNotText.
  ///
  /// In en, this message translates to:
  /// **'\"{detail}\" must be text.'**
  String pathImportNotText(String detail);

  /// No description provided for @pathImportTooFew.
  ///
  /// In en, this message translates to:
  /// **'it needs at least two \"{detail}\".'**
  String pathImportTooFew(String detail);

  /// No description provided for @pathImportMalformedNumber.
  ///
  /// In en, this message translates to:
  /// **'a malformed number.'**
  String get pathImportMalformedNumber;

  /// No description provided for @pathImportTitleNotText.
  ///
  /// In en, this message translates to:
  /// **'a title must be text.'**
  String get pathImportTitleNotText;

  /// No description provided for @pathImportMalformedSource.
  ///
  /// In en, this message translates to:
  /// **'a source must be an object or text, and its parts text.'**
  String get pathImportMalformedSource;

  /// No description provided for @pathImportMalformedTable.
  ///
  /// In en, this message translates to:
  /// **'a table needs \"rows\" of cells, each as long as the first.'**
  String get pathImportMalformedTable;

  /// No description provided for @pathImportMalformedCallout.
  ///
  /// In en, this message translates to:
  /// **'a callout with a malformed {detail}.'**
  String pathImportMalformedCallout(String detail);

  /// No description provided for @pathImportNotInCallout.
  ///
  /// In en, this message translates to:
  /// **'a {detail} can\'t be inside a callout.'**
  String pathImportNotInCallout(String detail);

  /// No description provided for @pomodoroTopBarHint.
  ///
  /// In en, this message translates to:
  /// **'The timer can count down in GNOME\'s top bar, with its buttons, once the AppIndicator extension is on.'**
  String get pomodoroTopBarHint;

  /// No description provided for @pomodoroTopBarSetUp.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get pomodoroTopBarSetUp;

  /// No description provided for @pomodoroTopBarDismiss.
  ///
  /// In en, this message translates to:
  /// **'Don\'t suggest again'**
  String get pomodoroTopBarDismiss;

  /// No description provided for @cardBrowserTitle.
  ///
  /// In en, this message translates to:
  /// **'Flashcards'**
  String get cardBrowserTitle;

  /// No description provided for @cardBrowserTitleWithName.
  ///
  /// In en, this message translates to:
  /// **'{title} — flashcards'**
  String cardBrowserTitleWithName(String title);

  /// No description provided for @cardBrowserWithSubstudysets.
  ///
  /// In en, this message translates to:
  /// **'With its sub-studysets'**
  String get cardBrowserWithSubstudysets;

  /// No description provided for @cardBrowserBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse'**
  String get cardBrowserBrowse;

  /// No description provided for @cardBrowserBrowseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Browse flashcards'**
  String get cardBrowserBrowseTooltip;

  /// No description provided for @cardBrowserStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get cardBrowserStudy;

  /// No description provided for @cardBrowserEditor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get cardBrowserEditor;

  /// No description provided for @cardBrowserMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get cardBrowserMore;

  /// No description provided for @cardBrowserImport.
  ///
  /// In en, this message translates to:
  /// **'Import flashcards'**
  String get cardBrowserImport;

  /// No description provided for @cardBrowserList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get cardBrowserList;

  /// No description provided for @cardBrowserGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get cardBrowserGrid;

  /// No description provided for @cardBrowserDetail.
  ///
  /// In en, this message translates to:
  /// **'Detail'**
  String get cardBrowserDetail;

  /// No description provided for @cardBrowserSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get cardBrowserSearch;

  /// No description provided for @cardBrowserSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get cardBrowserSort;

  /// No description provided for @cardBrowserSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get cardBrowserSelect;

  /// No description provided for @cardBrowserSortManual.
  ///
  /// In en, this message translates to:
  /// **'Manual order'**
  String get cardBrowserSortManual;

  /// No description provided for @cardBrowserSortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get cardBrowserSortNewest;

  /// No description provided for @cardBrowserSortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get cardBrowserSortOldest;

  /// No description provided for @cardBrowserSortAlphabetical.
  ///
  /// In en, this message translates to:
  /// **'A–Z (front)'**
  String get cardBrowserSortAlphabetical;

  /// No description provided for @cardBrowserSortDue.
  ///
  /// In en, this message translates to:
  /// **'Due first'**
  String get cardBrowserSortDue;

  /// No description provided for @cardBrowserSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search flashcards'**
  String get cardBrowserSearchHint;

  /// No description provided for @cardBrowserFilterType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get cardBrowserFilterType;

  /// No description provided for @cardBrowserTypeAll.
  ///
  /// In en, this message translates to:
  /// **'All cards'**
  String get cardBrowserTypeAll;

  /// No description provided for @cardBrowserTypeFrontBack.
  ///
  /// In en, this message translates to:
  /// **'Q&A only'**
  String get cardBrowserTypeFrontBack;

  /// No description provided for @cardBrowserTypeMultipleChoice.
  ///
  /// In en, this message translates to:
  /// **'Multiple-choice only'**
  String get cardBrowserTypeMultipleChoice;

  /// No description provided for @cardBrowserTypeVocabulary.
  ///
  /// In en, this message translates to:
  /// **'Words only'**
  String get cardBrowserTypeVocabulary;

  /// No description provided for @cardBrowserTypeMatching.
  ///
  /// In en, this message translates to:
  /// **'Matching only'**
  String get cardBrowserTypeMatching;

  /// No description provided for @cardBrowserTypeMap.
  ///
  /// In en, this message translates to:
  /// **'Maps only'**
  String get cardBrowserTypeMap;

  /// No description provided for @cardBrowserTypeCharacter.
  ///
  /// In en, this message translates to:
  /// **'Characters only'**
  String get cardBrowserTypeCharacter;

  /// No description provided for @cardBrowserFilterTag.
  ///
  /// In en, this message translates to:
  /// **'Tag'**
  String get cardBrowserFilterTag;

  /// No description provided for @cardBrowserFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get cardBrowserFilterStatus;

  /// No description provided for @cardBrowserStatusNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get cardBrowserStatusNew;

  /// No description provided for @cardBrowserStatusLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get cardBrowserStatusLearning;

  /// No description provided for @cardBrowserStatusDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get cardBrowserStatusDue;

  /// No description provided for @cardBrowserStatusBuried.
  ///
  /// In en, this message translates to:
  /// **'Buried'**
  String get cardBrowserStatusBuried;

  /// No description provided for @cardBrowserStatusReported.
  ///
  /// In en, this message translates to:
  /// **'Reported'**
  String get cardBrowserStatusReported;

  /// No description provided for @cardBrowserEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No flashcards yet'**
  String get cardBrowserEmptyTitle;

  /// No description provided for @cardBrowserEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Create some to browse them here.'**
  String get cardBrowserEmptyHint;

  /// No description provided for @cardBrowserCreate.
  ///
  /// In en, this message translates to:
  /// **'Create flashcards'**
  String get cardBrowserCreate;

  /// No description provided for @cardBrowserNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No flashcards match'**
  String get cardBrowserNoMatches;

  /// No description provided for @cardBrowserNoMatchesHint.
  ///
  /// In en, this message translates to:
  /// **'Try a different search or filter.'**
  String get cardBrowserNoMatchesHint;

  /// No description provided for @cardBrowserClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear search & filters'**
  String get cardBrowserClearFilters;

  /// No description provided for @cardBrowserRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get cardBrowserRetry;

  /// No description provided for @cardBrowserPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get cardBrowserPrevious;

  /// No description provided for @cardBrowserNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get cardBrowserNext;

  /// No description provided for @cardBrowserBuried.
  ///
  /// In en, this message translates to:
  /// **'Buried'**
  String get cardBrowserBuried;

  /// No description provided for @cardBrowserSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get cardBrowserSelectAll;

  /// No description provided for @cardBrowserDeselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get cardBrowserDeselectAll;

  /// No description provided for @cardBrowserSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String cardBrowserSelected(int count);

  /// No description provided for @cardBrowserMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get cardBrowserMove;

  /// No description provided for @cardBrowserEditTags.
  ///
  /// In en, this message translates to:
  /// **'Edit tags'**
  String get cardBrowserEditTags;

  /// No description provided for @cardBrowserEditTagsTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Tags of 1 flashcard} other{Tags of {count} flashcards}}'**
  String cardBrowserEditTagsTitle(int count);

  /// No description provided for @cardBrowserEditTagsSome.
  ///
  /// In en, this message translates to:
  /// **'A dash: only some of them have it.'**
  String get cardBrowserEditTagsSome;

  /// No description provided for @cardBrowserEditTagsApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get cardBrowserEditTagsApply;

  /// No description provided for @cardBrowserTagsEdited.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Changed the tags of 1 flashcard} other{Changed the tags of {count} flashcards}}'**
  String cardBrowserTagsEdited(int count);

  /// No description provided for @cardBrowserResetProgress.
  ///
  /// In en, this message translates to:
  /// **'Reset progress'**
  String get cardBrowserResetProgress;

  /// No description provided for @cardBrowserDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get cardBrowserDelete;

  /// No description provided for @cardBrowserMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get cardBrowserMoreActions;

  /// No description provided for @cardBrowserDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get cardBrowserDone;

  /// No description provided for @cardBrowserDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 flashcard deleted} other{{count} flashcards deleted}}'**
  String cardBrowserDeleted(int count);

  /// No description provided for @cardBrowserMoveTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Move 1 flashcard to} other{Move {count} flashcards to}}'**
  String cardBrowserMoveTitle(int count);

  /// No description provided for @cardBrowserMoved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Moved 1 flashcard to “{title}”} other{Moved {count} flashcards to “{title}”}}'**
  String cardBrowserMoved(int count, String title);

  /// A snack bar when moving flashcards, shown moved at once, failed and they show where they were again.
  ///
  /// In en, this message translates to:
  /// **'The flashcards couldn\'t be moved, so they are where they were.'**
  String get cardBrowserMoveFailed;

  /// No description provided for @cardBrowserNoTags.
  ///
  /// In en, this message translates to:
  /// **'No tags yet. Create tags from a flashcard\'s editor, then apply them here.'**
  String get cardBrowserNoTags;

  /// No description provided for @cardBrowserResetTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Start 1 flashcard afresh?} other{Start {count} flashcards afresh?}}'**
  String cardBrowserResetTitle(int count);

  /// No description provided for @cardBrowserResetMessage.
  ///
  /// In en, this message translates to:
  /// **'They count as new again. Their reviews stay in your history and streaks.'**
  String get cardBrowserResetMessage;

  /// No description provided for @cardBrowserResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get cardBrowserResetConfirm;

  /// No description provided for @cardBrowserReset.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 flashcard starts afresh} other{{count} flashcards start afresh}}'**
  String cardBrowserReset(int count);

  /// No description provided for @studysetShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get studysetShare;

  /// No description provided for @studysetSharePrivate.
  ///
  /// In en, this message translates to:
  /// **'Share: private'**
  String get studysetSharePrivate;

  /// No description provided for @studysetSharePublished.
  ///
  /// In en, this message translates to:
  /// **'Share: published'**
  String get studysetSharePublished;

  /// No description provided for @publishTitle.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get publishTitle;

  /// No description provided for @publishPrivate.
  ///
  /// In en, this message translates to:
  /// **'Not published · only you see it in Halkyon'**
  String get publishPrivate;

  /// No description provided for @publishPublished.
  ///
  /// In en, this message translates to:
  /// **'Published · v{version} · {date}'**
  String publishPublished(int version, String date);

  /// No description provided for @publishIntro.
  ///
  /// In en, this message translates to:
  /// **'A release is this studyset with everything inside it, as it is now. Others can find it, learn from it and copy it. Each release stays as it was; later changes go into the next one.'**
  String get publishIntro;

  /// No description provided for @publishName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get publishName;

  /// No description provided for @publishNameHint.
  ///
  /// In en, this message translates to:
  /// **'japanese'**
  String get publishNameHint;

  /// No description provided for @publishLocation.
  ///
  /// In en, this message translates to:
  /// **'Found at {location}'**
  String publishLocation(String location);

  /// No description provided for @publishNameFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed since you first published: others refer to it.'**
  String get publishNameFixed;

  /// No description provided for @publishLicence.
  ///
  /// In en, this message translates to:
  /// **'Licence'**
  String get publishLicence;

  /// No description provided for @publishLicenceNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get publishLicenceNone;

  /// No description provided for @publishLicenceOpen.
  ///
  /// In en, this message translates to:
  /// **'Allows publishing.'**
  String get publishLicenceOpen;

  /// No description provided for @publishLicenceNoDerivatives.
  ///
  /// In en, this message translates to:
  /// **'Allows publishing as it is: learners keep their changes to themselves.'**
  String get publishLicenceNoDerivatives;

  /// No description provided for @publishLicenceClosed.
  ///
  /// In en, this message translates to:
  /// **'Doesn\'t allow passing it on. Choose another under Edit.'**
  String get publishLicenceClosed;

  /// No description provided for @publishLicenceNotOpen.
  ///
  /// In en, this message translates to:
  /// **'These studysets\' licences don\'t allow passing them on: {titles}'**
  String publishLicenceNotOpen(String titles);

  /// No description provided for @publishNotes.
  ///
  /// In en, this message translates to:
  /// **'What changed'**
  String get publishNotes;

  /// No description provided for @publishNotesHint.
  ///
  /// In en, this message translates to:
  /// **'New in this release…'**
  String get publishNotesHint;

  /// The field naming the release's tags, its author's names for it, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get publishTags;

  /// Example tags of a release, separated by commas.
  ///
  /// In en, this message translates to:
  /// **'Stable, Serverpod 3 – Industrial'**
  String get publishTagsHint;

  /// Error under the tags field.
  ///
  /// In en, this message translates to:
  /// **'At most 5 tags, each up to 60 characters'**
  String get publishTagsInvalid;

  /// Tooltip and title of changing a release's tags.
  ///
  /// In en, this message translates to:
  /// **'Tags of v{version}'**
  String publishReleaseTagsOf(int version);

  /// Below the field changing a release's tags.
  ///
  /// In en, this message translates to:
  /// **'A tag names one release: given here, it leaves the one it was on.'**
  String get publishTagsMove;

  /// No description provided for @publishDescription.
  ///
  /// In en, this message translates to:
  /// **'Description on Explore'**
  String get publishDescription;

  /// No description provided for @publishDescriptionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a description'**
  String get publishDescriptionAdd;

  /// No description provided for @publishDescriptionHelp.
  ///
  /// In en, this message translates to:
  /// **'What people see on Explore before adding it. It starts as the studyset’s own; the studyset keeps its own as it is.'**
  String get publishDescriptionHelp;

  /// No description provided for @publishReleases.
  ///
  /// In en, this message translates to:
  /// **'Releases'**
  String get publishReleases;

  /// No description provided for @publishRelease.
  ///
  /// In en, this message translates to:
  /// **'v{version} · {date}'**
  String publishRelease(int version, String date);

  /// No description provided for @publishButton.
  ///
  /// In en, this message translates to:
  /// **'Publish v{version}'**
  String publishButton(int version);

  /// No description provided for @publishNoProfile.
  ///
  /// In en, this message translates to:
  /// **'A release names you by your public profile. Make one first.'**
  String get publishNoProfile;

  /// No description provided for @publishMakeProfile.
  ///
  /// In en, this message translates to:
  /// **'Make a public profile'**
  String get publishMakeProfile;

  /// No description provided for @publishConflicts.
  ///
  /// In en, this message translates to:
  /// **'These were changed differently on two devices. Settle them first:'**
  String get publishConflicts;

  /// No description provided for @publishConflictsElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Some cards, notes or steps were changed differently on two devices. Sync, then try again.'**
  String get publishConflictsElsewhere;

  /// No description provided for @publishUntitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get publishUntitled;

  /// No description provided for @publishFilesMissing.
  ///
  /// In en, this message translates to:
  /// **'Some files haven\'t reached your instance yet. Try again in a moment.'**
  String get publishFilesMissing;

  /// No description provided for @publishNothingChanged.
  ///
  /// In en, this message translates to:
  /// **'Nothing has changed since the last release.'**
  String get publishNothingChanged;

  /// No description provided for @publishBusy.
  ///
  /// In en, this message translates to:
  /// **'This studyset is being published already. Try again in a moment.'**
  String get publishBusy;

  /// No description provided for @publishSlugInvalid.
  ///
  /// In en, this message translates to:
  /// **'Lower-case letters, digits and hyphens, starting with a letter or digit.'**
  String get publishSlugInvalid;

  /// No description provided for @publishSlugTaken.
  ///
  /// In en, this message translates to:
  /// **'Another of your studysets has this name.'**
  String get publishSlugTaken;

  /// No description provided for @publishNotesTooLong.
  ///
  /// In en, this message translates to:
  /// **'At most 5,000 characters.'**
  String get publishNotesTooLong;

  /// No description provided for @publishDone.
  ///
  /// In en, this message translates to:
  /// **'Published v{version}.'**
  String publishDone(int version);

  /// No description provided for @publishFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach your instance. Nothing was published.'**
  String get publishFailed;

  /// No description provided for @publishUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Publishing can\'t be reached right now.'**
  String get publishUnreachable;

  /// No description provided for @publishRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get publishRetry;

  /// No description provided for @publishCopyLocation.
  ///
  /// In en, this message translates to:
  /// **'Copy address'**
  String get publishCopyLocation;

  /// No description provided for @publishLocationCopied.
  ///
  /// In en, this message translates to:
  /// **'Address copied.'**
  String get publishLocationCopied;

  /// No description provided for @publishedField.
  ///
  /// In en, this message translates to:
  /// **'Release'**
  String get publishedField;

  /// No description provided for @publishedVersion.
  ///
  /// In en, this message translates to:
  /// **'v{version}'**
  String publishedVersion(int version);

  /// No description provided for @exploreSearch.
  ///
  /// In en, this message translates to:
  /// **'Search titles and authors'**
  String get exploreSearch;

  /// No description provided for @exploreLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get exploreLanguages;

  /// No description provided for @exploreAnyLanguage.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get exploreAnyLanguage;

  /// No description provided for @exploreLanguagePair.
  ///
  /// In en, this message translates to:
  /// **'{front} → {back}'**
  String exploreLanguagePair(String front, String back);

  /// No description provided for @exploreKinds.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get exploreKinds;

  /// No description provided for @exploreKindsChosen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 kind of content} other{{count} kinds of content}}'**
  String exploreKindsChosen(int count);

  /// No description provided for @exploreKindCards.
  ///
  /// In en, this message translates to:
  /// **'Flashcards'**
  String get exploreKindCards;

  /// No description provided for @exploreKindNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get exploreKindNotes;

  /// No description provided for @exploreKindPaths.
  ///
  /// In en, this message translates to:
  /// **'Learning paths'**
  String get exploreKindPaths;

  /// No description provided for @exploreKindPdfs.
  ///
  /// In en, this message translates to:
  /// **'PDFs'**
  String get exploreKindPdfs;

  /// No description provided for @exploreKindsIntro.
  ///
  /// In en, this message translates to:
  /// **'Only studysets holding each of these.'**
  String get exploreKindsIntro;

  /// No description provided for @exploreLicense.
  ///
  /// In en, this message translates to:
  /// **'Licence'**
  String get exploreLicense;

  /// No description provided for @exploreLicenseChosen.
  ///
  /// In en, this message translates to:
  /// **'Licence: {count}'**
  String exploreLicenseChosen(int count);

  /// No description provided for @exploreLicenseIntro.
  ///
  /// In en, this message translates to:
  /// **'Only studysets whose licence lets you do each of these. Everything here may be copied and passed on.'**
  String get exploreLicenseIntro;

  /// No description provided for @exploreLicenseAdapt.
  ///
  /// In en, this message translates to:
  /// **'Adapt it'**
  String get exploreLicenseAdapt;

  /// No description provided for @exploreLicenseAdaptDetail.
  ///
  /// In en, this message translates to:
  /// **'Change it and pass on what you made: no NoDerivatives licences.'**
  String get exploreLicenseAdaptDetail;

  /// No description provided for @exploreLicenseCommercial.
  ///
  /// In en, this message translates to:
  /// **'Use it commercially'**
  String get exploreLicenseCommercial;

  /// No description provided for @exploreLicenseCommercialDetail.
  ///
  /// In en, this message translates to:
  /// **'Use it for paid work or teaching: no NonCommercial licences.'**
  String get exploreLicenseCommercialDetail;

  /// In the licence filter sheet, above the licences in use on Explore, of which one may be chosen (decided 17 Nov 2026).
  ///
  /// In en, this message translates to:
  /// **'Only this licence'**
  String get exploreLicenseOne;

  /// No description provided for @exploreLicenseAny.
  ///
  /// In en, this message translates to:
  /// **'Any licence'**
  String get exploreLicenseAny;

  /// No description provided for @exploreClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get exploreClearFilters;

  /// No description provided for @exploreNothingMatches.
  ///
  /// In en, this message translates to:
  /// **'Nothing published here matches.'**
  String get exploreNothingMatches;

  /// No description provided for @exploreBy.
  ///
  /// In en, this message translates to:
  /// **'by {author}'**
  String exploreBy(String author);

  /// No description provided for @exploreRelease.
  ///
  /// In en, this message translates to:
  /// **'v{version} · {date}'**
  String exploreRelease(int version, String date);

  /// No description provided for @exploreMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get exploreMaterial;

  /// No description provided for @exploreLatestRelease.
  ///
  /// In en, this message translates to:
  /// **'Latest release: v{version} · {date}'**
  String exploreLatestRelease(int version, String date);

  /// The dropdown picking which release of a studyset on Explore to add.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get exploreVersion;

  /// The newest release in the version dropdown.
  ///
  /// In en, this message translates to:
  /// **'v{version} (latest)'**
  String exploreVersionLatest(int version);

  /// An earlier release in the version dropdown.
  ///
  /// In en, this message translates to:
  /// **'v{version}'**
  String exploreVersionOf(int version);

  /// No description provided for @exploreAddToLibrary.
  ///
  /// In en, this message translates to:
  /// **'Add to library'**
  String get exploreAddToLibrary;

  /// No description provided for @exploreAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get exploreAdd;

  /// No description provided for @exploreInLibraryShort.
  ///
  /// In en, this message translates to:
  /// **'In library'**
  String get exploreInLibraryShort;

  /// No description provided for @exploreInLibrary.
  ///
  /// In en, this message translates to:
  /// **'In your library'**
  String get exploreInLibrary;

  /// No description provided for @exploreYours.
  ///
  /// In en, this message translates to:
  /// **'Yours'**
  String get exploreYours;

  /// No description provided for @exploreAddCopyAnyway.
  ///
  /// In en, this message translates to:
  /// **'Add a copy anyway'**
  String get exploreAddCopyAnyway;

  /// No description provided for @explorePercent.
  ///
  /// In en, this message translates to:
  /// **'{percent} %'**
  String explorePercent(int percent);

  /// No description provided for @exploreAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to your library.'**
  String get exploreAdded;

  /// No description provided for @exploreOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get exploreOpen;

  /// No description provided for @exploreNeedsNewerApp.
  ///
  /// In en, this message translates to:
  /// **'This studyset needs a newer version of the app.'**
  String get exploreNeedsNewerApp;

  /// No description provided for @exploreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach your instance. Try again.'**
  String get exploreFailed;

  /// No description provided for @exploreNotGivenOut.
  ///
  /// In en, this message translates to:
  /// **'Your instance couldn\'t give out this studyset. Try again later.'**
  String get exploreNotGivenOut;

  /// No description provided for @exploreNotWritten.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add it to your library on this device.'**
  String get exploreNotWritten;

  /// No description provided for @exploreUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Explore can\'t be reached right now.'**
  String get exploreUnreachable;

  /// No description provided for @exploreRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get exploreRetry;

  /// No description provided for @exploreMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get exploreMore;

  /// No description provided for @exploreNoDescription.
  ///
  /// In en, this message translates to:
  /// **'No description.'**
  String get exploreNoDescription;

  /// No description provided for @exploreReadLicence.
  ///
  /// In en, this message translates to:
  /// **'Read the licence'**
  String get exploreReadLicence;

  /// No description provided for @publishWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Take off Explore'**
  String get publishWithdraw;

  /// No description provided for @publishWithdrawTitle.
  ///
  /// In en, this message translates to:
  /// **'Take it off Explore?'**
  String get publishWithdrawTitle;

  /// No description provided for @publishWithdrawMessage.
  ///
  /// In en, this message translates to:
  /// **'Nobody can add it any more, and copies get no updates. Its releases stay as they are; publishing it again brings it back.'**
  String get publishWithdrawMessage;

  /// No description provided for @publishWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn · copies get no updates'**
  String get publishWithdrawn;

  /// No description provided for @publishWithdrawnDone.
  ///
  /// In en, this message translates to:
  /// **'Taken off Explore.'**
  String get publishWithdrawnDone;

  /// No description provided for @copyUpdateOut.
  ///
  /// In en, this message translates to:
  /// **'v{version} is out: {summary}.'**
  String copyUpdateOut(int version, String summary);

  /// No description provided for @copyUpdateChanged.
  ///
  /// In en, this message translates to:
  /// **'{count} changed'**
  String copyUpdateChanged(int count);

  /// No description provided for @copyUpdateAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String copyUpdateAdded(int count);

  /// No description provided for @copyUpdateWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'{count} withdrawn'**
  String copyUpdateWithdrawn(int count);

  /// No description provided for @copyUpdateNothing.
  ///
  /// In en, this message translates to:
  /// **'nothing in your copy changes'**
  String get copyUpdateNothing;

  /// No description provided for @copyUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get copyUpdate;

  /// No description provided for @copyUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated to v{version}.'**
  String copyUpdated(int version);

  /// No description provided for @copyUpdatedToSettle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One has a change of yours there too: open it to choose.} other{{count} have a change of yours there too: open them to choose.}}'**
  String copyUpdatedToSettle(int count);

  /// No description provided for @copyUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach your instance. Try again.'**
  String get copyUpdateFailed;

  /// No description provided for @cardBrowserStatusWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn by the author'**
  String get cardBrowserStatusWithdrawn;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacy;

  /// No description provided for @settingsCountLearning.
  ///
  /// In en, this message translates to:
  /// **'Count my learning in Explore'**
  String get settingsCountLearning;

  /// No description provided for @settingsCountLearningSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Explore shows how many people on this instance learn a published studyset: those who chose this and studied it on 3 or more days in the last 30, rounded, from 5 on. Nothing about you is shown, and nothing leaves the instance.'**
  String get settingsCountLearningSubtitle;

  /// No description provided for @exploreLearners.
  ///
  /// In en, this message translates to:
  /// **'{count}+ learn this here'**
  String exploreLearners(int count);

  /// No description provided for @publishLearnersFew.
  ///
  /// In en, this message translates to:
  /// **'Fewer than 5 learn it here, of those who chose to be counted.'**
  String get publishLearnersFew;

  /// No description provided for @publishForkForbidden.
  ///
  /// In en, this message translates to:
  /// **'Its original forbids passing on adaptations: only its author publishes it.'**
  String get publishForkForbidden;

  /// No description provided for @publishLicenseMustStay.
  ///
  /// In en, this message translates to:
  /// **'Its original asks adaptations to stay under {license}: choose it under Edit, for every studyset in it.'**
  String publishLicenseMustStay(String license);

  /// No description provided for @exploreBasedOn.
  ///
  /// In en, this message translates to:
  /// **'based on {location}'**
  String exploreBasedOn(String location);

  /// No description provided for @feedbackReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get feedbackReport;

  /// No description provided for @feedbackSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Suggestion'**
  String get feedbackSuggestion;

  /// No description provided for @feedbackOnStudyset.
  ///
  /// In en, this message translates to:
  /// **'On the studyset'**
  String get feedbackOnStudyset;

  /// No description provided for @feedbackOnCard.
  ///
  /// In en, this message translates to:
  /// **'On a flashcard'**
  String get feedbackOnCard;

  /// No description provided for @feedbackOnNote.
  ///
  /// In en, this message translates to:
  /// **'On a note'**
  String get feedbackOnNote;

  /// No description provided for @feedbackOnStep.
  ///
  /// In en, this message translates to:
  /// **'On a step'**
  String get feedbackOnStep;

  /// No description provided for @feedbackByOn.
  ///
  /// In en, this message translates to:
  /// **'{name} · {date}'**
  String feedbackByOn(String name, String date);

  /// No description provided for @feedbackStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get feedbackStatusClosed;

  /// No description provided for @feedbackStatusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get feedbackStatusAccepted;

  /// No description provided for @feedbackStatusDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get feedbackStatusDeclined;

  /// No description provided for @feedbackStatusHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get feedbackStatusHidden;

  /// No description provided for @feedbackReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Write a reply…'**
  String get feedbackReplyHint;

  /// No description provided for @feedbackSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get feedbackSend;

  /// No description provided for @feedbackAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get feedbackAccept;

  /// No description provided for @feedbackDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get feedbackDecline;

  /// No description provided for @feedbackClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get feedbackClose;

  /// No description provided for @feedbackReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get feedbackReopen;

  /// No description provided for @feedbackHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get feedbackHide;

  /// No description provided for @feedbackShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get feedbackShow;

  /// No description provided for @feedbackBlock.
  ///
  /// In en, this message translates to:
  /// **'Block {name}'**
  String feedbackBlock(String name);

  /// No description provided for @feedbackBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Block {name}?'**
  String feedbackBlockTitle(String name);

  /// No description provided for @feedbackBlockMessage.
  ///
  /// In en, this message translates to:
  /// **'What they wrote on your studysets, and write, shows to nobody but them.'**
  String get feedbackBlockMessage;

  /// No description provided for @feedbackProposed.
  ///
  /// In en, this message translates to:
  /// **'Proposed'**
  String get feedbackProposed;

  /// No description provided for @feedbackYours.
  ///
  /// In en, this message translates to:
  /// **'Yours now'**
  String get feedbackYours;

  /// No description provided for @feedbackAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get feedbackAuthor;

  /// No description provided for @feedbackAccepted.
  ///
  /// In en, this message translates to:
  /// **'Taken into your studyset. The next release credits its writer.'**
  String get feedbackAccepted;

  /// No description provided for @feedbackDecided.
  ///
  /// In en, this message translates to:
  /// **'Done.'**
  String get feedbackDecided;

  /// No description provided for @feedbackReplied.
  ///
  /// In en, this message translates to:
  /// **'Reply sent.'**
  String get feedbackReplied;

  /// No description provided for @feedbackBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked.'**
  String get feedbackBlocked;

  /// No description provided for @feedbackNotTaken.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be taken: what it is about isn\'t in your studyset any more.'**
  String get feedbackNotTaken;

  /// No description provided for @feedbackFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach your instance. Try again.'**
  String get feedbackFailed;

  /// No description provided for @feedbackUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Reports and suggestions can\'t be reached right now.'**
  String get feedbackUnreachable;

  /// No description provided for @feedbackRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get feedbackRetry;

  /// No description provided for @inboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get inboxTitle;

  /// No description provided for @inboxIntro.
  ///
  /// In en, this message translates to:
  /// **'Questions and answers, reports and suggestions on your published studysets, and those you wrote in.'**
  String get inboxIntro;

  /// No description provided for @inboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet.'**
  String get inboxEmpty;

  /// No description provided for @studysetFeedback.
  ///
  /// In en, this message translates to:
  /// **'Reports and suggestions'**
  String get studysetFeedback;

  /// No description provided for @studysetFeedbackEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nobody has reported or suggested anything yet.'**
  String get studysetFeedbackEmpty;

  /// No description provided for @reportToAuthor.
  ///
  /// In en, this message translates to:
  /// **'Report to the author'**
  String get reportToAuthor;

  /// No description provided for @discussionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Discussions'**
  String get discussionsTitle;

  /// No description provided for @discussionsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search questions'**
  String get discussionsSearch;

  /// No description provided for @discussionsAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask a question'**
  String get discussionsAsk;

  /// No description provided for @discussionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No questions yet'**
  String get discussionsEmpty;

  /// No description provided for @discussionsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Ask the first: about the studyset, a topic or one of its flashcards.'**
  String get discussionsEmptyHint;

  /// No description provided for @discussionsNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No question\'s title says that.'**
  String get discussionsNoMatch;

  /// No description provided for @discussionsMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get discussionsMore;

  /// No description provided for @discussionsUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The discussions can\'t be reached right now.'**
  String get discussionsUnreachable;

  /// No description provided for @discussionsAnswers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No answers} =1{1 answer} other{{count} answers}}'**
  String discussionsAnswers(int count);

  /// No description provided for @discussionsBy.
  ///
  /// In en, this message translates to:
  /// **'{name} · {date}'**
  String discussionsBy(String name, String date);

  /// No description provided for @discussionsSomeone.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get discussionsSomeone;

  /// No description provided for @discussionsDeletedQuestion.
  ///
  /// In en, this message translates to:
  /// **'Deleted question'**
  String get discussionsDeletedQuestion;

  /// No description provided for @discussionsHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get discussionsHidden;

  /// No description provided for @discussionsAboutCard.
  ///
  /// In en, this message translates to:
  /// **'About a flashcard'**
  String get discussionsAboutCard;

  /// No description provided for @discussionsAboutNote.
  ///
  /// In en, this message translates to:
  /// **'About a note'**
  String get discussionsAboutNote;

  /// No description provided for @discussionsAboutStep.
  ///
  /// In en, this message translates to:
  /// **'About a step'**
  String get discussionsAboutStep;

  /// No description provided for @discussionsAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get discussionsAccepted;

  /// No description provided for @discussionsOn.
  ///
  /// In en, this message translates to:
  /// **'On {title}'**
  String discussionsOn(String title);

  /// No description provided for @discussionRefusalNoIdentity.
  ///
  /// In en, this message translates to:
  /// **'To ask and answer, sign in with an identity in Profile: posts show who wrote them.'**
  String get discussionRefusalNoIdentity;

  /// No description provided for @discussionRefusalNoProfile.
  ///
  /// In en, this message translates to:
  /// **'To ask and answer, make a public profile in Profile: posts show who wrote them.'**
  String get discussionRefusalNoProfile;

  /// No description provided for @discussionRefusalBlocked.
  ///
  /// In en, this message translates to:
  /// **'The author of this studyset keeps you from writing on their studysets.'**
  String get discussionRefusalBlocked;

  /// No description provided for @discussionRefusalWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'The author took this studyset off Explore: what is here stays, but nothing new is asked.'**
  String get discussionRefusalWithdrawn;

  /// No description provided for @discussionRefusalNotInRelease.
  ///
  /// In en, this message translates to:
  /// **'That isn\'t in the studyset\'s release any more.'**
  String get discussionRefusalNotInRelease;

  /// No description provided for @discussionRefusalEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write something first.'**
  String get discussionRefusalEmpty;

  /// No description provided for @discussionRefusalTooLong.
  ///
  /// In en, this message translates to:
  /// **'That\'s longer than allowed.'**
  String get discussionRefusalTooLong;

  /// No description provided for @discussionRefusalTooMany.
  ///
  /// In en, this message translates to:
  /// **'You\'ve written a lot in the last hour. Try again a little later.'**
  String get discussionRefusalTooMany;

  /// No description provided for @discussionRefusalWithFiles.
  ///
  /// In en, this message translates to:
  /// **'Images and sounds can\'t be posted: your files are yours alone, so nobody else would see them.'**
  String get discussionRefusalWithFiles;

  /// No description provided for @discussionFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the instance. Try again once you are online.'**
  String get discussionFailed;

  /// No description provided for @discussionTitle.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get discussionTitle;

  /// No description provided for @discussionMissing.
  ///
  /// In en, this message translates to:
  /// **'This question isn\'t there any more.'**
  String get discussionMissing;

  /// No description provided for @discussionDeleted.
  ///
  /// In en, this message translates to:
  /// **'This was deleted.'**
  String get discussionDeleted;

  /// No description provided for @discussionEdited.
  ///
  /// In en, this message translates to:
  /// **'edited'**
  String get discussionEdited;

  /// No description provided for @discussionWriteAnswer.
  ///
  /// In en, this message translates to:
  /// **'Write an answer'**
  String get discussionWriteAnswer;

  /// No description provided for @discussionYourAnswer.
  ///
  /// In en, this message translates to:
  /// **'Your answer'**
  String get discussionYourAnswer;

  /// No description provided for @discussionEditHeading.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get discussionEditHeading;

  /// No description provided for @discussionTitleField.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get discussionTitleField;

  /// No description provided for @discussionTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What do you want to know?'**
  String get discussionTitleHint;

  /// No description provided for @discussionPost.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get discussionPost;

  /// No description provided for @discussionComment.
  ///
  /// In en, this message translates to:
  /// **'Add a comment'**
  String get discussionComment;

  /// No description provided for @discussionCommentHint.
  ///
  /// In en, this message translates to:
  /// **'A short remark'**
  String get discussionCommentHint;

  /// No description provided for @discussionAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get discussionAccept;

  /// No description provided for @discussionUnaccept.
  ///
  /// In en, this message translates to:
  /// **'Take back'**
  String get discussionUnaccept;

  /// No description provided for @discussionMenu.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get discussionMenu;

  /// No description provided for @discussionMenuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get discussionMenuEdit;

  /// No description provided for @discussionMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get discussionMenuDelete;

  /// No description provided for @discussionMenuHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get discussionMenuHide;

  /// No description provided for @discussionMenuShow.
  ///
  /// In en, this message translates to:
  /// **'Show again'**
  String get discussionMenuShow;

  /// No description provided for @discussionMenuBlock.
  ///
  /// In en, this message translates to:
  /// **'Block {name}'**
  String discussionMenuBlock(String name);

  /// No description provided for @discussionDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this?'**
  String get discussionDeleteTitle;

  /// No description provided for @discussionDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'What others replied under it stays, without your text and name.'**
  String get discussionDeleteBody;

  /// No description provided for @discussionAnswered.
  ///
  /// In en, this message translates to:
  /// **'Answer posted.'**
  String get discussionAnswered;

  /// No description provided for @discussionCommented.
  ///
  /// In en, this message translates to:
  /// **'Comment posted.'**
  String get discussionCommented;

  /// No description provided for @discussionSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get discussionSaved;

  /// No description provided for @discussionDeletedDone.
  ///
  /// In en, this message translates to:
  /// **'Deleted.'**
  String get discussionDeletedDone;

  /// No description provided for @discussionAcceptedDone.
  ///
  /// In en, this message translates to:
  /// **'Answer accepted.'**
  String get discussionAcceptedDone;

  /// No description provided for @discussionUnacceptedDone.
  ///
  /// In en, this message translates to:
  /// **'No answer accepted now.'**
  String get discussionUnacceptedDone;

  /// No description provided for @discussionHiddenDone.
  ///
  /// In en, this message translates to:
  /// **'Hidden: only its writer and you see it.'**
  String get discussionHiddenDone;

  /// No description provided for @discussionShownDone.
  ///
  /// In en, this message translates to:
  /// **'Shown again.'**
  String get discussionShownDone;

  /// No description provided for @discussionBlockedDone.
  ///
  /// In en, this message translates to:
  /// **'Blocked: what they write on your studysets shows to them alone.'**
  String get discussionBlockedDone;

  /// No description provided for @discussionAskAbout.
  ///
  /// In en, this message translates to:
  /// **'Ask about this'**
  String get discussionAskAbout;

  /// No description provided for @inboxDiscussions.
  ///
  /// In en, this message translates to:
  /// **'Discussions'**
  String get inboxDiscussions;

  /// No description provided for @inboxFeedback.
  ///
  /// In en, this message translates to:
  /// **'Reports and suggestions'**
  String get inboxFeedback;

  /// No description provided for @inboxDiscussionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No discussions yet.'**
  String get inboxDiscussionsEmpty;

  /// No description provided for @cardReportToAuthor.
  ///
  /// In en, this message translates to:
  /// **'Send to the author too'**
  String get cardReportToAuthor;

  /// No description provided for @cardReportToAuthorHint.
  ///
  /// In en, this message translates to:
  /// **'Public: everyone learning it reads it, with your public profile.'**
  String get cardReportToAuthorHint;

  /// No description provided for @feedbackReportSent.
  ///
  /// In en, this message translates to:
  /// **'Sent to the author.'**
  String get feedbackReportSent;

  /// No description provided for @suggestToAuthor.
  ///
  /// In en, this message translates to:
  /// **'Suggest to the author'**
  String get suggestToAuthor;

  /// No description provided for @suggestHint.
  ///
  /// In en, this message translates to:
  /// **'What it changes, and why'**
  String get suggestHint;

  /// No description provided for @suggestIntro.
  ///
  /// In en, this message translates to:
  /// **'The author sees it as you have it now, beside theirs. Public: everyone learning it reads it, with your public profile.'**
  String get suggestIntro;

  /// No description provided for @suggestSent.
  ///
  /// In en, this message translates to:
  /// **'Suggestion sent.'**
  String get suggestSent;

  /// No description provided for @suggestNoDerivatives.
  ///
  /// In en, this message translates to:
  /// **'Its licence forbids adaptations: no suggestions.'**
  String get suggestNoDerivatives;

  /// No description provided for @kanjiExampleWords.
  ///
  /// In en, this message translates to:
  /// **'Words with it'**
  String get kanjiExampleWords;

  /// No description provided for @settingsAssistant.
  ///
  /// In en, this message translates to:
  /// **'Web search'**
  String get settingsAssistant;

  /// No description provided for @settingsAskAssistant.
  ///
  /// In en, this message translates to:
  /// **'Search the web from the app'**
  String get settingsAskAssistant;

  /// No description provided for @settingsAskAssistantSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Off unless you turn it on. Adds a field on Home and a button in the Library, on a studyset and while studying. A question opens as a web search, with only the parts of a card you choose; nothing is sent from here.'**
  String get settingsAskAssistantSubtitle;

  /// No description provided for @assistantOpen.
  ///
  /// In en, this message translates to:
  /// **'Search the web'**
  String get assistantOpen;

  /// No description provided for @assistantClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get assistantClose;

  /// The tooltip of the assistant's button while a conversation is folded away into it, its sheet swiped down.
  ///
  /// In en, this message translates to:
  /// **'Back to the conversation'**
  String get assistantBackToConversation;

  /// The heading of the assistant's pane at the window's end, from expanded windows on, while no conversation goes on.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get assistantPaneTitle;

  /// Tooltip of the rail's assistant button while its pane is open, and of the pane's own close button.
  ///
  /// In en, this message translates to:
  /// **'Close the assistant'**
  String get assistantPaneClose;

  /// Shown in the assistant's empty pane above its field: the field asks about the screen in view.
  ///
  /// In en, this message translates to:
  /// **'Ask about what you see beside: the questions go along with it.'**
  String get assistantPaneHint;

  /// A line of context handed to the AI assistant after the question.
  ///
  /// In en, this message translates to:
  /// **'Front: {text}'**
  String assistantLineFront(String text);

  /// No description provided for @assistantLineBack.
  ///
  /// In en, this message translates to:
  /// **'Back: {text}'**
  String assistantLineBack(String text);

  /// No description provided for @assistantLineHint.
  ///
  /// In en, this message translates to:
  /// **'Hint {number}: {text}'**
  String assistantLineHint(int number, String text);

  /// No description provided for @assistantLineExplanation.
  ///
  /// In en, this message translates to:
  /// **'Explanation: {text}'**
  String assistantLineExplanation(String text);

  /// No description provided for @assistantLineDescription.
  ///
  /// In en, this message translates to:
  /// **'Description: {text}'**
  String assistantLineDescription(String text);

  /// No description provided for @assistantChipStudyset.
  ///
  /// In en, this message translates to:
  /// **'Studyset: {title}'**
  String assistantChipStudyset(String title);

  /// A chip sending an image on the card (ADR 0021, D12).
  ///
  /// In en, this message translates to:
  /// **'Image {number}'**
  String assistantChipImage(int number);

  /// No description provided for @assistantHintWeb.
  ///
  /// In en, this message translates to:
  /// **'Search the web…'**
  String get assistantHintWeb;

  /// No description provided for @assistantSendWeb.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get assistantSendWeb;

  /// No description provided for @assistantSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'The search couldn\'t be opened.'**
  String get assistantSearchFailed;

  /// No description provided for @assistantChoose.
  ///
  /// In en, this message translates to:
  /// **'Who answers'**
  String get assistantChoose;

  /// No description provided for @assistantWebSearch.
  ///
  /// In en, this message translates to:
  /// **'Web search'**
  String get assistantWebSearch;

  /// Under an assistant in the field's menu that the person hasn't agreed to yet.
  ///
  /// In en, this message translates to:
  /// **'Read and agree first'**
  String get assistantChooseAgree;

  /// No description provided for @assistantChooseOwn.
  ///
  /// In en, this message translates to:
  /// **'With your key'**
  String get assistantChooseOwn;

  /// No description provided for @assistantHintAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask {name}…'**
  String assistantHintAsk(String name);

  /// No description provided for @assistantSendAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get assistantSendAsk;

  /// Tooltip of the scope chip: how far an assistant may look beyond the parts chosen.
  ///
  /// In en, this message translates to:
  /// **'What it may look up'**
  String get assistantScope;

  /// The first line of the Effort submenu, not a button (ADR 0021, D63; the developer's, 17 Nov 2026): more effort thinks longer and uses more of the budget.
  ///
  /// In en, this message translates to:
  /// **'How much it thinks before it answers'**
  String get assistantEffortExplanation;

  /// The effort the operator set up for an assistant, among those to choose, by its name.
  ///
  /// In en, this message translates to:
  /// **'{effort} (default)'**
  String assistantEffortDefault(String effort);

  /// In the menu of who answers, the submenu of how much the assistant thinks (D63), with the one it asks at.
  ///
  /// In en, this message translates to:
  /// **'Effort: {effort}'**
  String assistantEffortMenu(String effort);

  /// Title of the sheet, and tooltip of the row below the field opening it (D67): how far the assistant looks, and the parts sent along.
  ///
  /// In en, this message translates to:
  /// **'What goes along'**
  String get assistantContext;

  /// No description provided for @assistantContextReach.
  ///
  /// In en, this message translates to:
  /// **'How far it looks'**
  String get assistantContextReach;

  /// No description provided for @assistantContextParts.
  ///
  /// In en, this message translates to:
  /// **'Send along'**
  String get assistantContextParts;

  /// Beside how far it looks on the row below the field: how many parts were chosen to go along.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 part} other{{count} parts}}'**
  String assistantContextChosen(int count);

  /// No description provided for @assistantContextDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get assistantContextDone;

  /// The + below the field (D67), for an assistant that reads images.
  ///
  /// In en, this message translates to:
  /// **'Attach a photo or file'**
  String get assistantAttach;

  /// The + below the field (D67), for an assistant that reads no images.
  ///
  /// In en, this message translates to:
  /// **'Attach a file'**
  String get assistantAttachFile;

  /// The kind of files the + offers, in the platform's file dialog.
  ///
  /// In en, this message translates to:
  /// **'Images, PDFs and text files'**
  String get assistantAttachFiles;

  /// No description provided for @assistantAttachNotRead.
  ///
  /// In en, this message translates to:
  /// **'{name} can\'t go along: only images, PDFs and text files can.'**
  String assistantAttachNotRead(String name);

  /// No description provided for @assistantAttachTooLarge.
  ///
  /// In en, this message translates to:
  /// **'{name} is larger than 5 MB, more than assistants take.'**
  String assistantAttachTooLarge(String name);

  /// No description provided for @assistantAttachNoImages.
  ///
  /// In en, this message translates to:
  /// **'{name} is an image, and {assistant} reads none.'**
  String assistantAttachNoImages(String name, String assistant);

  /// No description provided for @assistantAttachRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get assistantAttachRemove;

  /// The microphone below the field while it is empty (D67): the device's own speech recognition writes what is said.
  ///
  /// In en, this message translates to:
  /// **'Speak your question'**
  String get assistantSpeak;

  /// No description provided for @assistantStopListening.
  ///
  /// In en, this message translates to:
  /// **'Stop listening'**
  String get assistantStopListening;

  /// No description provided for @assistantSpeechUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This device can\'t listen now. Check that the app may use the microphone and that speech recognition is on.'**
  String get assistantSpeechUnavailable;

  /// No description provided for @assistantScopeTicked.
  ///
  /// In en, this message translates to:
  /// **'Only what I choose'**
  String get assistantScopeTicked;

  /// No description provided for @assistantScopeStudyset.
  ///
  /// In en, this message translates to:
  /// **'This studyset'**
  String get assistantScopeStudyset;

  /// No description provided for @assistantScopeTree.
  ///
  /// In en, this message translates to:
  /// **'Its tree'**
  String get assistantScopeTree;

  /// No description provided for @assistantScopeLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get assistantScopeLibrary;

  /// No description provided for @assistantScopeTickedLong.
  ///
  /// In en, this message translates to:
  /// **'Only what I send along'**
  String get assistantScopeTickedLong;

  /// No description provided for @assistantScopeStudysetLong.
  ///
  /// In en, this message translates to:
  /// **'This studyset with its topics'**
  String get assistantScopeStudysetLong;

  /// No description provided for @assistantScopeTreeLong.
  ///
  /// In en, this message translates to:
  /// **'Its whole tree, from the top'**
  String get assistantScopeTreeLong;

  /// No description provided for @assistantScopeLibraryLong.
  ///
  /// In en, this message translates to:
  /// **'My whole library'**
  String get assistantScopeLibraryLong;

  /// No description provided for @assistantScopePrivate.
  ///
  /// In en, this message translates to:
  /// **'Include private studysets'**
  String get assistantScopePrivate;

  /// No description provided for @assistantScopeWithPrivate.
  ///
  /// In en, this message translates to:
  /// **'{scope}, private ones too'**
  String assistantScopeWithPrivate(String scope);

  /// No description provided for @assistantHistory.
  ///
  /// In en, this message translates to:
  /// **'Conversations'**
  String get assistantHistory;

  /// No description provided for @assistantHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet'**
  String get assistantHistoryEmpty;

  /// No description provided for @assistantHistoryEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Ask an assistant in the field below.'**
  String get assistantHistoryEmptyHint;

  /// A conversation that explained a card missed (D53, D54).
  ///
  /// In en, this message translates to:
  /// **'Card explained'**
  String get assistantHistoryExplained;

  /// A conversation that checked what was written (D54).
  ///
  /// In en, this message translates to:
  /// **'Checked for mistakes'**
  String get assistantHistoryChecked;

  /// No description provided for @assistantHistoryDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete conversation'**
  String get assistantHistoryDelete;

  /// No description provided for @assistantHistoryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Conversation deleted'**
  String get assistantHistoryDeleted;

  /// No description provided for @assistantGone.
  ///
  /// In en, this message translates to:
  /// **'An assistant no longer offered'**
  String get assistantGone;

  /// No description provided for @assistantGoneNote.
  ///
  /// In en, this message translates to:
  /// **'This assistant is no longer offered to you here, so the conversation can\'t go on.'**
  String get assistantGoneNote;

  /// No description provided for @assistantNotKept.
  ///
  /// In en, this message translates to:
  /// **'Not kept: this device can\'t encrypt conversations, so this one is gone once you close it.'**
  String get assistantNotKept;

  /// No description provided for @assistantFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Ask more…'**
  String get assistantFollowUp;

  /// No description provided for @assistantStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get assistantStop;

  /// No description provided for @assistantAnswering.
  ///
  /// In en, this message translates to:
  /// **'Answering…'**
  String get assistantAnswering;

  /// No description provided for @assistantStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped before it answered.'**
  String get assistantStopped;

  /// No description provided for @assistantStoppedEarly.
  ///
  /// In en, this message translates to:
  /// **'It looked things up too often and stopped without an answer.'**
  String get assistantStoppedEarly;

  /// No description provided for @assistantNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer.'**
  String get assistantNoAnswer;

  /// No description provided for @assistantCopyAnswer.
  ///
  /// In en, this message translates to:
  /// **'Copy the answer'**
  String get assistantCopyAnswer;

  /// No description provided for @assistantCopied.
  ///
  /// In en, this message translates to:
  /// **'Answer copied'**
  String get assistantCopied;

  /// No description provided for @assistantLookedUpStudysets.
  ///
  /// In en, this message translates to:
  /// **'Listed {count, plural, =0{no studysets} =1{1 studyset} other{{count} studysets}}'**
  String assistantLookedUpStudysets(int count);

  /// No description provided for @assistantLookedUpCards.
  ///
  /// In en, this message translates to:
  /// **'Looked for “{query}” in cards: {count, plural, =0{none found} =1{1 found} other{{count} found}}'**
  String assistantLookedUpCards(String query, int count);

  /// No description provided for @assistantLookedUpNotes.
  ///
  /// In en, this message translates to:
  /// **'Looked for “{query}” in notes: {count, plural, =0{none found} =1{1 found} other{{count} found}}'**
  String assistantLookedUpNotes(String query, int count);

  /// No description provided for @assistantLookedUpNote.
  ///
  /// In en, this message translates to:
  /// **'Read a note'**
  String get assistantLookedUpNote;

  /// No description provided for @assistantLookedUpNoNote.
  ///
  /// In en, this message translates to:
  /// **'Looked for a note, found none'**
  String get assistantLookedUpNoNote;

  /// No description provided for @assistantListedPdfs.
  ///
  /// In en, this message translates to:
  /// **'Listed {count, plural, =0{no PDFs} =1{1 PDF} other{{count} PDFs}}'**
  String assistantListedPdfs(int count);

  /// No description provided for @assistantLookedUpPdfs.
  ///
  /// In en, this message translates to:
  /// **'Looked for “{query}” in PDFs: {count, plural, =0{none found} =1{1 found} other{{count} found}}'**
  String assistantLookedUpPdfs(String query, int count);

  /// No description provided for @assistantLookedUpPage.
  ///
  /// In en, this message translates to:
  /// **'Read a page of a PDF'**
  String get assistantLookedUpPage;

  /// No description provided for @assistantLookedUpNoPage.
  ///
  /// In en, this message translates to:
  /// **'Looked for a page of a PDF, couldn\'t read it'**
  String get assistantLookedUpNoPage;

  /// No description provided for @assistantShownImage.
  ///
  /// In en, this message translates to:
  /// **'Was shown an image you approved'**
  String get assistantShownImage;

  /// No description provided for @assistantNotShownImage.
  ///
  /// In en, this message translates to:
  /// **'Was not shown an image'**
  String get assistantNotShownImage;

  /// No description provided for @assistantShownPage.
  ///
  /// In en, this message translates to:
  /// **'Was shown a page you approved'**
  String get assistantShownPage;

  /// No description provided for @assistantNotShownPage.
  ///
  /// In en, this message translates to:
  /// **'Was not shown a page'**
  String get assistantNotShownPage;

  /// The model asks for an image; the person approves each (D12).
  ///
  /// In en, this message translates to:
  /// **'{name} asks to see image {number} of the card “{title}”.'**
  String assistantImageAskCard(String name, int number, String title);

  /// No description provided for @assistantImageAskPage.
  ///
  /// In en, this message translates to:
  /// **'{name} asks to see page {page} of “{title}” as a picture.'**
  String assistantImageAskPage(String name, int page, String title);

  /// No description provided for @assistantImageShow.
  ///
  /// In en, this message translates to:
  /// **'Show it'**
  String get assistantImageShow;

  /// No description provided for @assistantImageDontShow.
  ///
  /// In en, this message translates to:
  /// **'Don\'t show'**
  String get assistantImageDontShow;

  /// The warning before a private studyset's content goes to a remote model (ADR 0021, D9).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Send a private studyset to {name}?} other{Send private studysets to {name}?}}'**
  String assistantPrivateTitle(int count, String name);

  /// The warning for an assistant the operator granted, asked through the instance.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It is end-to-end encrypted, so that not even {instance} can read it. What {name} looks up in it, or what you chose of it, passes through {instance}, which keeps none of it, to {host}, which reads it under the provider\'s terms.} other{They are end-to-end encrypted, so that not even {instance} can read them. What {name} looks up in them, or what you chose of them, passes through {instance}, which keeps none of it, to {host}, which reads it under the provider\'s terms.}}'**
  String assistantPrivateGranted(
    int count,
    String name,
    String instance,
    String host,
  );

  /// The warning for the person's own assistant, asked directly.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It is end-to-end encrypted, so that not even the instance can read it. What {name} looks up in it, or what you chose of it, goes straight to {host}, which reads it under the provider\'s terms.} other{They are end-to-end encrypted, so that not even the instance can read them. What {name} looks up in them, or what you chose of them, goes straight to {host}, which reads it under the provider\'s terms.}}'**
  String assistantPrivateOwn(int count, String name, String host);

  /// D17: asked once, taken back in the privacy dialog.
  ///
  /// In en, this message translates to:
  /// **'You\'re asked once for each studyset and assistant. Take it back from the lock beside the studyset.'**
  String get assistantPrivateOnce;

  /// No description provided for @assistantPrivateTerms.
  ///
  /// In en, this message translates to:
  /// **'The provider\'s terms'**
  String get assistantPrivateTerms;

  /// Agrees and sends.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get assistantPrivateSend;

  /// The mark on the assistant's button while an agreement holds (D17).
  ///
  /// In en, this message translates to:
  /// **'{name} may be sent this private studyset'**
  String assistantPrivateMark(String name);

  /// The privacy dialog's list of the assistants agreed to (D17).
  ///
  /// In en, this message translates to:
  /// **'Assistants it may go to'**
  String get studysetPrivacyAssistants;

  /// Takes an agreement back.
  ///
  /// In en, this message translates to:
  /// **'Take back'**
  String get studysetPrivacyTakeBack;

  /// The privacy dialog's answer on checking what is written (ADR 0024).
  ///
  /// In en, this message translates to:
  /// **'Spelling and grammar'**
  String get studysetPrivacyGrammar;

  /// No description provided for @studysetPrivacyGrammarChecked.
  ///
  /// In en, this message translates to:
  /// **'Checked by {instance} as you write'**
  String studysetPrivacyGrammarChecked(String instance);

  /// No description provided for @studysetPrivacyGrammarNotChecked.
  ///
  /// In en, this message translates to:
  /// **'Not checked as you write'**
  String get studysetPrivacyGrammarNotChecked;

  /// Has an assistant explain a card missed.
  ///
  /// In en, this message translates to:
  /// **'Explain'**
  String get assistantExplain;

  /// The question an assistant is asked about a card missed.
  ///
  /// In en, this message translates to:
  /// **'Why is this the answer?'**
  String get assistantExplainQuestion;

  /// Asks an assistant why a reading typed is wrong (D54).
  ///
  /// In en, this message translates to:
  /// **'Why?'**
  String get studyTypedWhy;

  /// The question an assistant is asked about a reading typed wrong.
  ///
  /// In en, this message translates to:
  /// **'I typed “{typed}”. Why isn\'t that right?'**
  String assistantWhyTyped(String typed);

  /// In place of suggestions for a mistake that has none.
  ///
  /// In en, this message translates to:
  /// **'No suggestions'**
  String get grammarNoSuggestions;

  /// No description provided for @grammarNothingFound.
  ///
  /// In en, this message translates to:
  /// **'No spelling or grammar mistakes found'**
  String get grammarNothingFound;

  /// The banner above an editor in a private studyset not asked yet (ADR 0024).
  ///
  /// In en, this message translates to:
  /// **'Check spelling and grammar in this private studyset? While it is checked, what you write here goes to {instance} readable, a paragraph at a time; neither the instance nor its LanguageTool keeps any of it. You\'re asked once for this studyset and its topics.'**
  String grammarPrivateAsk(String instance);

  /// No description provided for @grammarPrivateNotHere.
  ///
  /// In en, this message translates to:
  /// **'Not here'**
  String get grammarPrivateNotHere;

  /// No description provided for @grammarPrivateCheckHere.
  ///
  /// In en, this message translates to:
  /// **'Check here'**
  String get grammarPrivateCheckHere;

  /// The sheet of cards an assistant proposes (ADR 0021, D55).
  ///
  /// In en, this message translates to:
  /// **'Flashcards by {name}'**
  String proposalsTitle(String name);

  /// No description provided for @proposalsWriting.
  ///
  /// In en, this message translates to:
  /// **'{name} is writing flashcards…'**
  String proposalsWriting(String name);

  /// No description provided for @proposalsNone.
  ///
  /// In en, this message translates to:
  /// **'{name} proposed no flashcards.'**
  String proposalsNone(String name);

  /// No description provided for @proposalsCheck.
  ///
  /// In en, this message translates to:
  /// **'Check each card before adding it: an assistant can be wrong.'**
  String get proposalsCheck;

  /// Changes a card proposed before it is added.
  ///
  /// In en, this message translates to:
  /// **'Edit flashcard'**
  String get proposalsEdit;

  /// No description provided for @proposalsAdd.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Add flashcards} =1{Add 1 flashcard} other{Add {count} flashcards}}'**
  String proposalsAdd(int count);

  /// No description provided for @proposalsAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 flashcard added} other{{count} flashcards added}}'**
  String proposalsAdded(int count);

  /// Has an assistant propose cards from a note (D56).
  ///
  /// In en, this message translates to:
  /// **'Flashcards from this note'**
  String get proposalsFromNote;

  /// In a PDF's flashcards: has an assistant propose cards from the page shown (D56).
  ///
  /// In en, this message translates to:
  /// **'From this page'**
  String get proposalsFromPage;

  /// In a PDF's flashcards: has an assistant propose cards from the text selected (D56).
  ///
  /// In en, this message translates to:
  /// **'From the selection'**
  String get proposalsFromSelection;

  /// No description provided for @settingsSearchEngine.
  ///
  /// In en, this message translates to:
  /// **'Search engine'**
  String get settingsSearchEngine;

  /// No description provided for @searchEngineDevice.
  ///
  /// In en, this message translates to:
  /// **'The device\'s search'**
  String get searchEngineDevice;

  /// No description provided for @searchEngineCustom.
  ///
  /// In en, this message translates to:
  /// **'Your own address'**
  String get searchEngineCustom;

  /// No description provided for @searchEngineCustomHint.
  ///
  /// In en, this message translates to:
  /// **'https://example.org/search?q=%s'**
  String get searchEngineCustomHint;

  /// No description provided for @searchEngineCustomInvalid.
  ///
  /// In en, this message translates to:
  /// **'An http or https address with %s where the question goes.'**
  String get searchEngineCustomInvalid;

  /// No description provided for @searchEngineCustomSave.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get searchEngineCustomSave;

  /// No description provided for @studysetPartMaterial.
  ///
  /// In en, this message translates to:
  /// **'Material'**
  String get studysetPartMaterial;

  /// No description provided for @studysetPartProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get studysetPartProgress;

  /// No description provided for @studysetPartPlan.
  ///
  /// In en, this message translates to:
  /// **'Study plan'**
  String get studysetPartPlan;

  /// No description provided for @progressLearned.
  ///
  /// In en, this message translates to:
  /// **'Learned'**
  String get progressLearned;

  /// No description provided for @progressLearnedInfo.
  ///
  /// In en, this message translates to:
  /// **'Cards you will remember for three weeks or more.'**
  String get progressLearnedInfo;

  /// No description provided for @progressOfStudyset.
  ///
  /// In en, this message translates to:
  /// **'of this studyset'**
  String get progressOfStudyset;

  /// No description provided for @progressCardsLearned.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{learned} of 1 card} other{{learned} of {count} cards}}'**
  String progressCardsLearned(int learned, int count);

  /// No description provided for @progressToReview.
  ///
  /// In en, this message translates to:
  /// **'To review'**
  String get progressToReview;

  /// No description provided for @progressToReviewInfo.
  ///
  /// In en, this message translates to:
  /// **'Cards studied before that are due again today.'**
  String get progressToReviewInfo;

  /// No description provided for @progressDueToday.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{card due today} other{cards due today}}'**
  String progressDueToday(int count);

  /// No description provided for @progressExamTitle.
  ///
  /// In en, this message translates to:
  /// **'Preparing for an exam?'**
  String get progressExamTitle;

  /// No description provided for @progressExamHint.
  ///
  /// In en, this message translates to:
  /// **'Choose it and its date to see how ready you are.'**
  String get progressExamHint;

  /// No description provided for @progressExamChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose the exam'**
  String get progressExamChoose;

  /// No description provided for @progressStudyTime.
  ///
  /// In en, this message translates to:
  /// **'Study time'**
  String get progressStudyTime;

  /// No description provided for @progressStudyTimeInfo.
  ///
  /// In en, this message translates to:
  /// **'How long you studied this studyset\'s flashcards in the last seven days, each card counted for at most a minute.'**
  String get progressStudyTimeInfo;

  /// No description provided for @progressThisWeek.
  ///
  /// In en, this message translates to:
  /// **'this week'**
  String get progressThisWeek;

  /// No description provided for @progressMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String progressMinutes(int minutes);

  /// No description provided for @progressHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String progressHoursMinutes(int hours, int minutes);

  /// No description provided for @progressPathsInfo.
  ///
  /// In en, this message translates to:
  /// **'The steps of this studyset\'s learning paths, and its topics\', that you have done.'**
  String get progressPathsInfo;

  /// No description provided for @progressStepsDone.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{of 1 step done} other{of {total} steps done}}'**
  String progressStepsDone(int total);

  /// No description provided for @progressReading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get progressReading;

  /// No description provided for @progressReadingInfo.
  ///
  /// In en, this message translates to:
  /// **'The PDFs of this studyset and its topics not read to their last page yet. Tap one to read on.'**
  String get progressReadingInfo;

  /// No description provided for @progressPdfPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String progressPdfPage(int page, int count);

  /// No description provided for @progressPdfNotBegun.
  ///
  /// In en, this message translates to:
  /// **'Not begun yet'**
  String get progressPdfNotBegun;

  /// No description provided for @progressPdfsAllRead.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The PDF is read to its end.} other{All {count} PDFs are read to their end.}}'**
  String progressPdfsAllRead(int count);

  /// No description provided for @progressShowAllPdfs.
  ///
  /// In en, this message translates to:
  /// **'Show all {count}'**
  String progressShowAllPdfs(int count);

  /// No description provided for @progressShowFewerPdfs.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get progressShowFewerPdfs;

  /// No description provided for @planPathsDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{done} of 1 path finished} other{{done} of {count} paths finished}}'**
  String planPathsDone(int done, int count);

  /// No description provided for @planNoPaths.
  ///
  /// In en, this message translates to:
  /// **'No learning paths yet'**
  String get planNoPaths;

  /// No description provided for @planNextUp.
  ///
  /// In en, this message translates to:
  /// **'Next up'**
  String get planNextUp;

  /// No description provided for @planReview.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Study 1 flashcard} other{Study {count} flashcards}}'**
  String planReview(int count);

  /// No description provided for @planPractise.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Practise 1 scenario} other{Practise {count} scenarios}}'**
  String planPractise(int count);

  /// No description provided for @planStudyForExam.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Study 1 flashcard for {exam}} other{Study {count} flashcards for {exam}}}'**
  String planStudyForExam(int count, String exam);

  /// No description provided for @planContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue “{title}”'**
  String planContinue(String title);

  /// No description provided for @planStart.
  ///
  /// In en, this message translates to:
  /// **'Start “{title}”'**
  String planStart(String title);

  /// No description provided for @planStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {number} of {total}'**
  String planStepOf(int number, int total);

  /// No description provided for @planStepOfTitled.
  ///
  /// In en, this message translates to:
  /// **'Step {number} of {total}: {title}'**
  String planStepOfTitled(int number, int total, String title);

  /// No description provided for @planStepsDone.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{done} of 1 step} other{{done} of {total} steps}}'**
  String planStepsDone(int done, int total);

  /// No description provided for @planNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing due right now.'**
  String get planNothing;

  /// No description provided for @planLearningPaths.
  ///
  /// In en, this message translates to:
  /// **'Learning paths'**
  String get planLearningPaths;

  /// No description provided for @examPrepare.
  ///
  /// In en, this message translates to:
  /// **'Prepare for an exam'**
  String get examPrepare;

  /// No description provided for @examPrepareHint.
  ///
  /// In en, this message translates to:
  /// **'Choose what it covers and its date, and get a pace that gets you there.'**
  String get examPrepareHint;

  /// No description provided for @examChange.
  ///
  /// In en, this message translates to:
  /// **'Change the exam'**
  String get examChange;

  /// No description provided for @examDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Today, {date}} =1{Tomorrow, {date}} other{In {count} days, {date}}}'**
  String examDaysLeft(int count, String date);

  /// No description provided for @examPast.
  ///
  /// In en, this message translates to:
  /// **'It was on {date}'**
  String examPast(String date);

  /// No description provided for @examPlanGone.
  ///
  /// In en, this message translates to:
  /// **'This exam plan is gone'**
  String get examPlanGone;

  /// No description provided for @examCardsStarted.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{started} of 1 flashcard started} other{{started} of {total} flashcards started}}'**
  String examCardsStarted(int started, int total);

  /// No description provided for @examPagesRead.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{read} of 1 page read} other{{read} of {total} pages read}}'**
  String examPagesRead(int read, int total);

  /// No description provided for @examPaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Your pace'**
  String get examPaceTitle;

  /// No description provided for @examPaceNew.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new flashcard a day} other{{count} new flashcards a day}}'**
  String examPaceNew(int count);

  /// No description provided for @examPaceSteps.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 step a week} other{{count} steps a week}}'**
  String examPaceSteps(int count);

  /// No description provided for @examPacePages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page a day} other{{count} pages a day}}'**
  String examPacePages(int count);

  /// No description provided for @examPaceDone.
  ///
  /// In en, this message translates to:
  /// **'Everything new is learnt: review until the exam.'**
  String get examPaceDone;

  /// No description provided for @examStudy.
  ///
  /// In en, this message translates to:
  /// **'Study for the exam'**
  String get examStudy;

  /// No description provided for @examSheetHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose what the exam covers and when it is. Everything new is then spread so that it is learnt a week before the exam, or halfway there when it is closer, leaving the rest for reviews. Only you see the date.'**
  String get examSheetHelp;

  /// No description provided for @examDate.
  ///
  /// In en, this message translates to:
  /// **'Exam date'**
  String get examDate;

  /// No description provided for @examSheetPlans.
  ///
  /// In en, this message translates to:
  /// **'This studyset’s exam plans'**
  String get examSheetPlans;

  /// No description provided for @examSheetFromTags.
  ///
  /// In en, this message translates to:
  /// **'From the level tags'**
  String get examSheetFromTags;

  /// No description provided for @examSheetNoPlans.
  ///
  /// In en, this message translates to:
  /// **'No exam plans yet. Make one from this studyset’s topics and tags.'**
  String get examSheetNoPlans;

  /// No description provided for @examRemove.
  ///
  /// In en, this message translates to:
  /// **'Stop preparing'**
  String get examRemove;

  /// No description provided for @examPlanTopicCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 topic} other{{count} topics}}'**
  String examPlanTopicCount(int count);

  /// No description provided for @examPlanNew.
  ///
  /// In en, this message translates to:
  /// **'New exam plan'**
  String get examPlanNew;

  /// No description provided for @examPlanEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit exam plan'**
  String get examPlanEdit;

  /// No description provided for @examPlanHelp.
  ///
  /// In en, this message translates to:
  /// **'An exam plan names what an exam covers: whole topics, with their flashcards, learning paths and PDFs, and flashcards with certain tags. It is published with the studyset.'**
  String get examPlanHelp;

  /// No description provided for @examPlanName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get examPlanName;

  /// No description provided for @examPlanNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Final exam'**
  String get examPlanNameHint;

  /// No description provided for @examPlanTopics.
  ///
  /// In en, this message translates to:
  /// **'Topics it covers whole'**
  String get examPlanTopics;

  /// No description provided for @examPlanTags.
  ///
  /// In en, this message translates to:
  /// **'Flashcards with these tags'**
  String get examPlanTags;

  /// No description provided for @examPlanEmpty.
  ///
  /// In en, this message translates to:
  /// **'This studyset has no topics or tagged flashcards to choose from yet.'**
  String get examPlanEmpty;

  /// No description provided for @examPlanDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete plan'**
  String get examPlanDelete;

  /// No description provided for @jellyfinTitle.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin'**
  String get jellyfinTitle;

  /// No description provided for @jellyfinSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Watch shows and films and listen to music from your own Jellyfin server, and learn the words of their subtitles and lyrics. Signed in, a studyset\'s Add material offers From Jellyfin.'**
  String get jellyfinSubtitle;

  /// No description provided for @jellyfinPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your server\'s address and your sign-in stay on this device, and what you tie to a studyset follows you as ids, never titles. To find the words of a line, the app asks the instance about its text, which it answers and doesn\'t keep, unless Japanese\'s dictionaries are on this device (Settings): then it looks them up here. Words you add are tagged with where you met them, kept with your flashcards like any tag.'**
  String get jellyfinPrivacy;

  /// No description provided for @deviceDictionaryOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'Look words up on this device?'**
  String get deviceDictionaryOfferTitle;

  /// No description provided for @deviceDictionaryOfferBody.
  ///
  /// In en, this message translates to:
  /// **'Download Japanese\'s dictionaries once ({size}, more once set up) to cut lines into words here, as Jisho.org does. Their text then never leaves this device.'**
  String deviceDictionaryOfferBody(String size);

  /// No description provided for @deviceDictionaryOfferDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get deviceDictionaryOfferDownload;

  /// No description provided for @deviceDictionaryOfferLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get deviceDictionaryOfferLater;

  /// No description provided for @deviceDictionaryDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading: {received} of {total}'**
  String deviceDictionaryDownloading(String received, String total);

  /// No description provided for @deviceDictionaryPreparing.
  ///
  /// In en, this message translates to:
  /// **'Setting them up…'**
  String get deviceDictionaryPreparing;

  /// No description provided for @deviceDictionaryReady.
  ///
  /// In en, this message translates to:
  /// **'Words are now looked up on this device.'**
  String get deviceDictionaryReady;

  /// No description provided for @deviceDictionaryFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download the dictionaries. Try again in Settings.'**
  String get deviceDictionaryFailed;

  /// No description provided for @settingsDeviceDictionaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Dictionaries on this device'**
  String get settingsDeviceDictionaryTitle;

  /// No description provided for @settingsDeviceDictionaryAbout.
  ///
  /// In en, this message translates to:
  /// **'A language\'s dictionaries, downloaded to this device, look words up here, and the text never leaves it. Without them, the app asks the instance, which answers and keeps nothing. Japanese\'s are MeCab\'s, which cuts the lines of videos and songs into words as Jisho.org does, and JMdict, with each word\'s readings and meanings.'**
  String get settingsDeviceDictionaryAbout;

  /// No description provided for @settingsDeviceDictionaryHeld.
  ///
  /// In en, this message translates to:
  /// **'On this device: {size}'**
  String settingsDeviceDictionaryHeld(String size);

  /// No description provided for @settingsDeviceDictionaryGet.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get settingsDeviceDictionaryGet;

  /// No description provided for @settingsDeviceDictionaryRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get settingsDeviceDictionaryRemove;

  /// No description provided for @settingsDeviceDictionaryRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the {language} dictionaries?'**
  String settingsDeviceDictionaryRemoveTitle(String language);

  /// No description provided for @settingsDeviceDictionaryRemoveMessage.
  ///
  /// In en, this message translates to:
  /// **'They free {size} on this device. Words are then looked up by the instance until you download them again.'**
  String settingsDeviceDictionaryRemoveMessage(String size);

  /// No description provided for @settingsDeviceDictionaryFailed.
  ///
  /// In en, this message translates to:
  /// **'The download failed.'**
  String get settingsDeviceDictionaryFailed;

  /// No description provided for @jellyfinSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'{user} on {server}'**
  String jellyfinSignedInAs(String user, String server);

  /// No description provided for @jellyfinSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out of Jellyfin'**
  String get jellyfinSignOut;

  /// No description provided for @jellyfinSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of {server}?'**
  String jellyfinSignOutTitle(String server);

  /// No description provided for @jellyfinSignOutMessage.
  ///
  /// In en, this message translates to:
  /// **'Its videos, songs and books stay where they are; to reach them here again, you sign in again.'**
  String get jellyfinSignOutMessage;

  /// No description provided for @jellyfinSignOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get jellyfinSignOutConfirm;

  /// No description provided for @jellyfinAddress.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get jellyfinAddress;

  /// No description provided for @jellyfinAddressHint.
  ///
  /// In en, this message translates to:
  /// **'jellyfin.example.org'**
  String get jellyfinAddressHint;

  /// No description provided for @jellyfinFind.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get jellyfinFind;

  /// No description provided for @jellyfinUser.
  ///
  /// In en, this message translates to:
  /// **'User name'**
  String get jellyfinUser;

  /// No description provided for @jellyfinPublicUsers.
  ///
  /// In en, this message translates to:
  /// **'On this server'**
  String get jellyfinPublicUsers;

  /// No description provided for @jellyfinPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get jellyfinPassword;

  /// No description provided for @jellyfinPasswordNone.
  ///
  /// In en, this message translates to:
  /// **'Leave empty if the account has none'**
  String get jellyfinPasswordNone;

  /// No description provided for @jellyfinSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get jellyfinSignIn;

  /// No description provided for @jellyfinQuickConnect.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a code'**
  String get jellyfinQuickConnect;

  /// No description provided for @jellyfinQuickConnectCode.
  ///
  /// In en, this message translates to:
  /// **'Enter this code under Quick Connect in a Jellyfin app you\'re signed in to:'**
  String get jellyfinQuickConnectCode;

  /// No description provided for @jellyfinQuickConnectWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the code to be approved…'**
  String get jellyfinQuickConnectWaiting;

  /// No description provided for @jellyfinOtherServer.
  ///
  /// In en, this message translates to:
  /// **'Another server'**
  String get jellyfinOtherServer;

  /// No description provided for @jellyfinUnreachable.
  ///
  /// In en, this message translates to:
  /// **'No server answered at that address over HTTPS.'**
  String get jellyfinUnreachable;

  /// No description provided for @jellyfinNotEncrypted.
  ///
  /// In en, this message translates to:
  /// **'That address isn\'t encrypted, and your password would travel in the clear. Use the server\'s HTTPS address.'**
  String get jellyfinNotEncrypted;

  /// No description provided for @jellyfinNotJellyfin.
  ///
  /// In en, this message translates to:
  /// **'That address isn\'t a Jellyfin server.'**
  String get jellyfinNotJellyfin;

  /// No description provided for @jellyfinWrongCredentials.
  ///
  /// In en, this message translates to:
  /// **'The user name or password is wrong.'**
  String get jellyfinWrongCredentials;

  /// No description provided for @jellyfinSignedOut.
  ///
  /// In en, this message translates to:
  /// **'You were signed out of Jellyfin. Sign in again.'**
  String get jellyfinSignedOut;

  /// No description provided for @jellyfinFailed.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work on the Jellyfin server. Try again.'**
  String get jellyfinFailed;

  /// No description provided for @jellyfinDownloadForbidden.
  ///
  /// In en, this message translates to:
  /// **'Your Jellyfin account may not download files. Its administrator can allow it under Users › your account › Allow media downloading.'**
  String get jellyfinDownloadForbidden;

  /// No description provided for @studysetWatch.
  ///
  /// In en, this message translates to:
  /// **'From Jellyfin'**
  String get studysetWatch;

  /// No description provided for @jellyfinBrowseTitle.
  ///
  /// In en, this message translates to:
  /// **'Jellyfin'**
  String get jellyfinBrowseTitle;

  /// No description provided for @jellyfinTied.
  ///
  /// In en, this message translates to:
  /// **'Tied to this studyset'**
  String get jellyfinTied;

  /// No description provided for @jellyfinAll.
  ///
  /// In en, this message translates to:
  /// **'Everything'**
  String get jellyfinAll;

  /// No description provided for @jellyfinLibraries.
  ///
  /// In en, this message translates to:
  /// **'Libraries'**
  String get jellyfinLibraries;

  /// No description provided for @jellyfinSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search shows, films and music'**
  String get jellyfinSearchHint;

  /// No description provided for @jellyfinTie.
  ///
  /// In en, this message translates to:
  /// **'Tie to this studyset'**
  String get jellyfinTie;

  /// No description provided for @jellyfinUntie.
  ///
  /// In en, this message translates to:
  /// **'Untie from this studyset'**
  String get jellyfinUntie;

  /// No description provided for @jellyfinEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here'**
  String get jellyfinEmpty;

  /// No description provided for @jellyfinEpisode.
  ///
  /// In en, this message translates to:
  /// **'S{season} E{episode}'**
  String jellyfinEpisode(int season, int episode);

  /// No description provided for @jellyfinNoPlayer.
  ///
  /// In en, this message translates to:
  /// **'Videos can\'t play on this device.'**
  String get jellyfinNoPlayer;

  /// No description provided for @jellyfinNoPlayerLinux.
  ///
  /// In en, this message translates to:
  /// **'Videos can\'t play on this device: playing them needs libmpv (the package libmpv2).'**
  String get jellyfinNoPlayerLinux;

  /// No description provided for @watchNoSubtitles.
  ///
  /// In en, this message translates to:
  /// **'This video has no subtitles in the studyset\'s language as text, so there is nothing to look up.'**
  String get watchNoSubtitles;

  /// No description provided for @watchSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get watchSubtitles;

  /// No description provided for @watchTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get watchTranslation;

  /// No description provided for @watchAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get watchAudio;

  /// No description provided for @watchBack10.
  ///
  /// In en, this message translates to:
  /// **'10 seconds back'**
  String get watchBack10;

  /// No description provided for @watchForward10.
  ///
  /// In en, this message translates to:
  /// **'10 seconds on'**
  String get watchForward10;

  /// No description provided for @watchSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get watchSettings;

  /// No description provided for @watchShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get watchShortcuts;

  /// No description provided for @watchTrackForced.
  ///
  /// In en, this message translates to:
  /// **'forced'**
  String get watchTrackForced;

  /// No description provided for @watchTrackCaptions.
  ///
  /// In en, this message translates to:
  /// **'for the hard of hearing'**
  String get watchTrackCaptions;

  /// No description provided for @watchKeyPlayPause.
  ///
  /// In en, this message translates to:
  /// **'Play or pause'**
  String get watchKeyPlayPause;

  /// No description provided for @watchKeyFive.
  ///
  /// In en, this message translates to:
  /// **'5 seconds back or on'**
  String get watchKeyFive;

  /// No description provided for @watchKeyTen.
  ///
  /// In en, this message translates to:
  /// **'10 seconds back or on'**
  String get watchKeyTen;

  /// No description provided for @watchKeyLines.
  ///
  /// In en, this message translates to:
  /// **'Previous or next line'**
  String get watchKeyLines;

  /// No description provided for @watchKeyJump.
  ///
  /// In en, this message translates to:
  /// **'To 0 %, 10 %, … 90 % of the video'**
  String get watchKeyJump;

  /// No description provided for @watchKeyStartEnd.
  ///
  /// In en, this message translates to:
  /// **'To the start or the end'**
  String get watchKeyStartEnd;

  /// No description provided for @watchKeyClose.
  ///
  /// In en, this message translates to:
  /// **'Close the word or the settings'**
  String get watchKeyClose;

  /// No description provided for @watchKeyShortcuts.
  ///
  /// In en, this message translates to:
  /// **'These shortcuts'**
  String get watchKeyShortcuts;

  /// No description provided for @watchKeySpace.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get watchKeySpace;

  /// No description provided for @watchKeyShift.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get watchKeyShift;

  /// No description provided for @watchKeyHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get watchKeyHome;

  /// No description provided for @watchKeyEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get watchKeyEnd;

  /// No description provided for @watchProgressNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get watchProgressNew;

  /// No description provided for @watchProgressLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get watchProgressLearning;

  /// No description provided for @watchProgressDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get watchProgressDue;

  /// No description provided for @watchProgressLearned.
  ///
  /// In en, this message translates to:
  /// **'Learned · {days, plural, =0{again today} =1{again tomorrow} other{again in {days} days}}'**
  String watchProgressLearned(int days);

  /// No description provided for @watchLookUpOn.
  ///
  /// In en, this message translates to:
  /// **'Look up on {site}'**
  String watchLookUpOn(String site);

  /// No description provided for @watchWider.
  ///
  /// In en, this message translates to:
  /// **'Longer words here'**
  String get watchWider;

  /// No description provided for @watchWordsTitleSong.
  ///
  /// In en, this message translates to:
  /// **'Words in this song'**
  String get watchWordsTitleSong;

  /// No description provided for @watchStudyWordsSong.
  ///
  /// In en, this message translates to:
  /// **'Study this song\'s words'**
  String get watchStudyWordsSong;

  /// No description provided for @watchNoLyrics.
  ///
  /// In en, this message translates to:
  /// **'This song has no lyrics, so there is nothing to look up.'**
  String get watchNoLyrics;

  /// No description provided for @jellyfinNoLyrics.
  ///
  /// In en, this message translates to:
  /// **'No lyrics'**
  String get jellyfinNoLyrics;

  /// No description provided for @watchStudy.
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get watchStudy;

  /// No description provided for @watchStudyWords.
  ///
  /// In en, this message translates to:
  /// **'Study this video\'s words'**
  String get watchStudyWords;

  /// No description provided for @watchAddListed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 word} other{Add {count} words}}'**
  String watchAddListed(int count);

  /// No description provided for @watchAddListedHint.
  ///
  /// In en, this message translates to:
  /// **'Adds the words listed to the studyset, tagged with where they were met, to study them'**
  String get watchAddListedHint;

  /// No description provided for @watchAddNothing.
  ///
  /// In en, this message translates to:
  /// **'No new words listed: change the filter'**
  String get watchAddNothing;

  /// No description provided for @watchAddNew.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add the 1 new word listed} other{Add the {count} new words listed}}'**
  String watchAddNew(int count);

  /// No description provided for @watchAddedWords.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No words added} =1{1 word added} other{{count} words added}}'**
  String watchAddedWords(int count);

  /// No description provided for @watchStudyScheduled.
  ///
  /// In en, this message translates to:
  /// **'Study, on their schedules'**
  String get watchStudyScheduled;

  /// No description provided for @watchStudyCram.
  ///
  /// In en, this message translates to:
  /// **'Cram, each once'**
  String get watchStudyCram;

  /// No description provided for @watchFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter the words'**
  String get watchFilter;

  /// No description provided for @watchFilterFresh.
  ///
  /// In en, this message translates to:
  /// **'New words'**
  String get watchFilterFresh;

  /// No description provided for @watchFilterHeld.
  ///
  /// In en, this message translates to:
  /// **'Words in the studyset'**
  String get watchFilterHeld;

  /// No description provided for @watchFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All words'**
  String get watchFilterAll;

  /// Words a level list (JLPT, HSK, KRDict) leaves out.
  ///
  /// In en, this message translates to:
  /// **'No {levels} level'**
  String watchFilterNoLevel(String levels);

  /// No description provided for @watchFilterClass.
  ///
  /// In en, this message translates to:
  /// **'Word class'**
  String get watchFilterClass;

  /// No description provided for @watchFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'No words of this video match the filter.'**
  String get watchFilterEmpty;

  /// No description provided for @watchClassNoun.
  ///
  /// In en, this message translates to:
  /// **'Nouns'**
  String get watchClassNoun;

  /// No description provided for @watchClassVerb.
  ///
  /// In en, this message translates to:
  /// **'Verbs'**
  String get watchClassVerb;

  /// No description provided for @watchClassAdjective.
  ///
  /// In en, this message translates to:
  /// **'Adjectives'**
  String get watchClassAdjective;

  /// No description provided for @watchClassAdverb.
  ///
  /// In en, this message translates to:
  /// **'Adverbs'**
  String get watchClassAdverb;

  /// No description provided for @watchClassExpression.
  ///
  /// In en, this message translates to:
  /// **'Expressions'**
  String get watchClassExpression;

  /// No description provided for @watchClassOther.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get watchClassOther;

  /// No description provided for @watchNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get watchNone;

  /// No description provided for @watchPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get watchPlay;

  /// No description provided for @watchPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get watchPause;

  /// No description provided for @watchPreviousLine.
  ///
  /// In en, this message translates to:
  /// **'Previous line'**
  String get watchPreviousLine;

  /// No description provided for @watchNextLine.
  ///
  /// In en, this message translates to:
  /// **'Next line'**
  String get watchNextLine;

  /// No description provided for @watchPauseAtLineEnd.
  ///
  /// In en, this message translates to:
  /// **'Pause after each line'**
  String get watchPauseAtLineEnd;

  /// No description provided for @watchWordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Words in this video'**
  String get watchWordsTitle;

  /// No description provided for @watchWordsFinding.
  ///
  /// In en, this message translates to:
  /// **'Finding the words…'**
  String get watchWordsFinding;

  /// No description provided for @watchWordCount.
  ///
  /// In en, this message translates to:
  /// **'{count}×'**
  String watchWordCount(int count);

  /// No description provided for @watchAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get watchAdd;

  /// No description provided for @watchAdded.
  ///
  /// In en, this message translates to:
  /// **'{word} added'**
  String watchAdded(String word);

  /// No description provided for @watchAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add {word}. Try again.'**
  String watchAddFailed(String word);

  /// No description provided for @watchStretchNone.
  ///
  /// In en, this message translates to:
  /// **'{text} isn\'t in the dictionary as one word.'**
  String watchStretchNone(String text);

  /// No description provided for @watchStretchFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t look it up. Choose it again to try once more.'**
  String get watchStretchFailed;

  /// No description provided for @watchStretchSearch.
  ///
  /// In en, this message translates to:
  /// **'Search {site} for it'**
  String watchStretchSearch(String site);

  /// No description provided for @watchTapAWord.
  ///
  /// In en, this message translates to:
  /// **'Tap a word of the subtitles to look it up, or drag across characters to look up any part of a line (on a touch screen, hold first).'**
  String get watchTapAWord;

  /// No description provided for @watchFormOf.
  ///
  /// In en, this message translates to:
  /// **'A form of {word}'**
  String watchFormOf(String word);

  /// The Watch screen in a browser, when the video's format can't play there (Halkyon's ADR 0046, D6).
  ///
  /// In en, this message translates to:
  /// **'Browsers play videos stored as MP4 or WebM, in H.264, VP9 or AV1; this one is {format}. Watch it in the app on a device.'**
  String watchFailedInBrowserAs(String format);

  /// No description provided for @watchFailedInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Browsers play videos stored as MP4 or WebM, in H.264, VP9 or AV1, and this one isn\'t. Watch it in the app on a device.'**
  String get watchFailedInBrowser;

  /// A video's container and codec, as Jellyfin names them.
  ///
  /// In en, this message translates to:
  /// **'{container} with {codec}'**
  String videoFormatWith(String container, String codec);

  /// No description provided for @watchFailed.
  ///
  /// In en, this message translates to:
  /// **'The video couldn\'t be played.'**
  String get watchFailed;

  /// No description provided for @publishPrivateRefused.
  ///
  /// In en, this message translates to:
  /// **'It\'s private: only your devices can read it. Make it non-private first, in its menu.'**
  String get publishPrivateRefused;

  /// No description provided for @publishTagNames.
  ///
  /// In en, this message translates to:
  /// **'Its tags couldn\'t all be named. Sync, then try again.'**
  String get publishTagNames;

  /// No description provided for @publishTagNamesChanged.
  ///
  /// In en, this message translates to:
  /// **'The tags that would go with it changed since they were shown. Look at them again, then publish.'**
  String get publishTagNamesChanged;

  /// No description provided for @studysetMenuMakePrivate.
  ///
  /// In en, this message translates to:
  /// **'Make private'**
  String get studysetMenuMakePrivate;

  /// No description provided for @studysetMenuMakeReadable.
  ///
  /// In en, this message translates to:
  /// **'Make non-private'**
  String get studysetMenuMakeReadable;

  /// No description provided for @studysetPrivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Make “{title}” private?'**
  String studysetPrivateTitle(String title);

  /// No description provided for @studysetPrivateBody.
  ///
  /// In en, this message translates to:
  /// **'Everything in it is end-to-end encrypted on your devices: the instance can\'t read it or publish it, and an assistant gets only what you agree to send it. Copies in the instance\'s backups stay readable until those expire.'**
  String get studysetPrivateBody;

  /// No description provided for @studysetReadableTitle.
  ///
  /// In en, this message translates to:
  /// **'Make “{title}” non-private?'**
  String studysetReadableTitle(String title);

  /// No description provided for @studysetReadableBody.
  ///
  /// In en, this message translates to:
  /// **'Everything in it is decrypted and synced again, so the instance can read it: you can publish it.'**
  String get studysetReadableBody;

  /// No description provided for @studysetPrivateNoKeys.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your password on this device to make studysets private.'**
  String get studysetPrivateNoKeys;

  /// No description provided for @studysetPrivateSomeLocked.
  ///
  /// In en, this message translates to:
  /// **'Some of it couldn\'t be opened on this device and stayed as it was.'**
  String get studysetPrivateSomeLocked;

  /// No description provided for @publishTagsSent.
  ///
  /// In en, this message translates to:
  /// **'The names of the tags that go with it, which the instance learns: {names}'**
  String publishTagsSent(String names);

  /// No description provided for @publishTagsSentNone.
  ///
  /// In en, this message translates to:
  /// **'No tags go with it.'**
  String get publishTagsSentNone;

  /// No description provided for @privacyAdoptTitle.
  ///
  /// In en, this message translates to:
  /// **'Take in edits nobody signed?'**
  String get privacyAdoptTitle;

  /// No description provided for @privacyAdoptTake.
  ///
  /// In en, this message translates to:
  /// **'Take them in'**
  String get privacyAdoptTake;

  /// No description provided for @privacyAdoptLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave them locked'**
  String get privacyAdoptLeave;

  /// No description provided for @privacyAdoptListBody.
  ///
  /// In en, this message translates to:
  /// **'While it was made private, these were written without your keys: by a device that didn\'t have them, or by the instance. Taken in, exactly these are sealed as yours; left, they stay locked.'**
  String get privacyAdoptListBody;

  /// No description provided for @privacyEditCard.
  ///
  /// In en, this message translates to:
  /// **'Flashcard'**
  String get privacyEditCard;

  /// No description provided for @privacyEditNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get privacyEditNote;

  /// No description provided for @privacyEditPath.
  ///
  /// In en, this message translates to:
  /// **'Learning path'**
  String get privacyEditPath;

  /// No description provided for @privacyEditStep.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get privacyEditStep;

  /// No description provided for @privacyEditPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get privacyEditPdf;

  /// No description provided for @privacyEditStudyset.
  ///
  /// In en, this message translates to:
  /// **'Studyset'**
  String get privacyEditStudyset;

  /// No description provided for @privacyEditAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get privacyEditAnswer;

  /// No description provided for @privacyEditPractice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get privacyEditPractice;

  /// No description provided for @privacyEditNoText.
  ///
  /// In en, this message translates to:
  /// **'(no text)'**
  String get privacyEditNoText;

  /// No description provided for @studysetLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get studysetLockedTitle;

  /// No description provided for @studysetLockedBody.
  ///
  /// In en, this message translates to:
  /// **'This studyset is private, and its key doesn\'t open on this device: it was encrypted with keys your account no longer has. It can only be deleted.'**
  String get studysetLockedBody;

  /// No description provided for @studysetVisibilityPartly.
  ///
  /// In en, this message translates to:
  /// **'Private, partly readable'**
  String get studysetVisibilityPartly;

  /// No description provided for @studysetPrivacyPartlyBody.
  ///
  /// In en, this message translates to:
  /// **'Some of it is still readable by the instance: what a device wrote before it heard, or files not moved yet. It is sealed as soon as a device with your keys can, or now with Finish.'**
  String get studysetPrivacyPartlyBody;

  /// No description provided for @studysetPrivacyFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get studysetPrivacyFinish;

  /// No description provided for @studysetLockedNoKeysBody.
  ///
  /// In en, this message translates to:
  /// **'This studyset is private, and its key isn\'t on this device. Sign in with your password on this device to open it.'**
  String get studysetLockedNoKeysBody;

  /// No description provided for @cardMovePrivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Make “{title}” private?'**
  String cardMovePrivateTitle(String title);

  /// No description provided for @cardMovePrivateBody.
  ///
  /// In en, this message translates to:
  /// **'These flashcards are private. “{title}” is readable by the instance, so they can only move there once it is private too.'**
  String cardMovePrivateBody(String title);

  /// No description provided for @cardMovePrivateAction.
  ///
  /// In en, this message translates to:
  /// **'Make private and move'**
  String get cardMovePrivateAction;

  /// No description provided for @privacyKeysMissing.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your password on this device: what you add or change here would be private.'**
  String get privacyKeysMissing;

  /// No description provided for @exportReadableNote.
  ///
  /// In en, this message translates to:
  /// **'The archive isn\'t encrypted: whoever has the file can read it.'**
  String get exportReadableNote;

  /// No description provided for @studysetVisibilityReadable.
  ///
  /// In en, this message translates to:
  /// **'Not private, not published'**
  String get studysetVisibilityReadable;

  /// No description provided for @studysetShareReadable.
  ///
  /// In en, this message translates to:
  /// **'Share: not private'**
  String get studysetShareReadable;

  /// No description provided for @studysetPrivacyPrivateTitle.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is private'**
  String studysetPrivacyPrivateTitle(String title);

  /// No description provided for @studysetPrivacyPrivateBody.
  ///
  /// In en, this message translates to:
  /// **'Everything in it is end-to-end encrypted: only your devices can read it. The instance can\'t publish it, and an assistant gets only what you agree to send it. Making it non-private decrypts it and syncs it again, so the instance can read it.'**
  String get studysetPrivacyPrivateBody;

  /// No description provided for @studysetPrivacyReadableTitle.
  ///
  /// In en, this message translates to:
  /// **'“{title}” isn\'t private'**
  String studysetPrivacyReadableTitle(String title);

  /// No description provided for @studysetPrivacyReadableBody.
  ///
  /// In en, this message translates to:
  /// **'The instance can read it: you can publish it. Making it private encrypts it end to end on your devices; copies in the instance\'s backups stay readable until those expire.'**
  String get studysetPrivacyReadableBody;

  /// No description provided for @studysetPrivacyTopic.
  ///
  /// In en, this message translates to:
  /// **'Its privacy is that of the studyset it\'s in.'**
  String get studysetPrivacyTopic;

  /// No description provided for @studysetPrivacyPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish…'**
  String get studysetPrivacyPublish;

  /// Heading in a top-level studyset's Edit sheet above its privacy switch (ADR 0019).
  ///
  /// In en, this message translates to:
  /// **'Visibility'**
  String get studysetSheetVisibility;

  /// The switch making a top-level studyset private (end-to-end encrypted) in its Edit sheet.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get studysetSheetPrivate;

  /// Title of the sheet + opens below the assistant's field, as Claude's "Add to session".
  ///
  /// In en, this message translates to:
  /// **'Add to your question'**
  String get assistantAddTitle;

  /// Tile in +'s sheet: takes a photo with the camera's own app.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get assistantAddCamera;

  /// Tile in +'s sheet: picks photos from the device.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get assistantAddPhotos;

  /// Tile in +'s sheet: picks files (PDFs, texts, images).
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get assistantAddFiles;

  /// An import's or export's progress: the step it is in, of all, and its name (decided 9 Nov 2026).
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {steps}: {name}'**
  String workStep(int step, int steps, String name);

  /// An import's or export's progress: how many of the step's items are done, the numbers formatted.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String workCount(String done, String total);

  /// An import's, export's or share's progress: how many of the step's studysets are done.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total, plural, =1{{total} studyset} other{{total} studysets}}'**
  String workCountStudysets(int done, int total);

  /// An import's, export's or share's progress: how many of the step's flashcards are done.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total, plural, =1{{total} flashcard} other{{total} flashcards}}'**
  String workCountFlashcards(int done, int total);

  /// An import's, export's or share's progress: how many of the step's notes are done.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total, plural, =1{{total} note} other{{total} notes}}'**
  String workCountNotes(int done, int total);

  /// An import's, export's or share's progress: how many of the step's learning paths are done.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total, plural, =1{{total} learning path} other{{total} learning paths}}'**
  String workCountPaths(int done, int total);

  /// An import's, export's or share's progress: how many of the step's steps are done.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total, plural, =1{{total} step} other{{total} steps}}'**
  String workCountSteps(int done, int total);

  /// An import's, export's or share's progress: how many of the step's PDFs are done.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total, plural, =1{{total} PDF} other{{total} PDFs}}'**
  String workCountPdfs(int done, int total);

  /// An import's, export's or share's progress: how many of the step's files are done.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total, plural, =1{{total} file} other{{total} files}}'**
  String workCountFiles(int done, int total);

  /// An import's, export's or share's progress: how many of the step's reviews are done.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total, plural, =1{{total} review} other{{total} reviews}}'**
  String workCountReviews(int done, int total);

  /// An import's, export's or share's progress: how many of the step's answers are done.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total, plural, =1{{total} answer} other{{total} answers}}'**
  String workCountAnswers(int done, int total);

  /// An import's, export's or share's progress: how many of the step's pages read are done.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total, plural, =1{{total} page read} other{{total} pages read}}'**
  String workCountReadings(int done, int total);

  /// An import's or export's progress: how much of all of it is done.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String workPercent(int percent);

  /// Stops an import or an export under way; an import's Abort deletes what it made.
  ///
  /// In en, this message translates to:
  /// **'Abort'**
  String get workAbort;

  /// An import or export stopping after Abort, an import deleting what it made.
  ///
  /// In en, this message translates to:
  /// **'Aborting…'**
  String get workAborting;

  /// An import's step: the files its content names.
  ///
  /// In en, this message translates to:
  /// **'Copying files'**
  String get workStageFiles;

  /// An archive import's step: its content.
  ///
  /// In en, this message translates to:
  /// **'Writing studysets, flashcards and notes'**
  String get workStageContent;

  /// An archive import's step: reviews, answers and pages read.
  ///
  /// In en, this message translates to:
  /// **'Bringing over your progress'**
  String get workStageProgress;

  /// An Anki import's step: its notes as flashcards.
  ///
  /// In en, this message translates to:
  /// **'Writing flashcards'**
  String get workStageCards;

  /// An Anki import's step: the flashcards' tags.
  ///
  /// In en, this message translates to:
  /// **'Tagging'**
  String get workStageTags;

  /// An Anki import's step: its reviews.
  ///
  /// In en, this message translates to:
  /// **'Bringing over the review history'**
  String get workStageReviews;

  /// An export's step: the studysets and what is in them.
  ///
  /// In en, this message translates to:
  /// **'Reading the content'**
  String get workStageReading;

  /// An export's step: the files its content names.
  ///
  /// In en, this message translates to:
  /// **'Gathering files'**
  String get workStageGathering;

  /// An export's step: the zip file made.
  ///
  /// In en, this message translates to:
  /// **'Packing'**
  String get workStagePacking;

  /// Snack bar after an import's Abort, which deleted what it had made.
  ///
  /// In en, this message translates to:
  /// **'Import aborted: nothing of it was kept.'**
  String get importAborted;

  /// Snack bar after an export's Abort.
  ///
  /// In en, this message translates to:
  /// **'Export aborted.'**
  String get exportAborted;

  /// The sheet showing an export's progress.
  ///
  /// In en, this message translates to:
  /// **'Exporting'**
  String get exportProgressTitle;

  /// The group of subjects "Sciences and health" in the subject picker.
  ///
  /// In en, this message translates to:
  /// **'Sciences and health'**
  String get subjectGroupSciences;

  /// The group of subjects "Mathematics and computing" in the subject picker.
  ///
  /// In en, this message translates to:
  /// **'Mathematics and computing'**
  String get subjectGroupComputing;

  /// The group of subjects "Society" in the subject picker.
  ///
  /// In en, this message translates to:
  /// **'Society'**
  String get subjectGroupSociety;

  /// The group of subjects "Languages and arts" in the subject picker.
  ///
  /// In en, this message translates to:
  /// **'Languages and arts'**
  String get subjectGroupArts;

  /// The group of subjects "Everyday" in the subject picker.
  ///
  /// In en, this message translates to:
  /// **'Everyday'**
  String get subjectGroupEveryday;

  /// The group of subjects "Other" in the subject picker.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get subjectGroupOther;

  /// The subject "Biology" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Biology'**
  String get subjectBiology;

  /// The subject "Chemistry" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Chemistry'**
  String get subjectChemistry;

  /// The subject "Physics" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Physics'**
  String get subjectPhysics;

  /// The subject "Astronomy" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Astronomy'**
  String get subjectAstronomy;

  /// The subject "Earth sciences" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Earth sciences'**
  String get subjectEarthSciences;

  /// The subject "Environmental science" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Environmental science'**
  String get subjectEnvironmentalScience;

  /// The subject "Medicine" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Medicine'**
  String get subjectMedicine;

  /// The subject "Nursing" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Nursing'**
  String get subjectNursing;

  /// The subject "Pharmacy" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy'**
  String get subjectPharmacy;

  /// The subject "Nutrition" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get subjectNutrition;

  /// The subject "Psychology" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Psychology'**
  String get subjectPsychology;

  /// The subject "Sports science" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Sports science'**
  String get subjectSportsScience;

  /// The subject "Mathematics" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Mathematics'**
  String get subjectMathematics;

  /// The subject "Statistics" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get subjectStatistics;

  /// The subject "Computer science" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Computer science'**
  String get subjectComputerScience;

  /// The subject "Software engineering" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Software engineering'**
  String get subjectSoftwareEngineering;

  /// The subject "Data science and AI" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Data science and AI'**
  String get subjectDataScienceAi;

  /// The subject "IT and operations" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'IT and operations'**
  String get subjectItOperations;

  /// The subject "Security and privacy" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Security and privacy'**
  String get subjectSecurityPrivacy;

  /// The subject "Engineering" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Engineering'**
  String get subjectEngineering;

  /// The subject "Architecture" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Architecture'**
  String get subjectArchitecture;

  /// The subject "History" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get subjectHistory;

  /// The subject "Geography" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Geography'**
  String get subjectGeography;

  /// The subject "Politics" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Politics'**
  String get subjectPolitics;

  /// The subject "Law" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Law'**
  String get subjectLaw;

  /// The subject "Economics" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Economics'**
  String get subjectEconomics;

  /// The subject "Business" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get subjectBusiness;

  /// The subject "Marketing" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Marketing'**
  String get subjectMarketing;

  /// The subject "Accounting and finance" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Accounting and finance'**
  String get subjectAccountingFinance;

  /// The subject "Sociology" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Sociology'**
  String get subjectSociology;

  /// The subject "Anthropology" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Anthropology'**
  String get subjectAnthropology;

  /// The subject "Education" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get subjectEducation;

  /// The subject "Media studies" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Media studies'**
  String get subjectMediaStudies;

  /// The subject "Philosophy" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Philosophy'**
  String get subjectPhilosophy;

  /// The subject "Religious studies" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Religious studies'**
  String get subjectReligiousStudies;

  /// The subject "Languages" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get subjectLanguages;

  /// The subject "Literature" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Literature'**
  String get subjectLiterature;

  /// The subject "Linguistics" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Linguistics'**
  String get subjectLinguistics;

  /// The subject "Art and design" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Art and design'**
  String get subjectArtDesign;

  /// The subject "Music" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get subjectMusic;

  /// The subject "Theatre and film" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Theatre and film'**
  String get subjectTheatreFilm;

  /// The subject "Cooking and hospitality" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Cooking and hospitality'**
  String get subjectCookingHospitality;

  /// The subject "Driving and licences" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Driving and licences'**
  String get subjectDrivingLicences;

  /// The subject "Other / not sure" a studyset is filed under.
  ///
  /// In en, this message translates to:
  /// **'Other / not sure'**
  String get subjectOther;

  /// The label of the subject field in the studyset sheet.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get studysetSheetSubject;

  /// The subject field before one is chosen.
  ///
  /// In en, this message translates to:
  /// **'Choose a subject'**
  String get studysetSheetSubjectNone;

  /// The title of the sheet picking a studyset's subject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get subjectPickerTitle;

  /// The library's dropdown beside the subjects': every studyset, the person's and those saved.
  ///
  /// In en, this message translates to:
  /// **'All sets'**
  String get librarySetsAll;

  /// The library's dropdown: what the person made, shared or not.
  ///
  /// In en, this message translates to:
  /// **'By you'**
  String get librarySetsYours;

  /// The library's dropdown: copies from Explore and studysets others shared with the person.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get librarySetsSaved;

  /// Tooltip of the library's dropdown of whose studysets show.
  ///
  /// In en, this message translates to:
  /// **'Whose studysets show'**
  String get librarySetsTooltip;

  /// Your sets while it holds none.
  ///
  /// In en, this message translates to:
  /// **'Studysets you create show here.'**
  String get libraryYoursEmpty;

  /// Saved sets while it holds none.
  ///
  /// In en, this message translates to:
  /// **'Studysets copied from Explore and those others share with you show here.'**
  String get librarySavedEmpty;

  /// Tooltip of the Library's dropdown of what it lists
  ///
  /// In en, this message translates to:
  /// **'Show studysets, courses or both'**
  String get libraryKindTooltip;

  /// The Library's dropdown of what it lists: studysets and courses
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get libraryKindAll;

  /// The Library's dropdown of what it lists: studysets alone
  ///
  /// In en, this message translates to:
  /// **'Studysets'**
  String get libraryKindStudysets;

  /// The Library's dropdown of what it lists: courses alone, studysets in an order (ADR 0079)
  ///
  /// In en, this message translates to:
  /// **'Courses'**
  String get libraryKindCourses;

  /// The Library showing courses alone, while there are none
  ///
  /// In en, this message translates to:
  /// **'Courses you create show here.'**
  String get libraryCoursesYoursEmpty;

  /// The Library showing the courses others shared, while there are none
  ///
  /// In en, this message translates to:
  /// **'Courses others share with you show here.'**
  String get libraryCoursesSavedEmpty;

  /// The Library showing courses alone, when a search finds none
  ///
  /// In en, this message translates to:
  /// **'No courses match your search'**
  String get libraryCoursesNoMatches;

  /// Said once a course went into the archive, with Undo
  ///
  /// In en, this message translates to:
  /// **'Course archived'**
  String get courseArchived;

  /// Said once a course came out of the archive, with Undo
  ///
  /// In en, this message translates to:
  /// **'Course unarchived'**
  String get courseUnarchived;

  /// The library's subject dropdown while it shows every subject.
  ///
  /// In en, this message translates to:
  /// **'All subjects'**
  String get libraryAllSubjects;

  /// The tooltip of the library's subject dropdown.
  ///
  /// In en, this message translates to:
  /// **'Show one subject'**
  String get librarySubjectTooltip;

  /// The heading over the favourite studysets (starred before 16 Nov 2026): in the open sidebar, on Home, and the library's shelf of them, and Home's widget's name while arranging it.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get favouritesTitle;

  /// Home's Favourites widget while the dashboard is arranged and there are none.
  ///
  /// In en, this message translates to:
  /// **'The studysets you add to your favourites'**
  String get homeFavouritesPlaceholder;

  /// Under a favourite topic's title on Home: the studyset it sits in.
  ///
  /// In en, this message translates to:
  /// **'in {studyset}'**
  String homeFavouriteIn(String studyset);

  /// No description provided for @favouritesRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed from favourites'**
  String get favouritesRemoved;

  /// In the menu of a favourite's row in the open sidebar (right click or long press): opens the studyset.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get favouritesOpen;

  /// Settings, in the card of how the app looks, from medium windows on: whether the closed navigation rail lists the favourite studysets below its tabs (the developer's, 19 Dec 2026).
  ///
  /// In en, this message translates to:
  /// **'Favourites on the rail'**
  String get settingsFavouritesOnRail;

  /// Below the switch Favourites on the rail.
  ///
  /// In en, this message translates to:
  /// **'List your favourite studysets below the tabs while the sidebar is closed.'**
  String get settingsFavouritesOnRailDetail;

  /// The library's heading over the studysets studied or changed in the last 7 days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get libraryShelfLastWeek;

  /// The library's heading over the studysets studied or changed in the last 30 days, before the last 7.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get libraryShelfLastMonth;

  /// The library's heading over the studysets studied or changed longer ago.
  ///
  /// In en, this message translates to:
  /// **'Older'**
  String get libraryShelfOlder;

  /// The part of the split beside a studyset's material showing its description, as Tomorrow University names it.
  ///
  /// In en, this message translates to:
  /// **'Introduction'**
  String get studysetSideIntroduction;

  /// The hints sheet's button copying the hint shown, its text without the readings over it.
  ///
  /// In en, this message translates to:
  /// **'Copy hint'**
  String get cardHintCopy;

  /// Said once the hints sheet copied a hint.
  ///
  /// In en, this message translates to:
  /// **'Hint copied.'**
  String get cardHintCopied;

  /// The hints sheet's toggle (a tooltip) showing the readings over Japanese sentences.
  ///
  /// In en, this message translates to:
  /// **'Furigana'**
  String get cardHintsFurigana;

  /// The hints sheet's toggle (a tooltip) showing the pinyin over Chinese sentences.
  ///
  /// In en, this message translates to:
  /// **'Pinyin'**
  String get cardHintsPinyin;

  /// The hints sheet's toggle (a tooltip) showing the zhuyin over Chinese sentences.
  ///
  /// In en, this message translates to:
  /// **'Zhuyin'**
  String get cardHintsZhuyin;

  /// The hints sheet's toggle (a tooltip) showing the Hangul readings over Korean Hanja.
  ///
  /// In en, this message translates to:
  /// **'Hangul readings'**
  String get cardHintsHangul;

  /// The hints sheet's toggle (a tooltip) showing the text above its sentences, where it is neither furigana nor pinyin.
  ///
  /// In en, this message translates to:
  /// **'Text above'**
  String get cardHintsReadings;

  /// Below a hint whose readings (from Tatoeba, made by MeCab or automatic pinyin) no one reviewed.
  ///
  /// In en, this message translates to:
  /// **'Some readings were made automatically and not reviewed.'**
  String get cardHintsReadingsUnreviewed;

  /// The Study settings' choice of how a learning path shows its steps.
  ///
  /// In en, this message translates to:
  /// **'Learning paths'**
  String get settingsPathView;

  /// Explains the two ways a learning path shows.
  ///
  /// In en, this message translates to:
  /// **'Steps shows one step at a time. Scroll shows a path on one page up to its next question, with its outline beside it.'**
  String get settingsPathViewHelp;

  /// A learning path shown one step at a time.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get pathViewSteps;

  /// A learning path shown on one page, scrolled through.
  ///
  /// In en, this message translates to:
  /// **'Scroll'**
  String get pathViewScroll;

  /// The list of a learning path's steps beside or over its page in the Scroll view.
  ///
  /// In en, this message translates to:
  /// **'Outline'**
  String get runnerOutline;

  /// Below the question a learning path's page stops at, in the Scroll view.
  ///
  /// In en, this message translates to:
  /// **'Answer the question above to go on.'**
  String get runnerScrollLocked;

  /// A file named .md or .markdown that couldn't be read as text.
  ///
  /// In en, this message translates to:
  /// **'This file isn\'t Markdown text in UTF-8.'**
  String get markdownNotText;

  /// A Markdown file over the server's limit for files.
  ///
  /// In en, this message translates to:
  /// **'This Markdown file is larger than {megabytes} MB.'**
  String markdownTooLarge(int megabytes);

  /// How much of a Markdown file is read, or where in it something is, in percent
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String markdownShare(int percent);

  /// Where in a Markdown file the cards or the note below are: a heading in the reader's panels
  ///
  /// In en, this message translates to:
  /// **'At {percent}%'**
  String markdownAt(int percent);

  /// Segment in a Markdown file's cards panel: the cards grouped by where in the file they are (as Page does for PDFs)
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get readerByPlace;

  /// Button in a Markdown file's cards panel: an assistant proposes flashcards from the part of the file in view
  ///
  /// In en, this message translates to:
  /// **'From this part'**
  String get proposalsFromPart;

  /// Below a card being written beside a Markdown file: where in the file it is tied to
  ///
  /// In en, this message translates to:
  /// **'Referenced place: {percent}%'**
  String readerReferencedShare(int percent);

  /// Button: ties the card to the place in the Markdown file in view
  ///
  /// In en, this message translates to:
  /// **'Use current ({percent}%)'**
  String readerUseCurrentShare(int percent);

  /// A studyset's Progress: how much of a Markdown file is read
  ///
  /// In en, this message translates to:
  /// **'{percent}% read'**
  String progressMarkdownShare(int percent);

  /// A Markdown file's reading deadline not started yet
  ///
  /// In en, this message translates to:
  /// **'Starts in {days, plural, =1{1 day} other{{days} days}} — {percent}%/day planned'**
  String markdownDeadlineUpcoming(int days, int percent);

  /// A Markdown file's reading deadline that passed
  ///
  /// In en, this message translates to:
  /// **'Deadline passed — {percent}% left'**
  String markdownDeadlinePassed(int percent);

  /// A Markdown file's reading deadline due today
  ///
  /// In en, this message translates to:
  /// **'Due today — {percent}% left'**
  String markdownDeadlineToday(int percent);

  /// A Markdown file's reading deadline on its way: how much to read a day
  ///
  /// In en, this message translates to:
  /// **'{percent}%/day to reach {target}% in {days, plural, =1{1 day} other{{days} days}}'**
  String markdownDeadlinePace(int percent, int target, int days);

  /// Help in the deadline sheet of a Markdown file
  ///
  /// In en, this message translates to:
  /// **'Read a share of the file by a day. Progress follows the furthest you scroll as you read.'**
  String get markdownDeadlineHelp;

  /// Field in the deadline sheet of a Markdown file: the share to reach, in percent
  ///
  /// In en, this message translates to:
  /// **'Reach (%)'**
  String get markdownDeadlineReach;

  /// A heading of a Markdown file offered as a deadline's target, with the share it ends at
  ///
  /// In en, this message translates to:
  /// **'{title}  ·  to {percent}%'**
  String markdownDeadlineChapterEntry(String title, int percent);

  /// Chip on a Markdown file's deadline: how far to read today
  ///
  /// In en, this message translates to:
  /// **'to {percent}% today'**
  String markdownToShareToday(int percent);

  /// A Markdown file's deadline: how far it is read of the share to reach, and when
  ///
  /// In en, this message translates to:
  /// **'{furthest}%/{target}% · {when}'**
  String markdownDeadlinesProgress(int furthest, int target, String when);

  /// Tooltip: shows a Markdown file as written, rather than formatted
  ///
  /// In en, this message translates to:
  /// **'Show the source text'**
  String get readerShowSource;

  /// Tooltip: shows a Markdown file formatted again, after its source text
  ///
  /// In en, this message translates to:
  /// **'Show it formatted'**
  String get readerShowFormatted;

  /// Below the Private switch of a studyset's sheet while it is being made private
  ///
  /// In en, this message translates to:
  /// **'Encrypting everything in it… This can take a minute; you can close this meanwhile.'**
  String get studysetSheetMakingPrivate;

  /// Below the Private switch of a studyset's sheet while it is being made readable by the instance
  ///
  /// In en, this message translates to:
  /// **'Making everything in it readable… This can take a minute; you can close this meanwhile.'**
  String get studysetSheetMakingReadable;

  /// The Publish sheet's button leading to the step confirming the notes and files that go
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get publishContinue;

  /// Leaves the Publish sheet's step confirming the material, back to its form
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get publishBack;

  /// Above the list of notes and files confirmed before publishing
  ///
  /// In en, this message translates to:
  /// **'Cards and learning paths always go. Tick the notes and files to publish with them; the rest stays yours alone.'**
  String get publishMaterialIntro;

  /// The step confirming the material, for a studyset without notes or files
  ///
  /// In en, this message translates to:
  /// **'It holds no notes or files: its cards and learning paths go.'**
  String get publishMaterialNone;

  /// Heading of the notes to tick before publishing, ticking or unticking all of them
  ///
  /// In en, this message translates to:
  /// **'Notes ({count})'**
  String publishMaterialNotes(int count);

  /// Heading of the PDFs to tick before publishing, ticking or unticking all of them
  ///
  /// In en, this message translates to:
  /// **'PDFs ({count})'**
  String publishMaterialPdfs(int count);

  /// Heading of the files other than PDFs (Markdown) to tick before publishing
  ///
  /// In en, this message translates to:
  /// **'Other files ({count})'**
  String publishMaterialFiles(int count);

  /// Heading of the web sources (a book or long text on a website, its title and address alone) to tick before publishing
  ///
  /// In en, this message translates to:
  /// **'Web sources ({count})'**
  String publishMaterialWeb(int count);

  /// Menu item on a note or file: ticks every note and file but this one
  ///
  /// In en, this message translates to:
  /// **'Everything but this'**
  String get publishMaterialAllBut;

  /// Menu item on a note or file: ticks only this one
  ///
  /// In en, this message translates to:
  /// **'Nothing but this'**
  String get publishMaterialOnlyThis;

  /// Tooltip of a note's or file's menu in the step confirming the material
  ///
  /// In en, this message translates to:
  /// **'Choose with this'**
  String get publishMaterialOptions;

  /// Below the material confirmed before publishing: how many go
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No notes or files go} =1{1 note or file goes} other{{count} notes and files go}}'**
  String publishMaterialCount(int count);

  /// The mark of a studyset shared with people, sealed for its members alone
  ///
  /// In en, this message translates to:
  /// **'Shared · private'**
  String get studysetVisibilityShared;

  /// Title of a studyset's Share sheet
  ///
  /// In en, this message translates to:
  /// **'Share {title}'**
  String shareTitle(String title);

  /// Heading of the Share sheet's section on people the studyset is shared with
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get sharePeople;

  /// Above the members, on a topic of a shared studyset
  ///
  /// In en, this message translates to:
  /// **'Part of {title}, which is shared with these people:'**
  String sharePartOf(String title);

  /// Explains sharing with people, before a studyset is shared
  ///
  /// In en, this message translates to:
  /// **'Study and write it together with others. They see it as you do, sealed for the people you invite alone.'**
  String get sharePeopleIntro;

  /// Button starting to share a studyset with people
  ///
  /// In en, this message translates to:
  /// **'Share with people'**
  String get shareWithPeople;

  /// Heading of the Share sheet's section on publishing
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get shareCommunity;

  /// Why a shared studyset can't be published
  ///
  /// In en, this message translates to:
  /// **'Not for studysets shared with people yet.'**
  String get shareCommunityNotShared;

  /// Snack bar after sharing a studyset was aborted
  ///
  /// In en, this message translates to:
  /// **'Sharing stopped. The studyset is as it was.'**
  String get shareAborted;

  /// Title of the sheet sharing a studyset with people
  ///
  /// In en, this message translates to:
  /// **'Share {title} with people'**
  String shareWithPeopleTitle(String title);

  /// Confirms sharing a studyset with people
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareWithPeopleConfirm;

  /// What sharing a studyset with people does, asked before it starts
  ///
  /// In en, this message translates to:
  /// **'It moves with everything in it, your progress too, into a space of its own that you own. Then invite people by their handle. Topics stay inside it, and it can\'t be published while it is shared.'**
  String get shareWithPeopleBody;

  /// Why a studyset can't be shared
  ///
  /// In en, this message translates to:
  /// **'Something in it is published, or was. Studysets with a publication can\'t be shared yet.'**
  String get shareRefusedPublished;

  /// Why a studyset can't be shared
  ///
  /// In en, this message translates to:
  /// **'This device doesn\'t hold your account\'s keys. Sign in with your password first.'**
  String get shareRefusedKeys;

  /// Why a studyset couldn't be shared
  ///
  /// In en, this message translates to:
  /// **'Your instance couldn\'t be reached. Try again once you\'re online.'**
  String get shareRefusedUnreached;

  /// Sharing a studyset failed for another reason
  ///
  /// In en, this message translates to:
  /// **'Sharing failed. The studyset is as it was.'**
  String get shareFailed;

  /// Stage of sharing a studyset
  ///
  /// In en, this message translates to:
  /// **'Making its space'**
  String get workStageSpace;

  /// Stage of sharing a studyset
  ///
  /// In en, this message translates to:
  /// **'Clearing the old copy'**
  String get workStageCleaning;

  /// What an Editor may do
  ///
  /// In en, this message translates to:
  /// **'Studies it and changes it with you.'**
  String get shareRoleEditorHint;

  /// What a Viewer may do
  ///
  /// In en, this message translates to:
  /// **'Studies it, but can\'t change it.'**
  String get shareRoleViewerHint;

  /// What leaving a shared studyset does
  ///
  /// In en, this message translates to:
  /// **'It goes from your library with your progress in it. Someone has to invite you again to come back.'**
  String get shareLeaveBody;

  /// What deleting a shared studyset does
  ///
  /// In en, this message translates to:
  /// **'It goes for good, with everything in it and everyone\'s progress, from every member\'s library. This can\'t be undone.'**
  String get shareDeleteBody;

  /// The instance keeps no shared spaces
  ///
  /// In en, this message translates to:
  /// **'Your instance doesn\'t share studysets.'**
  String get shareRefusedUnavailable;

  /// Line on a shared studyset where the person is a Viewer
  ///
  /// In en, this message translates to:
  /// **'You can view and study this, not change it.'**
  String get studysetViewOnly;

  /// A write in a studyset shared with the person as a Viewer was refused
  ///
  /// In en, this message translates to:
  /// **'You can only view this studyset.'**
  String get studysetViewOnlyRefused;

  /// The Library's menu entry joining a studyset shared by link or invitation
  ///
  /// In en, this message translates to:
  /// **'Join with a link'**
  String get libraryJoin;

  /// What a join link offers
  ///
  /// In en, this message translates to:
  /// **'{inviter} wants to share a studyset with you'**
  String joinInvites(String inviter);

  /// What joining as a Viewer gives
  ///
  /// In en, this message translates to:
  /// **'You can view and study it.'**
  String get joinAsViewer;

  /// What joining as an Editor gives
  ///
  /// In en, this message translates to:
  /// **'You can view, study and change it.'**
  String get joinAsEditor;

  /// Once joined
  ///
  /// In en, this message translates to:
  /// **'You joined. The studyset arrives in your Library with the next sync.'**
  String get joinDone;

  /// An Inbox invitation for the person's agent, which they answer
  ///
  /// In en, this message translates to:
  /// **'{inviter} wants to share a studyset with your agent @{agent}'**
  String inboxInvitesAgent(String inviter, String agent);

  /// The title of a studyset shared with the person that hasn't synced yet
  ///
  /// In en, this message translates to:
  /// **'A studyset on its way'**
  String get inboxSharedArriving;

  /// Mark on a library card of a studyset someone shared with the person, until opened
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get studysetNew;

  /// What a suggestion within a shared studyset proposes: a new flashcard
  ///
  /// In en, this message translates to:
  /// **'A new flashcard'**
  String get feedbackOnNewCard;

  /// What a suggestion within a shared studyset proposes: a new note
  ///
  /// In en, this message translates to:
  /// **'A new note'**
  String get feedbackOnNewNote;

  /// Marks a reply in a shared studyset by someone who decides on suggestions
  ///
  /// In en, this message translates to:
  /// **'Owner or editor'**
  String get feedbackDecider;

  /// A Viewer's button: change a card or note as a suggestion to the studyset's owner and editors
  ///
  /// In en, this message translates to:
  /// **'Suggest a change'**
  String get suggestInSpace;

  /// Above the message of a suggestion within a shared studyset
  ///
  /// In en, this message translates to:
  /// **'The owner and editors of this studyset see it beside theirs, and take it in or not. Everyone in it reads it, with your public profile.'**
  String get suggestInSpaceIntro;

  /// The line above a card or note a Viewer changes as a suggestion
  ///
  /// In en, this message translates to:
  /// **'You\'re suggesting a change: nothing changes until the owner or an editor takes it in.'**
  String get suggestingNote;

  /// Sends a Viewer's changed card or note as a suggestion
  ///
  /// In en, this message translates to:
  /// **'Send suggestion'**
  String get suggestSend;

  /// A Viewer's menu in a shared studyset, in place of Add material (Halkyon's ADR 0044, D44): suggesting new flashcards or notes
  ///
  /// In en, this message translates to:
  /// **'Suggest material'**
  String get studysetSuggestMaterial;

  /// Suggest material's item: opens the composer, suggesting a new flashcard
  ///
  /// In en, this message translates to:
  /// **'Suggest a flashcard'**
  String get suggestNewFlashcard;

  /// Suggest material's item: opens the note editor, suggesting a new note
  ///
  /// In en, this message translates to:
  /// **'Suggest a note'**
  String get suggestNewNote;

  /// Above a flashcard or note a Viewer suggests anew, with Send suggestion and Cancel
  ///
  /// In en, this message translates to:
  /// **'You\'re suggesting something new: it joins the studyset once the owner or an editor takes it in.'**
  String get suggestingNew;

  /// Community row of a topic's Share sheet while the studyset it is in is out on Explore
  ///
  /// In en, this message translates to:
  /// **'Published with {title}'**
  String shareTopicPublished(String title);

  /// Community row of a topic's Share sheet while the studyset it is in isn't published
  ///
  /// In en, this message translates to:
  /// **'Publish {title} to share it'**
  String shareTopicUnpublished(String title);

  /// Below the community row of a topic's Share sheet: only whole, top-level studysets are published
  ///
  /// In en, this message translates to:
  /// **'A topic is published with its studyset, whole.'**
  String get shareTopicHint;

  /// Row of a topic's Share sheet when the topic itself was published before topics went with their studyset
  ///
  /// In en, this message translates to:
  /// **'Still on Explore on its own'**
  String get shareTopicOwnPublication;

  /// Below the row of a topic still published on its own
  ///
  /// In en, this message translates to:
  /// **'Published before topics went with their studyset. It gets no new release; take it off Explore here.'**
  String get shareTopicOwnPublicationHint;

  /// Row of a topic's Share sheet that makes it a studyset of its own
  ///
  /// In en, this message translates to:
  /// **'Move to the top level…'**
  String get shareMoveToTopLevel;

  /// Below Move to the top level in a topic's Share sheet
  ///
  /// In en, this message translates to:
  /// **'As a studyset of its own, it can be published.'**
  String get shareMoveToTopLevelHint;

  /// Title of the dialog asking before a topic leaves its studyset
  ///
  /// In en, this message translates to:
  /// **'Move {title} to the top level?'**
  String studysetMoveToTopLevelTitle(String title);

  /// Dialog asking before a topic leaves its studyset
  ///
  /// In en, this message translates to:
  /// **'It leaves {parent} with everything inside it and becomes a studyset of its own, at the end of your library. It no longer takes the introduction, languages or subject of {parent}.'**
  String studysetMoveToTopLevelBody(String parent);

  /// The instance refused to publish a topic on its own
  ///
  /// In en, this message translates to:
  /// **'It\'s a topic: only whole studysets are published. Publish the studyset it\'s in, or move it to the top level first.'**
  String get publishTopicRefused;

  /// The Publish sheet of a topic that was published on its own before
  ///
  /// In en, this message translates to:
  /// **'Topics are published with their studyset now, so this one gets no new release. Take it off Explore here, or move it to the top level to publish it on its own.'**
  String get publishTopicOnly;

  /// No description provided for @booksTitle.
  ///
  /// In en, this message translates to:
  /// **'Books from Jellyfin'**
  String get booksTitle;

  /// No description provided for @booksSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search books'**
  String get booksSearchHint;

  /// No description provided for @booksRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get booksRead;

  /// No description provided for @booksContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get booksContinue;

  /// No description provided for @booksAll.
  ///
  /// In en, this message translates to:
  /// **'All books'**
  String get booksAll;

  /// No description provided for @booksAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get booksAuthor;

  /// No description provided for @booksSelfPublished.
  ///
  /// In en, this message translates to:
  /// **'Self-published'**
  String get booksSelfPublished;

  /// No description provided for @booksPublisher.
  ///
  /// In en, this message translates to:
  /// **'Publisher'**
  String get booksPublisher;

  /// No description provided for @booksGenre.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get booksGenre;

  /// No description provided for @booksYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get booksYear;

  /// No description provided for @booksFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get booksFormat;

  /// No description provided for @booksOnlyReadable.
  ///
  /// In en, this message translates to:
  /// **'Readable here'**
  String get booksOnlyReadable;

  /// No description provided for @booksNothingMatches.
  ///
  /// In en, this message translates to:
  /// **'No books match.'**
  String get booksNothingMatches;

  /// No description provided for @booksClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear search & filters'**
  String get booksClearFilters;

  /// No description provided for @booksMoreAuthors.
  ///
  /// In en, this message translates to:
  /// **'{authors} and others'**
  String booksMoreAuthors(String authors);

  /// No description provided for @booksNone.
  ///
  /// In en, this message translates to:
  /// **'No books here.'**
  String get booksNone;

  /// No description provided for @booksCantOpen.
  ///
  /// In en, this message translates to:
  /// **'Halkyon can\'t open {format} files yet'**
  String booksCantOpen(String format);

  /// No description provided for @booksAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to a studyset'**
  String get booksAdd;

  /// No description provided for @booksAddHere.
  ///
  /// In en, this message translates to:
  /// **'Add to this studyset'**
  String get booksAddHere;

  /// No description provided for @jellyfinPickStudyset.
  ///
  /// In en, this message translates to:
  /// **'For which studyset?'**
  String get jellyfinPickStudyset;

  /// No description provided for @booksPickStudyset.
  ///
  /// In en, this message translates to:
  /// **'Add to which studyset?'**
  String get booksPickStudyset;

  /// No description provided for @booksNoStudysets.
  ///
  /// In en, this message translates to:
  /// **'There is no studyset to add it to yet.'**
  String get booksNoStudysets;

  /// No description provided for @booksAlreadyThere.
  ///
  /// In en, this message translates to:
  /// **'This book is in the studyset already.'**
  String get booksAlreadyThere;

  /// No description provided for @booksMobileData.
  ///
  /// In en, this message translates to:
  /// **'This book is {megabytes} MB. Download it on mobile data?'**
  String booksMobileData(int megabytes);

  /// No description provided for @booksDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get booksDownload;

  /// No description provided for @booksDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading the book…'**
  String get booksDownloading;

  /// No description provided for @booksInStudyset.
  ///
  /// In en, this message translates to:
  /// **'In {title}'**
  String booksInStudyset(String title);

  /// No description provided for @booksOnExplore.
  ///
  /// In en, this message translates to:
  /// **'On Explore: {title}'**
  String booksOnExplore(String title);

  /// No description provided for @studysetFromBooks.
  ///
  /// In en, this message translates to:
  /// **'From Jellyfin\'s books'**
  String get studysetFromBooks;

  /// No description provided for @draftReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review draft'**
  String get draftReviewTitle;

  /// No description provided for @draftViewTitle.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draftViewTitle;

  /// No description provided for @draftReview.
  ///
  /// In en, this message translates to:
  /// **'Review draft'**
  String get draftReview;

  /// No description provided for @draftView.
  ///
  /// In en, this message translates to:
  /// **'View draft'**
  String get draftView;

  /// No description provided for @draftAcceptCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Accept} other{Accept {count}}}'**
  String draftAcceptCount(int count);

  /// No description provided for @draftSummary.
  ///
  /// In en, this message translates to:
  /// **'Adds {added}, changes {changed}, removes {removed}'**
  String draftSummary(int added, int changed, int removed);

  /// No description provided for @draftTopics.
  ///
  /// In en, this message translates to:
  /// **'New topics: {titles}'**
  String draftTopics(String titles);

  /// No description provided for @draftNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get draftNew;

  /// No description provided for @draftChanged.
  ///
  /// In en, this message translates to:
  /// **'Changed'**
  String get draftChanged;

  /// No description provided for @draftRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get draftRemoved;

  /// No description provided for @draftChangedSince.
  ///
  /// In en, this message translates to:
  /// **'Changed since'**
  String get draftChangedSince;

  /// No description provided for @draftChangedSinceInfo.
  ///
  /// In en, this message translates to:
  /// **'Edited in the studyset after the draft was written. Taken, the draft\'s version is kept beside that edit for you to settle.'**
  String get draftChangedSinceInfo;

  /// No description provided for @draftMovesTo.
  ///
  /// In en, this message translates to:
  /// **'Moves to {title}'**
  String draftMovesTo(String title);

  /// No description provided for @draftGone.
  ///
  /// In en, this message translates to:
  /// **'No longer in the studyset'**
  String get draftGone;

  /// No description provided for @draftCantMove.
  ///
  /// In en, this message translates to:
  /// **'Only flashcards and topics move to another topic'**
  String get draftCantMove;

  /// No description provided for @draftNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get draftNow;

  /// No description provided for @draftWorksCited.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 work cited} other{{count} works cited}}'**
  String draftWorksCited(int count);

  /// No description provided for @draftPick.
  ///
  /// In en, this message translates to:
  /// **'Pick an item to see it.'**
  String get draftPick;

  /// No description provided for @draftUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This draft can\'t be read on this device.'**
  String get draftUnreadable;

  /// No description provided for @draftGoneThread.
  ///
  /// In en, this message translates to:
  /// **'This draft is gone.'**
  String get draftGoneThread;

  /// No description provided for @draftAccepting.
  ///
  /// In en, this message translates to:
  /// **'Accepting… {done} of {total}'**
  String draftAccepting(int done, int total);

  /// No description provided for @draftAcceptingInfo.
  ///
  /// In en, this message translates to:
  /// **'Cancel takes back what was written so far.'**
  String get draftAcceptingInfo;

  /// No description provided for @draftAcceptedReply.
  ///
  /// In en, this message translates to:
  /// **'Accepted {taken} of {of} items.'**
  String draftAcceptedReply(int taken, int of);

  /// No description provided for @draftAccepted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item taken into the studyset} other{{count} items taken into the studyset}}'**
  String draftAccepted(int count);

  /// No description provided for @draftDeclined.
  ///
  /// In en, this message translates to:
  /// **'Draft declined.'**
  String get draftDeclined;

  /// No description provided for @draftCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled. Nothing was taken.'**
  String get draftCancelled;

  /// No description provided for @draftNotTaken.
  ///
  /// In en, this message translates to:
  /// **'Not taken: the draft names something outside this studyset, or was decided meanwhile.'**
  String get draftNotTaken;

  /// No description provided for @draftFailed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Nothing was taken.'**
  String get draftFailed;

  /// No description provided for @draftKindTopic.
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get draftKindTopic;

  /// No description provided for @draftKindCard.
  ///
  /// In en, this message translates to:
  /// **'Flashcard'**
  String get draftKindCard;

  /// No description provided for @draftKindNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get draftKindNote;

  /// No description provided for @draftKindPath.
  ///
  /// In en, this message translates to:
  /// **'Learning path'**
  String get draftKindPath;

  /// No description provided for @draftKindStep.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get draftKindStep;

  /// No description provided for @draftKindFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get draftKindFile;

  /// No description provided for @draftPages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String draftPages(int count);

  /// No description provided for @suggestionBy.
  ///
  /// In en, this message translates to:
  /// **'Suggestion by {name}'**
  String suggestionBy(String name);

  /// No description provided for @suggestionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change} other{{count} changes}}'**
  String suggestionCount(int count);

  /// No description provided for @suggestionChanges.
  ///
  /// In en, this message translates to:
  /// **'Changes'**
  String get suggestionChanges;

  /// No description provided for @suggestionClose.
  ///
  /// In en, this message translates to:
  /// **'Close the suggestion'**
  String get suggestionClose;

  /// No description provided for @suggestionNewCount.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String suggestionNewCount(int count);

  /// No description provided for @suggestionChangedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} changed'**
  String suggestionChangedCount(int count);

  /// No description provided for @suggestionRemovedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} removed'**
  String suggestionRemovedCount(int count);

  /// No description provided for @suggestionMovedFrom.
  ///
  /// In en, this message translates to:
  /// **'Moved from {title}'**
  String suggestionMovedFrom(String title);

  /// How many suggestions and reports a member of a shared studyset waits on the person to decide on, on a button in the Share sheet
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 suggestion} other{{count} suggestions}}'**
  String membersWaiting(int count);

  /// The title of the walk through a suggestion's flashcards
  ///
  /// In en, this message translates to:
  /// **'Flashcards in this suggestion'**
  String get suggestionCardsTitle;

  /// Which of the suggestion's changed items is shown
  ///
  /// In en, this message translates to:
  /// **'{index} of {count}'**
  String suggestionPosition(int index, int count);

  /// Shows a changed item as the suggestion proposes it, beside Now
  ///
  /// In en, this message translates to:
  /// **'Proposed'**
  String get draftProposed;

  /// Starts the walk through the flashcards a suggestion adds, changes or removes
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Go through 1 flashcard} other{Go through {count} flashcards}}'**
  String suggestionGoThroughCards(int count);

  /// The title of the walk through a suggestion's notes
  ///
  /// In en, this message translates to:
  /// **'Notes in this suggestion'**
  String get suggestionNotesTitle;

  /// Starts the walk through the notes a suggestion adds, changes or removes
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Go through 1 note} other{Go through {count} notes}}'**
  String suggestionGoThroughNotes(int count);

  /// A step of a learning path the suggestion leaves as it is
  ///
  /// In en, this message translates to:
  /// **'Unchanged'**
  String get draftUnchanged;

  /// Goes to the one before in a walk through a suggestion
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get suggestionPreviousItem;

  /// Goes to the next in a walk through a suggestion
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get suggestionNextItem;

  /// The first page of a learning path's walk: its title and description
  ///
  /// In en, this message translates to:
  /// **'The path itself'**
  String get suggestionPathItself;

  /// What a screen reader says for text a suggestion adds
  ///
  /// In en, this message translates to:
  /// **'Added: {text}'**
  String suggestionAddedText(String text);

  /// What a screen reader says for text a suggestion removes
  ///
  /// In en, this message translates to:
  /// **'Removed: {text}'**
  String suggestionRemovedText(String text);

  /// What a screen reader says for the slider between an image as it is now and the one a suggestion puts in its place
  ///
  /// In en, this message translates to:
  /// **'Compare the images: as it is now, and as proposed'**
  String get suggestionImageCompare;

  /// The courses' section when they can't be read
  ///
  /// In en, this message translates to:
  /// **'Your courses couldn\'t be read.'**
  String get coursesUnreadable;

  /// How far a course is
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} steps done'**
  String courseStepsDone(int done, int total);

  /// The title of the sheet making a course
  ///
  /// In en, this message translates to:
  /// **'New course'**
  String get courseSheetCreateTitle;

  /// The title of the sheet editing a course
  ///
  /// In en, this message translates to:
  /// **'Edit course'**
  String get courseSheetEditTitle;

  /// The field of a course's or an own step's title
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get courseTitleLabel;

  /// The field of a course's or an own step's description
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get courseDescriptionLabel;

  /// The button making the course
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get courseSheetCreate;

  /// The button saving a course or a step
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get courseSheetSave;

  /// Asked when a course's or step's sheet with changes is closed
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get courseDiscardTitle;

  /// Asked when a course's or step's sheet with changes is closed
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Discard them and close the form?'**
  String get courseDiscardMessage;

  /// Confirms discarding a course's or step's changes
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get courseDiscardConfirm;

  /// The tooltip of a course's menu
  ///
  /// In en, this message translates to:
  /// **'Course options'**
  String get courseOptions;

  /// Title of the sheet offering, after sharing a course, to invite its members into the studysets of its steps
  ///
  /// In en, this message translates to:
  /// **'Let them into its studysets too?'**
  String get courseOfferTitle;

  /// No description provided for @courseOfferBody.
  ///
  /// In en, this message translates to:
  /// **'Some of the course\'s members aren\'t in your studysets of its steps. Each is invited by their handle, with their role in the course, and joins from their invitations.'**
  String get courseOfferBody;

  /// No description provided for @courseOfferStudysets.
  ///
  /// In en, this message translates to:
  /// **'Your studysets'**
  String get courseOfferStudysets;

  /// No description provided for @courseOfferPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get courseOfferPeople;

  /// Below a course member who has no public profile, so no @handle to invite
  ///
  /// In en, this message translates to:
  /// **'No public handle, so they can\'t be invited'**
  String get courseOfferNoHandle;

  /// No description provided for @courseOfferInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get courseOfferInvite;

  /// No description provided for @courseOfferSent.
  ///
  /// In en, this message translates to:
  /// **'Invitations sent'**
  String get courseOfferSent;

  /// No description provided for @courseOfferFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the invitations'**
  String get courseOfferFailed;

  /// The tooltip of a course's button opening its members, to share it
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get courseShare;

  /// Whose a course shared with the person is, while its owner's name isn't known
  ///
  /// In en, this message translates to:
  /// **'Shared with you'**
  String get courseByOthers;

  /// The field of a course's secondary title
  ///
  /// In en, this message translates to:
  /// **'Secondary title'**
  String get courseSecondaryLabel;

  /// Explains a course's secondary title
  ///
  /// In en, this message translates to:
  /// **'Shown as a small label above the title on the course\'s card and in its header.'**
  String get courseSecondaryHelper;

  /// The heading of a course's colour
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get courseColor;

  /// Asked before a course is deleted
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”?'**
  String courseDeleteTitle(String title);

  /// What deleting a course does
  ///
  /// In en, this message translates to:
  /// **'Its steps go with it. Its studysets stay in your library.'**
  String get courseDeleteMessage;

  /// Confirms deleting a course
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get courseDeleteConfirm;

  /// A course without steps
  ///
  /// In en, this message translates to:
  /// **'No steps yet. Add a studyset, a book\'s chapters or a step of your own.'**
  String get courseEmpty;

  /// The tooltip of a course's search button, in its app bar
  ///
  /// In en, this message translates to:
  /// **'Search steps'**
  String get courseSearch;

  /// The hint of a course's search, narrowing its steps by name
  ///
  /// In en, this message translates to:
  /// **'Search this course\'s steps'**
  String get courseSearchHint;

  /// A course whose search finds no step
  ///
  /// In en, this message translates to:
  /// **'No steps match your search'**
  String get courseSearchNoMatches;

  /// The button on a course's board that zooms and moves it so that all of it shows
  ///
  /// In en, this message translates to:
  /// **'Fit the course into view'**
  String get courseBoardFit;

  /// Where a stage is added after the last on a course's board, and the title of the dialog naming it
  ///
  /// In en, this message translates to:
  /// **'New stage'**
  String get courseNewStage;

  /// The field naming a stage of a course
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get courseStageName;

  /// The hint in the field naming a stage of a course
  ///
  /// In en, this message translates to:
  /// **'Such as Foundations'**
  String get courseStageNameHint;

  /// The button adding a stage of a course with its name
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get courseStageAdd;

  /// A stage's option, and the title of the dialog renaming it
  ///
  /// In en, this message translates to:
  /// **'Rename stage'**
  String get courseStageRename;

  /// Tooltip of a stage's ⋮ button on a course's board
  ///
  /// In en, this message translates to:
  /// **'Stage options'**
  String get courseStageOptions;

  /// A stage's option: one place towards the course's start
  ///
  /// In en, this message translates to:
  /// **'Move earlier'**
  String get courseStageMoveEarlier;

  /// A stage's option: one place towards the course's end
  ///
  /// In en, this message translates to:
  /// **'Move later'**
  String get courseStageMoveLater;

  /// A stage's option; its steps go to the stage before
  ///
  /// In en, this message translates to:
  /// **'Delete stage'**
  String get courseStageDelete;

  /// Snack bar after a stage was deleted, with Undo
  ///
  /// In en, this message translates to:
  /// **'{name} deleted, its steps moved'**
  String courseStageDeleted(String name);

  /// A step's option: a sheet of the course's stages to move it to
  ///
  /// In en, this message translates to:
  /// **'Move to stage…'**
  String get courseStepMoveToStage;

  /// A link drawn on a course's board between steps of two stages, refused
  ///
  /// In en, this message translates to:
  /// **'Only steps of one stage can be linked: a later stage already comes after an earlier one'**
  String get courseBoardOtherStage;

  /// The + at a step's end on a course's board: a tap adds a step after it, a drag draws a link to another step
  ///
  /// In en, this message translates to:
  /// **'Add a step after this one, or drag to link it'**
  String get courseBoardAddAfter;

  /// The button on a link tapped on a course's board, so that the later step no longer needs the earlier one
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get courseBoardRemoveLink;

  /// A link drawn, or a step moved, on a course's board that would have a step come after itself, refused
  ///
  /// In en, this message translates to:
  /// **'That would make a loop: a step can\'t come after itself'**
  String get courseBoardLoop;

  /// A course's steps that may be taken side by side, each stage after the one before
  ///
  /// In en, this message translates to:
  /// **'Stage {number}'**
  String courseStage(int number);

  /// The button adding a step to a course
  ///
  /// In en, this message translates to:
  /// **'Add step'**
  String get courseAddStep;

  /// Adds a studyset, or one chapter of it, as a step
  ///
  /// In en, this message translates to:
  /// **'A studyset'**
  String get courseAddStudyset;

  /// Adds each chapter of a book's studyset as a step
  ///
  /// In en, this message translates to:
  /// **'A book\'s chapters'**
  String get courseAddChapters;

  /// Adds a step of the person's own, such as an exam
  ///
  /// In en, this message translates to:
  /// **'A step of your own'**
  String get courseAddOwn;

  /// What a screen reader says for a step marked done
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get courseStepDone;

  /// What a screen reader says for a step whose steps before it are done
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get courseStepOpen;

  /// What a screen reader says for a step whose steps before it aren't all done
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get courseStepWaiting;

  /// The steps a step waits for
  ///
  /// In en, this message translates to:
  /// **'After {steps}'**
  String courseStepAfter(String steps);

  /// A step of a course someone else owns whose studyset the person can't open
  ///
  /// In en, this message translates to:
  /// **'Its studyset isn\'t shared with you'**
  String get courseStudysetNotShared;

  /// A step whose studyset was deleted
  ///
  /// In en, this message translates to:
  /// **'Its studyset is no longer there'**
  String get courseStudysetGone;

  /// A studyset's step leaving out the studysets inside it
  ///
  /// In en, this message translates to:
  /// **'Without its topics'**
  String get courseStepWithoutTopics;

  /// The tooltip of a step's menu
  ///
  /// In en, this message translates to:
  /// **'Step options'**
  String get courseStepOptions;

  /// A step's menu entry, and the title of the sheet editing it
  ///
  /// In en, this message translates to:
  /// **'Edit step'**
  String get courseStepEdit;

  /// A step's menu entry moving it before the step above it
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get courseStepMoveUp;

  /// A step's menu entry moving it after the step below it
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get courseStepMoveDown;

  /// A step's menu entry; its studyset stays
  ///
  /// In en, this message translates to:
  /// **'Remove from course'**
  String get courseStepRemove;

  /// The step sheet's choice of a studyset's step
  ///
  /// In en, this message translates to:
  /// **'Studyset'**
  String get stepSheetKindStudyset;

  /// The step sheet's choice of a step of the person's own
  ///
  /// In en, this message translates to:
  /// **'Your own'**
  String get stepSheetKindOwn;

  /// The step sheet's field of its studyset
  ///
  /// In en, this message translates to:
  /// **'Studyset'**
  String get stepSheetStudyset;

  /// The studyset field before one is chosen, and the title of the picker
  ///
  /// In en, this message translates to:
  /// **'Choose a studyset'**
  String get stepSheetStudysetChoose;

  /// The step sheet's field of its chapter, a tag of the studyset's cards
  ///
  /// In en, this message translates to:
  /// **'Chapter'**
  String get stepSheetChapter;

  /// The chapter field's choice of no chapter
  ///
  /// In en, this message translates to:
  /// **'The whole studyset'**
  String get stepSheetWholeStudyset;

  /// Whether a studyset's step takes in the studysets inside it
  ///
  /// In en, this message translates to:
  /// **'With its topics'**
  String get stepSheetTopics;

  /// The field of an own step's date
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get stepSheetDate;

  /// The date field before one is chosen
  ///
  /// In en, this message translates to:
  /// **'Add a date, such as an exam\'s'**
  String get stepSheetDateAdd;

  /// The tooltip of the button removing an own step's date
  ///
  /// In en, this message translates to:
  /// **'Remove the date'**
  String get stepSheetDateClear;

  /// The step sheet's choice of the steps to finish first
  ///
  /// In en, this message translates to:
  /// **'Comes after'**
  String get stepSheetNeeds;

  /// The button adding the step
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get stepSheetAdd;

  /// The title of the sheet adding a book's chapters as steps
  ///
  /// In en, this message translates to:
  /// **'Add a book\'s chapters'**
  String get chaptersSheetTitle;

  /// What adding a book's chapters does
  ///
  /// In en, this message translates to:
  /// **'Each chapter is a tag its cards have, and comes after the one before.'**
  String get chaptersSheetHelper;

  /// A book whose cards have no tags
  ///
  /// In en, this message translates to:
  /// **'None of its cards has a tag yet: its chapters are the tags its cards have.'**
  String get chaptersSheetNone;

  /// The button adding the chosen chapters
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 chapter} other{Add {count} chapters}}'**
  String chaptersSheetAdd(int count);

  /// A studyset step's button opening the studyset's session on the step's chapter
  ///
  /// In en, this message translates to:
  /// **'Study'**
  String get courseStepStudy;

  /// No description provided for @courseStepMarkedDone.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" is done'**
  String courseStepMarkedDone(String name);

  /// No description provided for @moreInfoSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get moreInfoSteps;

  /// No description provided for @moreInfoCourseId.
  ///
  /// In en, this message translates to:
  /// **'Course ID'**
  String get moreInfoCourseId;

  /// Marks a course's step done today; offered once all its cards are learnt
  ///
  /// In en, this message translates to:
  /// **'Mark as done'**
  String get courseStepMarkDone;

  /// Takes a step's done mark away
  ///
  /// In en, this message translates to:
  /// **'Not done yet'**
  String get courseStepUnmarkDone;

  /// How many of a step's cards were rated at least once
  ///
  /// In en, this message translates to:
  /// **'{learnt} of {cards} cards learnt'**
  String courseStepLearnt(int learnt, int cards);

  /// When a step was marked done
  ///
  /// In en, this message translates to:
  /// **'Done on {date}'**
  String courseStepDoneOn(String date);

  /// The tab of a studyset's practice: coding scenarios in a VM (ADR 0082)
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get studysetTabPractice;

  /// The Practice tab while it holds nothing
  ///
  /// In en, this message translates to:
  /// **'No practice yet'**
  String get practiceEmpty;

  /// Below practiceEmpty
  ///
  /// In en, this message translates to:
  /// **'Add a practice scenario under Add material.'**
  String get practiceEmptyHint;

  /// The Practice tab when reading failed
  ///
  /// In en, this message translates to:
  /// **'Practice couldn\'t be read.'**
  String get practiceReadFailed;

  /// Add material's choice making a practice environment
  ///
  /// In en, this message translates to:
  /// **'Practice environment'**
  String get practiceAddEnvironment;

  /// Add material's choice making a scenario
  ///
  /// In en, this message translates to:
  /// **'Practice scenario'**
  String get practiceAddScenario;

  /// The sheet's title making an environment
  ///
  /// In en, this message translates to:
  /// **'New practice environment'**
  String get practiceEnvironmentNew;

  /// The sheet's title editing an environment
  ///
  /// In en, this message translates to:
  /// **'Edit practice environment'**
  String get practiceEnvironmentEdit;

  /// A practice environment's or scenario's name field
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get practiceTitleLabel;

  /// The release field of an environment
  ///
  /// In en, this message translates to:
  /// **'Ubuntu release'**
  String get practiceEnvironmentRelease;

  /// An environment's processors
  ///
  /// In en, this message translates to:
  /// **'Processors'**
  String get practiceEnvironmentCpus;

  /// An environment's memory field
  ///
  /// In en, this message translates to:
  /// **'Memory in MB'**
  String get practiceEnvironmentMemory;

  /// An environment's disk field
  ///
  /// In en, this message translates to:
  /// **'Disk in GB'**
  String get practiceEnvironmentDisk;

  /// The field holding an environment's cloud-init
  ///
  /// In en, this message translates to:
  /// **'cloud-init'**
  String get practiceEnvironmentCloudInit;

  /// Helper below the cloud-init field
  ///
  /// In en, this message translates to:
  /// **'What sets the VM up: packages, files, users'**
  String get practiceEnvironmentCloudInitHint;

  /// The switch of an environment whose VM goes back to how it was made before each scenario
  ///
  /// In en, this message translates to:
  /// **'Fresh VM for every scenario'**
  String get practiceEnvironmentFreshVm;

  /// Below practiceEnvironmentFreshVm
  ///
  /// In en, this message translates to:
  /// **'For scenarios that change the system itself. Each takes up to a minute longer to start.'**
  String get practiceEnvironmentFreshVmHint;

  /// Below an environment's name in the Practice tab
  ///
  /// In en, this message translates to:
  /// **'Ubuntu {release} · {cpus} processors · {memoryGb} GB memory · {diskGb} GB disk'**
  String practiceEnvironmentSize(
    String release,
    int cpus,
    String memoryGb,
    int diskGb,
  );

  /// An environment of a studyset above, heading its scenarios here
  ///
  /// In en, this message translates to:
  /// **'From {studyset}'**
  String practiceEnvironmentAbove(String studyset);

  /// The sheet's title making a scenario
  ///
  /// In en, this message translates to:
  /// **'New scenario'**
  String get practiceScenarioNew;

  /// The sheet's title editing a scenario
  ///
  /// In en, this message translates to:
  /// **'Edit scenario'**
  String get practiceScenarioEdit;

  /// The environment a scenario runs in
  ///
  /// In en, this message translates to:
  /// **'Environment'**
  String get practiceScenarioEnvironment;

  /// What the learner is asked to do
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get practiceScenarioTask;

  /// Placeholder of the task's field
  ///
  /// In en, this message translates to:
  /// **'Write the task'**
  String get practiceScenarioTaskAdd;

  /// The script making a scenario's situation
  ///
  /// In en, this message translates to:
  /// **'Setup script'**
  String get practiceScenarioSetup;

  /// Helper below the setup field
  ///
  /// In en, this message translates to:
  /// **'Makes the situation in the work folder; HALKYON_SEED varies it'**
  String get practiceScenarioSetupHint;

  /// The script deciding whether a scenario is solved
  ///
  /// In en, this message translates to:
  /// **'Check script'**
  String get practiceScenarioCheck;

  /// Helper below the check field
  ///
  /// In en, this message translates to:
  /// **'Exits with 0 once it is solved'**
  String get practiceScenarioCheckHint;

  /// One of a scenario's hints
  ///
  /// In en, this message translates to:
  /// **'Hint {number}'**
  String practiceScenarioHint(int number);

  /// Adds a hint to a scenario
  ///
  /// In en, this message translates to:
  /// **'Add a hint'**
  String get practiceScenarioHintAdd;

  /// Removes a hint of a scenario
  ///
  /// In en, this message translates to:
  /// **'Remove the hint'**
  String get practiceScenarioHintRemove;

  /// The way to solve a scenario
  ///
  /// In en, this message translates to:
  /// **'Solution'**
  String get practiceScenarioSolution;

  /// Placeholder of the solution's field
  ///
  /// In en, this message translates to:
  /// **'Write the way to solve it'**
  String get practiceScenarioSolutionAdd;

  /// A rich field holding something without text, such as an image
  ///
  /// In en, this message translates to:
  /// **'Written'**
  String get practiceWritten;

  /// Makes the environment or scenario
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get practiceCreate;

  /// Saves the environment or scenario
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get practiceSave;

  /// Tooltip of a practice item's … button
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get practiceOptions;

  /// Edits a practice item
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get practiceEdit;

  /// Deletes a practice item
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get practiceDelete;

  /// Asks before deleting an environment
  ///
  /// In en, this message translates to:
  /// **'Delete this environment?'**
  String get practiceEnvironmentDeleteTitle;

  /// Below practiceEnvironmentDeleteTitle
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{It holds no scenarios.} =1{Its scenario goes with it, with its progress.} other{Its {count} scenarios go with it, wherever they are, with their progress.}}'**
  String practiceEnvironmentDeleteMessage(int count);

  /// Asks before deleting a scenario
  ///
  /// In en, this message translates to:
  /// **'Delete this scenario?'**
  String get practiceScenarioDeleteTitle;

  /// Below practiceScenarioDeleteTitle
  ///
  /// In en, this message translates to:
  /// **'Its progress goes with it.'**
  String get practiceScenarioDeleteMessage;

  /// Below an environment without scenarios in this studyset
  ///
  /// In en, this message translates to:
  /// **'No scenarios here yet'**
  String get practiceScenarioNone;

  /// A scenario never practised yet, below its title
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get practiceScenarioUnstarted;

  /// A scenario due now or earlier today, below its title
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get practiceScenarioDue;

  /// When a scenario is due next, below its title
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Due tomorrow} other{Due in {days} days}}'**
  String practiceScenarioDueIn(int days);

  /// Above a scenario being practised, while no VM runs it (ADR 0082)
  ///
  /// In en, this message translates to:
  /// **'Until Halkyon sets up a VM for you, practise on your own machine: nothing is checked.'**
  String get practiceOwnMachine;

  /// Above a scenario's setup script, to run
  ///
  /// In en, this message translates to:
  /// **'Set it up'**
  String get practiceSetUp;

  /// Below the setup script
  ///
  /// In en, this message translates to:
  /// **'Run this in an empty folder.'**
  String get practiceSetUpHint;

  /// Above a scenario's check script, to run
  ///
  /// In en, this message translates to:
  /// **'Check it'**
  String get practiceCheck;

  /// Copies a script
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get practiceCopy;

  /// Settings' card for pairing an editor to practise in (ADR 0082, D7)
  ///
  /// In en, this message translates to:
  /// **'Practise in VS Code'**
  String get practiceLinkTitle;

  /// No description provided for @practiceLinkHelp.
  ///
  /// In en, this message translates to:
  /// **'Halkyon\'s extension for VS Code and VSCodium sets up a scenario in a virtual machine on this computer, checks your solution and takes your rating. Pair it once with a code. Halkyon has to be running while you practise.'**
  String get practiceLinkHelp;

  /// No description provided for @practiceLinkPrivacy.
  ///
  /// In en, this message translates to:
  /// **'A paired editor can read your practice scenarios and rate them, nothing else in your account. It only reaches Halkyon on this computer.'**
  String get practiceLinkPrivacy;

  /// Opens the extension's page on Open VSX
  ///
  /// In en, this message translates to:
  /// **'Get the extension'**
  String get practiceLinkGet;

  /// No description provided for @practiceLinkGetHow.
  ///
  /// In en, this message translates to:
  /// **'VSCodium finds it in its Extensions view. For VS Code, download it and choose “Install from VSIX…” there.'**
  String get practiceLinkGetHow;

  /// No description provided for @practiceLinkPair.
  ///
  /// In en, this message translates to:
  /// **'Pair an editor'**
  String get practiceLinkPair;

  /// No description provided for @practiceLinkPairHow.
  ///
  /// In en, this message translates to:
  /// **'In VS Code or VSCodium, choose “Halkyon: Pair” from the command palette and paste this code:'**
  String get practiceLinkPairHow;

  /// No description provided for @practiceLinkWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the editor. The code stops working when you close this.'**
  String get practiceLinkWaiting;

  /// No description provided for @practiceLinkPaired.
  ///
  /// In en, this message translates to:
  /// **'Paired with {editor}'**
  String practiceLinkPaired(String editor);

  /// No description provided for @practiceLinkPairedOn.
  ///
  /// In en, this message translates to:
  /// **'Paired on {date}'**
  String practiceLinkPairedOn(DateTime date);

  /// No description provided for @practiceLinkUnpair.
  ///
  /// In en, this message translates to:
  /// **'Unpair'**
  String get practiceLinkUnpair;

  /// No description provided for @practiceLinkUnpairAsk.
  ///
  /// In en, this message translates to:
  /// **'Unpair {editor}?'**
  String practiceLinkUnpairAsk(String editor);

  /// No description provided for @practiceLinkUnpairHint.
  ///
  /// In en, this message translates to:
  /// **'It can no longer read your scenarios or rate them. Your ratings stay.'**
  String get practiceLinkUnpairHint;

  /// No description provided for @practiceLinkUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Editors can\'t reach Halkyon: other programs are using the ports it needs. Quit them and start Halkyon again.'**
  String get practiceLinkUnreachable;

  /// Once a script is copied
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get practiceCopied;

  /// Shows a scenario's next hint
  ///
  /// In en, this message translates to:
  /// **'Show hint {number}'**
  String practiceHintShow(int number);

  /// Shows the solution, rating the scenario Bad
  ///
  /// In en, this message translates to:
  /// **'Show me the way'**
  String get practiceShowWay;

  /// Where a scenario has no solution
  ///
  /// In en, this message translates to:
  /// **'No way to solve it is written here.'**
  String get practiceNoWay;

  /// Below the solution once shown
  ///
  /// In en, this message translates to:
  /// **'Rated Bad: it comes back soon.'**
  String get practiceWayRated;

  /// The learner says they solved the scenario
  ///
  /// In en, this message translates to:
  /// **'I solved it'**
  String get practiceSolved;

  /// Above the ratings once solved
  ///
  /// In en, this message translates to:
  /// **'How did it go?'**
  String get practiceHowWasIt;

  /// Once a scenario is rated
  ///
  /// In en, this message translates to:
  /// **'Rated {rating}'**
  String practiceRated(String rating);

  /// When a rating couldn't be kept
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t keep your rating. Rate it again.'**
  String get practiceRatingFailed;

  /// Starts today's practice, how many it holds
  ///
  /// In en, this message translates to:
  /// **'Practise ({count})'**
  String practiceStart(int count);

  /// Tooltip of the folded button starting today's practice
  ///
  /// In en, this message translates to:
  /// **'Practise'**
  String get practiceStartShort;

  /// Above a scenario in today's practice
  ///
  /// In en, this message translates to:
  /// **'Today\'s practice · {count, plural, =1{the last} other{{count} left}}'**
  String practiceTodayLeft(int count);

  /// After the way was shown, in today's practice
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get practiceNext;

  /// After the way was shown
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get practiceDone;

  /// Once today's practice is through
  ///
  /// In en, this message translates to:
  /// **'That\'s today\'s practice done.'**
  String get practiceTodayDone;

  /// Switches the daily limit of new practice scenarios on (ADR 0082)
  ///
  /// In en, this message translates to:
  /// **'Limit new practice scenarios per day'**
  String get studyLimitNewScenariosPerDay;

  /// Home's widget of the practice scenarios left today (ADR 0082)
  ///
  /// In en, this message translates to:
  /// **'Today\'s practice'**
  String get homeWidgetPractice;

  /// Home's Today's practice while Home is arranged
  ///
  /// In en, this message translates to:
  /// **'Shows the practice scenarios left today, once a studyset has some.'**
  String get practiceHomePlaceholder;

  /// How many scenarios are left today in a studyset
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 scenario} other{{count} scenarios}}'**
  String practiceScenarioCount(int count);

  /// Tooltip of the ⋮ menu at the end of every material tab's tools: what folds there as room runs short, then what is rarely wanted, then the tab's About (the developer's, 19 Dec 2026).
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get materialMenu;

  /// In the Paths tab's ⋮ menu, and the title of the sheet it opens explaining paths (the developer's, 19 Dec 2026).
  ///
  /// In en, this message translates to:
  /// **'About paths'**
  String get materialAboutPaths;

  /// A section's heading in About paths.
  ///
  /// In en, this message translates to:
  /// **'Step by step'**
  String get materialAboutPaths1Title;

  /// The section below Step by step in About paths.
  ///
  /// In en, this message translates to:
  /// **'A path leads through a topic in steps: reading, videos, questions to answer, and your flashcards and notes, in the order that makes sense.'**
  String get materialAboutPaths1;

  /// A section's heading in About paths.
  ///
  /// In en, this message translates to:
  /// **'Making one'**
  String get materialAboutPaths2Title;

  /// The section below Making one in About paths.
  ///
  /// In en, this message translates to:
  /// **'Add material › Create a path writes one step by step; paths can be imported too.'**
  String get materialAboutPaths2;

  /// A section's heading in About paths.
  ///
  /// In en, this message translates to:
  /// **'Your progress'**
  String get materialAboutPaths3Title;

  /// The section below Your progress in About paths.
  ///
  /// In en, this message translates to:
  /// **'The steps you finish count in the Study plan, which shows how far each path has come and what comes next.'**
  String get materialAboutPaths3;

  /// In the Flashcards tab's ⋮ menu, and the title of the sheet it opens explaining flashcards (the developer's, 19 Dec 2026).
  ///
  /// In en, this message translates to:
  /// **'About flashcards'**
  String get materialAboutFlashcards;

  /// A section's heading in About flashcards.
  ///
  /// In en, this message translates to:
  /// **'What they hold'**
  String get materialAboutFlashcards1Title;

  /// The section below What they hold in About flashcards.
  ///
  /// In en, this message translates to:
  /// **'Flashcards hold what you want to remember: a word, a fact, a formula. Besides front and back, there are vocabulary and character cards, multiple choice and matching.'**
  String get materialAboutFlashcards1;

  /// A section's heading in About flashcards.
  ///
  /// In en, this message translates to:
  /// **'When they come back'**
  String get materialAboutFlashcards2Title;

  /// The section below When they come back in About flashcards.
  ///
  /// In en, this message translates to:
  /// **'Study shows the cards due and a few new ones each day. How you rate a card decides when it returns: sooner when it was hard, later when it was easy.'**
  String get materialAboutFlashcards2;

  /// A section's heading in About flashcards.
  ///
  /// In en, this message translates to:
  /// **'Finding them'**
  String get materialAboutFlashcards3Title;

  /// The section below Finding them in About flashcards.
  ///
  /// In en, this message translates to:
  /// **'Browse lists every card, to search them and to edit or move several at once. Tags group cards across topics; Filter narrows the list to a tag, a kind or a status.'**
  String get materialAboutFlashcards3;

  /// In the Notes tab's ⋮ menu, and the title of the sheet it opens explaining notes (the developer's, 19 Dec 2026).
  ///
  /// In en, this message translates to:
  /// **'About notes'**
  String get materialAboutNotes;

  /// A section's heading in About notes.
  ///
  /// In en, this message translates to:
  /// **'In your own words'**
  String get materialAboutNotes1Title;

  /// The section below In your own words in About notes.
  ///
  /// In en, this message translates to:
  /// **'Notes hold what you read or worked out: text with images, formulas, code and tables.'**
  String get materialAboutNotes1;

  /// A section's heading in About notes.
  ///
  /// In en, this message translates to:
  /// **'Tied to a page'**
  String get materialAboutNotes2Title;

  /// The section below Tied to a page in About notes.
  ///
  /// In en, this message translates to:
  /// **'A note written beside a page of a file is tied to that page.'**
  String get materialAboutNotes2;

  /// A section's heading in About notes.
  ///
  /// In en, this message translates to:
  /// **'Their order'**
  String get materialAboutNotes3Title;

  /// The section below Their order in About notes.
  ///
  /// In en, this message translates to:
  /// **'Reorder puts the notes in the order you would read them in.'**
  String get materialAboutNotes3;

  /// In the Files tab's ⋮ menu, and the title of the sheet it opens explaining files (the developer's, 19 Dec 2026).
  ///
  /// In en, this message translates to:
  /// **'About files'**
  String get materialAboutFiles;

  /// A section's heading in About files.
  ///
  /// In en, this message translates to:
  /// **'To read'**
  String get materialAboutFiles1Title;

  /// The section below To read in About files.
  ///
  /// In en, this message translates to:
  /// **'Files are PDFs and Markdown documents you read in Halkyon: up to 100 MB a PDF, 20 MB any other file.'**
  String get materialAboutFiles1;

  /// A section's heading in About files.
  ///
  /// In en, this message translates to:
  /// **'How far you\'ve read'**
  String get materialAboutFiles2Title;

  /// The section below How far you've read in About files.
  ///
  /// In en, this message translates to:
  /// **'Halkyon remembers the furthest page you\'ve reached, and a reading deadline says how many pages a day keep you on time.'**
  String get materialAboutFiles2;

  /// A section's heading in About files.
  ///
  /// In en, this message translates to:
  /// **'Cards beside the page'**
  String get materialAboutFiles3Title;

  /// The section below Cards beside the page in About files.
  ///
  /// In en, this message translates to:
  /// **'Beside a page, write flashcards and notes tied to it, with screenshots of it.'**
  String get materialAboutFiles3;

  /// In the Practice tab's ⋮ menu, and the title of the sheet it opens explaining practice (the developer's, 19 Dec 2026).
  ///
  /// In en, this message translates to:
  /// **'About practice'**
  String get materialAboutPractice;

  /// A section's heading in About practice.
  ///
  /// In en, this message translates to:
  /// **'Tasks on a machine'**
  String get materialAboutPractice1Title;

  /// The section below Tasks on a machine in About practice.
  ///
  /// In en, this message translates to:
  /// **'Practice scenarios are tasks done on a computer: finish a botched merge, write a query, set up a service.'**
  String get materialAboutPractice1;

  /// A section's heading in About practice.
  ///
  /// In en, this message translates to:
  /// **'Environments'**
  String get materialAboutPractice2Title;

  /// The section below Environments in About practice.
  ///
  /// In en, this message translates to:
  /// **'An environment says what machine a scenario runs on: its system, its size and what is installed. Scenarios in topics can use the environments above them.'**
  String get materialAboutPractice2;

  /// A section's heading in About practice.
  ///
  /// In en, this message translates to:
  /// **'On a schedule'**
  String get materialAboutPractice3Title;

  /// The section below On a schedule in About practice.
  ///
  /// In en, this message translates to:
  /// **'Like flashcards, scenarios come back on a schedule: rate each once you\'ve solved it. Practise takes the day\'s new and due scenarios.'**
  String get materialAboutPractice3;

  /// The notes' tab when the filter leaves none (the developer's, 19 Dec 2026).
  ///
  /// In en, this message translates to:
  /// **'No notes match the filters.'**
  String get noteFilterNothing;

  /// The paths' tab when the filters leave none.
  ///
  /// In en, this message translates to:
  /// **'No paths match the filters.'**
  String get pathFilterNothing;

  /// The paths' filters: the part narrowing by how far a path has come.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get pathFilterProgress;

  /// A path with no step done, in the paths' filters.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get pathProgressNotStarted;

  /// A path with some steps done, not all, in the paths' filters.
  ///
  /// In en, this message translates to:
  /// **'Under way'**
  String get pathProgressUnderWay;

  /// A path with every step done, in the paths' filters.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get pathProgressDone;

  /// Sharing a course for the first time
  ///
  /// In en, this message translates to:
  /// **'Share {title} with people'**
  String courseShareTitle(String title);

  /// What sharing a course does, before it is confirmed
  ///
  /// In en, this message translates to:
  /// **'It moves with its steps and your progress into a space of its own that you own. Then invite people by their handle. The studysets its steps name stay where they are, and you can let people into those too.'**
  String get courseShareBody;

  /// A course that couldn't be shared
  ///
  /// In en, this message translates to:
  /// **'Sharing failed. The course is as it was.'**
  String get courseShareFailed;

  /// An invitation to a course
  ///
  /// In en, this message translates to:
  /// **'{inviter} wants to share a course with you'**
  String courseJoinInvites(String inviter);

  /// An invitation of the person's agent to a course
  ///
  /// In en, this message translates to:
  /// **'{inviter} wants to share a course with your agent @{agent}'**
  String courseInvitesAgent(String inviter, String agent);

  /// A shared course not arrived yet
  ///
  /// In en, this message translates to:
  /// **'A course on its way'**
  String get courseSharedArriving;

  /// What a Viewer of a course does
  ///
  /// In en, this message translates to:
  /// **'You can view and follow it.'**
  String get courseAsViewer;

  /// What an Editor of a course does
  ///
  /// In en, this message translates to:
  /// **'You can view, follow and change it.'**
  String get courseAsEditor;

  /// Joined a course
  ///
  /// In en, this message translates to:
  /// **'You joined. The course arrives in your Library with the next sync.'**
  String get courseJoinDone;

  /// An Editor of a course
  ///
  /// In en, this message translates to:
  /// **'Follows it and changes it with you.'**
  String get courseRoleEditorHint;

  /// A Viewer of a course
  ///
  /// In en, this message translates to:
  /// **'Follows it, but can\'t change it.'**
  String get courseRoleViewerHint;

  /// Leaving a course
  ///
  /// In en, this message translates to:
  /// **'It goes from your library with your progress in it. Someone has to invite you again to come back.'**
  String get courseLeaveBody;

  /// Deleting a shared course
  ///
  /// In en, this message translates to:
  /// **'It goes for good, with its steps and everyone\'s progress, from every member\'s library. The studysets its steps name stay. This can\'t be undone.'**
  String get courseDeleteBody;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'en':
      {
        switch (locale.countryCode) {
          case 'GB':
            return AppLocalizationsEnGb();
          case 'US':
            return AppLocalizationsEnUs();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
