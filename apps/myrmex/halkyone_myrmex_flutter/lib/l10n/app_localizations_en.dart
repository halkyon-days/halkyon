// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Myrmex';

  @override
  String get launchProduct => 'Myrmex';

  @override
  String get instanceFirstStartSubtitle =>
      'Choose the instance to keep your tasks on. Someone runs each one; you can add others later.';

  @override
  String get accountTitle => 'Account';

  @override
  String get accountDeleteMessage =>
      'Your account is deleted on the server and on all your devices. This can\'t be undone.';

  @override
  String get aboutTitle => 'About Myrmex';

  @override
  String get shellTabToday => 'Today';

  @override
  String get shellTabUpcoming => 'Upcoming';

  @override
  String get shellTabInbox => 'Inbox';

  @override
  String todayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$_temp0';
  }

  @override
  String get browseProfile => 'Profile';

  @override
  String get browseProfileHint =>
      'Your account, how you sign in and your public profile';

  @override
  String get shellTabBrowse => 'Browse';

  @override
  String get settingsTitle => 'Settings';

  @override
  String settingsVersion(String version, String build) {
    return 'Version $version (build $build)';
  }

  @override
  String get clear => 'Clear';

  @override
  String get colorLabel => 'Colour';

  @override
  String get dateTitle => 'Date';

  @override
  String get dateNextWeek => 'Next week';

  @override
  String get dateWeekend => 'This weekend';

  @override
  String get datePick => 'Pick a day';

  @override
  String get dateTime => 'Time';

  @override
  String get dateNone => 'No date';

  @override
  String get dateNoneYet => 'No date';

  @override
  String get dayToday => 'Today';

  @override
  String get dayTomorrow => 'Tomorrow';

  @override
  String get dayYesterday => 'Yesterday';

  @override
  String dayHeadingNamed(String date, String name) {
    return '$date · $name';
  }

  @override
  String deadlineOn(String day) {
    return 'Deadline $day';
  }

  @override
  String get deadlineNone => 'No deadline';

  @override
  String get keysMissing =>
      'This device can\'t save: it doesn\'t hold your account\'s keys. Sign in with your password or recovery phrase to add them.';

  @override
  String get tasksNotSaved =>
      'That wasn\'t saved, so your tasks are as they were. Try again.';

  @override
  String get filtersLabelsTitle => 'Filters & labels';

  @override
  String get filtersLabelsHint => 'Views of your tasks, kept';

  @override
  String get filtersTitle => 'My filters';

  @override
  String get filtersNone => 'No filters yet.';

  @override
  String get filterAdd => 'New filter';

  @override
  String get filterEdit => 'Edit filter';

  @override
  String get filterDelete => 'Delete filter';

  @override
  String get filterDeleteTitle => 'Delete the filter?';

  @override
  String get filterName => 'Name';

  @override
  String get filterDescription => 'Description';

  @override
  String get filterQuery => 'Query';

  @override
  String get filterQueryHint => 'today & p1';

  @override
  String get filterFavorite => 'Add to favourites';

  @override
  String get filterUnfavorite => 'Remove from favourites';

  @override
  String get filterPreviewEmpty => 'Nothing matches yet.';

  @override
  String get filterNothing => 'No tasks in this filter at the moment.';

  @override
  String get filterHelp =>
      'today, tomorrow, overdue, no date, 7 days, p1 to p4, #Project, ##Project with its sub-projects, /Section, @label, search: word. Combine them with & (and), | (or), ! (not) and parentheses; * stands for anything in a name.';

  @override
  String get filterMenu => 'Filter menu';

  @override
  String get labelMenu => 'Label menu';

  @override
  String get labelNothing => 'No open tasks have this label.';

  @override
  String get labelEditEntry => 'Edit label';

  @override
  String filterMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks match',
      one: '1 task matches',
    );
    return '$_temp0';
  }

  @override
  String filterNotRead(String near) {
    return 'Not understood near “$near”';
  }

  @override
  String get filterNotReadEnd => 'This query ends too soon';

  @override
  String get commentShowAll => 'Show all';

  @override
  String get commentReact => 'Add a reaction';

  @override
  String commentReactionRemove(String emoji) {
    return 'Remove $emoji';
  }

  @override
  String get commentNone => 'Add relevant notes, links or anything else here.';

  @override
  String get emojiSearch => 'Search emoji';

  @override
  String get emojiNone => 'No emoji found';

  @override
  String get emojiRecent => 'Recently used';

  @override
  String get emojiSmileys => 'Smileys & people';

  @override
  String get emojiAnimals => 'Animals & nature';

  @override
  String get emojiFoods => 'Food & drink';

  @override
  String get emojiActivities => 'Activities';

  @override
  String get emojiTravel => 'Travel & places';

  @override
  String get emojiObjects => 'Objects';

  @override
  String get emojiSymbols => 'Symbols';

  @override
  String get emojiFlags => 'Flags';

  @override
  String get commentsTitle => 'Comments';

  @override
  String get commentAdd => 'Add a comment';

  @override
  String get commentSend => 'Send comment';

  @override
  String get commentMenu => 'Comment menu';

  @override
  String get commentFormerMember => 'Former member';

  @override
  String get commentWriterUnknown => 'Writer unconfirmed';

  @override
  String get noticesChannel => 'Shared projects';

  @override
  String noticeAssigned(String name) {
    return '$name assigned this to you';
  }

  @override
  String noticeComment(String name, String text) {
    return '$name: $text';
  }

  @override
  String get noticeSomeone => 'Someone';

  @override
  String get commentEdit => 'Edit comment';

  @override
  String get commentCopy => 'Copy text';

  @override
  String get commentDelete => 'Delete comment';

  @override
  String get commentDeleteTitle => 'Delete the comment?';

  @override
  String commentEdited(String when) {
    return '$when, edited';
  }

  @override
  String get reportingTitle => 'Reporting';

  @override
  String get reportingHint => 'Goals, streaks and what you\'ve done';

  @override
  String get reportingDaily => 'Daily';

  @override
  String get reportingWeekly => 'Weekly';

  @override
  String get reportingHistory => 'History';

  @override
  String get reportingLast7Days => 'Done in the last 7 days';

  @override
  String get reportingLast4Weeks => 'Done in the last 4 weeks';

  @override
  String get historyProject => 'Project';

  @override
  String get historyAllProjects => 'All projects';

  @override
  String get historyNothing => 'Nothing done yet.';

  @override
  String get goalsDaily => 'Tasks a day';

  @override
  String get goalsWeekly => 'Tasks a week';

  @override
  String get goalsDaysOff => 'Days off';

  @override
  String get goalsVacation => 'Vacation';

  @override
  String get goalsVacationHint => 'Streaks wait until you\'re back';

  @override
  String get goalsEdit => 'Edit goals';

  @override
  String get goalsDailyTitle => 'Daily goal';

  @override
  String get goalsWeeklyTitle => 'Weekly goal';

  @override
  String get goalsDailyStreak => 'Daily streak';

  @override
  String get goalsWeeklyStreak => 'Weekly streak';

  @override
  String get goalsOnVacation => 'On vacation';

  @override
  String goalsProgress(int done, int goal) {
    return '$done of $goal tasks';
  }

  @override
  String goalsLongest(String length, String from, String to) {
    return 'Longest: $length ($from to $to)';
  }

  @override
  String goalsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String goalsWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String reportingTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$_temp0';
  }

  @override
  String goalsReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return 'Daily goal reached: $_temp0 done today.';
  }

  @override
  String get labelsTitle => 'Labels';

  @override
  String get labelsNone => 'No labels yet.';

  @override
  String get labelsNoneSet => 'No labels';

  @override
  String labelsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count labels',
      one: '1 label',
    );
    return '$_temp0';
  }

  @override
  String get labelAdd => 'New label';

  @override
  String get labelEdit => 'Edit label';

  @override
  String get labelDelete => 'Delete label';

  @override
  String get labelDeleteTitle => 'Delete the label?';

  @override
  String labelDeleteMessage(String name) {
    return '\"$name\" is taken off every task that has it.';
  }

  @override
  String get nameLabel => 'Name';

  @override
  String get save => 'Save';

  @override
  String get overdue => 'Overdue';

  @override
  String get reschedule => 'Reschedule';

  @override
  String get priorityTitle => 'Priority';

  @override
  String get priority1 => 'Priority 1';

  @override
  String get priority2 => 'Priority 2';

  @override
  String get priority3 => 'Priority 3';

  @override
  String get priority4 => 'No priority';

  @override
  String get projectsTitle => 'Projects';

  @override
  String get projectsNone => 'No projects of your own yet.';

  @override
  String get projectAdd => 'Add project';

  @override
  String get projectEdit => 'Edit project';

  @override
  String get projectDelete => 'Delete project';

  @override
  String get projectDeleteTitle => 'Delete the project?';

  @override
  String get projectExport => 'Export project';

  @override
  String get projectExporting => 'Exporting…';

  @override
  String get projectExportFileMissing =>
      'Some files attached in this project aren\'t on this device and can\'t be downloaded now. Try again once you\'re online.';

  @override
  String get projectExportFailed => 'The project couldn\'t be exported.';

  @override
  String get projectImport => 'Import a project';

  @override
  String get projectImportHint =>
      'From a file exported in Myrmex: a project, or everything, beside your own';

  @override
  String get projectImportFileType => 'Myrmex project';

  @override
  String get projectImporting => 'Importing…';

  @override
  String projectImported(String name) {
    return '\"$name\" imported';
  }

  @override
  String get projectImportNotAnArchive =>
      'This file isn\'t a project exported from Myrmex.';

  @override
  String get projectImportUnreadable =>
      'This project was exported by a newer version of Myrmex, or the file is damaged. Nothing was imported.';

  @override
  String get projectImportFileMissing =>
      'A file attached in this project is missing from the export, or was changed. Nothing was imported.';

  @override
  String get projectImportFailed =>
      'The project couldn\'t be imported. Nothing was changed.';

  @override
  String get projectExportAll => 'Export everything';

  @override
  String get projectExportAllHint =>
      'Every project and the Inbox in one file, to import again: a backup, or a move to another account';

  @override
  String projectExportedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects',
      one: '1 project',
    );
    return 'Exported $_temp0.';
  }

  @override
  String projectExportedAllWithInbox(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects',
      one: '1 project',
    );
    return 'Exported $_temp0 and the Inbox.';
  }

  @override
  String projectExportAllLeftOut(String names) {
    return 'Left out, as files attached in them aren\'t on this device and can\'t be downloaded now: $names. Export them again once you\'re online.';
  }

  @override
  String get projectExportAllFailed => 'Your projects couldn\'t be exported.';

  @override
  String projectImportedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects',
      one: '1 project',
    );
    return 'Imported $_temp0.';
  }

  @override
  String projectImportedAllWithInbox(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects',
      one: '1 project',
    );
    return 'Imported $_temp0 and the Inbox.';
  }

  @override
  String projectImportStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects imported before stay',
      one: '1 project imported before stays',
    );
    return 'The import stopped: $_temp0, the one under way was taken back.';
  }

  @override
  String projectDeleteMessage(String name) {
    return '\"$name\" is deleted with its sections and tasks, on all your devices.';
  }

  @override
  String get projectInheritColor => 'Same colour as its parent';

  @override
  String get projectParent => 'Parent project';

  @override
  String get projectNoParent => 'No parent';

  @override
  String get projectFavorite => 'Favourite';

  @override
  String get favoritesTitle => 'Favourites';

  @override
  String get projectSubProjectsHide => 'Hide sub-projects';

  @override
  String get projectSubProjectsShow => 'Show sub-projects';

  @override
  String projectDeleteWithSubProjects(String name, String subProjects) {
    return '\"$name\" is deleted with its sub-projects $subProjects, and their sections and tasks, on all your devices.';
  }

  @override
  String get projectEmptyTitle => 'Nothing to do here';

  @override
  String get projectEmptyHint => 'Add a task with the + button.';

  @override
  String get projectGone => 'This project was deleted.';

  @override
  String get projectMenu => 'More';

  @override
  String get projectPickTitle => 'Project';

  @override
  String get sectionAdd => 'Add section';

  @override
  String get sectionEdit => 'Rename section';

  @override
  String get sectionDelete => 'Delete section';

  @override
  String get sectionDeleteTitle => 'Delete the section?';

  @override
  String sectionDeleteMessage(String name) {
    return '\"$name\" is deleted with its tasks.';
  }

  @override
  String get sectionMenu => 'Section';

  @override
  String get subTasks => 'Sub-tasks';

  @override
  String subTasksDone(int done, int count) {
    return 'Sub-tasks $done/$count';
  }

  @override
  String get subTaskAdd => 'Add sub-task';

  @override
  String get taskTitle => 'Task';

  @override
  String get taskAddTitle => 'Add task';

  @override
  String get taskAdd => 'Add';

  @override
  String taskAddOn(String day) {
    return 'Add a task on $day';
  }

  @override
  String get taskTitleHint => 'Task name';

  @override
  String get taskDescription => 'Description';

  @override
  String get taskDescriptionHint => 'Description';

  @override
  String get taskComplete => 'Mark as done';

  @override
  String get taskReopen => 'Mark as not done';

  @override
  String get taskCompleted => 'Task done';

  @override
  String get taskDelete => 'Delete task';

  @override
  String get taskDeleteTitle => 'Delete the task?';

  @override
  String taskDeleteMessage(String title) {
    return '\"$title\" is deleted on all your devices.';
  }

  @override
  String taskDeleteWithSubTasks(String title, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sub-tasks',
      one: 'sub-task',
    );
    return '\"$title\" is deleted with its $_temp0, on all your devices.';
  }

  @override
  String get taskGone => 'This task was deleted.';

  @override
  String get todayEmptyTitle => 'Nothing due today';

  @override
  String get todayEmptyHint =>
      'Tasks dated today, and those overdue, show here.';

  @override
  String lockedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items don\'t open on this device.',
      one: '1 item doesn\'t open on this device.',
    );
    return '$_temp0';
  }

  @override
  String get inboxMissingTitle => 'No Inbox yet';

  @override
  String get inboxMissingHint =>
      'Your Inbox comes with the next sync, or once this device holds your account\'s keys.';

  @override
  String get repeatTitle => 'Repeat';

  @override
  String get repeatNone => 'Doesn\'t repeat';

  @override
  String get repeatCustom => 'Custom';

  @override
  String repeatEveryDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count days',
      one: 'Every day',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count weeks',
      one: 'Every week',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count months',
      one: 'Every month',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryYear(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count years',
      one: 'Every year',
    );
    return '$_temp0';
  }

  @override
  String get repeatWeekdays => 'Every weekday';

  @override
  String repeatOn(String rule, String on) {
    return '$rule on $on';
  }

  @override
  String repeatMonthDay(int day) {
    return 'day $day';
  }

  @override
  String repeatMonthWeek(String nth, String weekday) {
    String _temp0 = intl.Intl.selectLogic(
      nth,
      {
        '1': 'first',
        '2': 'second',
        '3': 'third',
        '4': 'fourth',
        'other': 'last',
      },
    );
    return 'the $_temp0 $weekday';
  }

  @override
  String repeatFromCompletion(String rule) {
    return '$rule, from when it\'s done';
  }

  @override
  String repeatUntil(String rule, String day) {
    return '$rule, until $day';
  }

  @override
  String repeatLeft(String rule, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more times',
      one: 'once more',
      zero: 'this time only',
    );
    return '$rule, $_temp0';
  }

  @override
  String get repeatEvery => 'Every';

  @override
  String get repeatUnitDays => 'Days';

  @override
  String get repeatUnitWeeks => 'Weeks';

  @override
  String get repeatUnitMonths => 'Months';

  @override
  String get repeatUnitYears => 'Years';

  @override
  String get repeatCountFromCompletion => 'Count from when it\'s done';

  @override
  String get repeatCountFromCompletionHint =>
      'Not from its date: done late, it comes again as long after.';

  @override
  String get repeatEnds => 'Ends';

  @override
  String get repeatEndsNever => 'Never';

  @override
  String get repeatEndsOn => 'On a day';

  @override
  String repeatEndsAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'After $count times',
      one: 'After once',
    );
    return '$_temp0';
  }

  @override
  String get remindersTitle => 'Reminders';

  @override
  String get remindersNone => 'No reminders';

  @override
  String get reminderAtTime => 'At its time';

  @override
  String reminderMinutesBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes before',
      one: '1 minute before',
    );
    return '$_temp0';
  }

  @override
  String reminderHoursBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours before',
      one: '1 hour before',
    );
    return '$_temp0';
  }

  @override
  String reminderDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days before',
      one: '1 day before',
    );
    return '$_temp0';
  }

  @override
  String reminderDue(String time) {
    return 'Due at $time';
  }

  @override
  String get remindersChannel => 'Task reminders';

  @override
  String get remindersNotAllowed =>
      'Notifications are off for Myrmex: reminders show once you allow them in the system\'s settings.';

  @override
  String get remindersOnThisDevice =>
      'Reminders come on each of your devices that opens your tasks.';

  @override
  String get reminderBody => 'Reminder';

  @override
  String get remindersAtTimes => 'At a time of their own';

  @override
  String get reminderAddTime => 'Remind at a time';

  @override
  String get reminderRemove => 'Remove the reminder';

  @override
  String get durationTitle => 'Duration';

  @override
  String get durationNone => 'No duration';

  @override
  String durationHours(int hours) {
    return '$hours h';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get weekPrevious => 'Previous week';

  @override
  String get weekNext => 'Following week';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchHint => 'Search tasks and projects';

  @override
  String get searchEmpty =>
      'Find a task by the words in its title, its description or its labels. Search runs on this device: your instance can\'t read your tasks.';

  @override
  String searchNone(String query) {
    return 'Nothing found for “$query”.';
  }

  @override
  String get searchProjects => 'Projects';

  @override
  String get searchTasks => 'Tasks';

  @override
  String get taskMore => 'Task options';

  @override
  String get taskAdded => 'Task added';

  @override
  String get taskAddedOpen => 'Open';

  @override
  String taskAddedOn(String when) {
    return 'Added on $when';
  }

  @override
  String get taskDuplicate => 'Duplicate';

  @override
  String get taskDuplicated => 'Task duplicated';

  @override
  String get subTasksHideDone => 'Hide done sub-tasks';

  @override
  String get subTasksShowDone => 'Show done sub-tasks';

  @override
  String get taskPath => 'Where the task is';

  @override
  String get weekToday => 'Back to today';

  @override
  String get monthPrevious => 'Previous month';

  @override
  String get monthNext => 'Following month';

  @override
  String get monthShow => 'Show the whole month';

  @override
  String get monthHide => 'Show one week';

  @override
  String get selectTasks => 'Select tasks';

  @override
  String selectionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks selected',
      one: '1 task selected',
      zero: 'Select tasks',
    );
    return '$_temp0';
  }

  @override
  String get selectionEnd => 'Stop selecting';

  @override
  String get selectionDate => 'Date';

  @override
  String get selectionMove => 'Move to';

  @override
  String get selectionLabels => 'Labels';

  @override
  String get selectionPriority => 'Priority';

  @override
  String get selectionMore => 'More';

  @override
  String selectionDelete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count tasks',
      one: 'Delete 1 task',
    );
    return '$_temp0';
  }

  @override
  String get selectionDeleteTitle => 'Delete the tasks?';

  @override
  String selectionDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count tasks are deleted with their sub-tasks, on all your devices.',
      one: '1 task is deleted with its sub-tasks, on all your devices.',
    );
    return '$_temp0';
  }

  @override
  String selectionDuplicate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Duplicate $count tasks',
      one: 'Duplicate 1 task',
    );
    return '$_temp0';
  }

  @override
  String selectionComplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Complete $count tasks',
      one: 'Complete 1 task',
    );
    return '$_temp0';
  }

  @override
  String get selectionDeadline => 'Deadline';

  @override
  String tasksCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks done',
      one: 'Task done',
    );
    return '$_temp0';
  }

  @override
  String get swipeSelect => 'Select';

  @override
  String get swipeDate => 'Date';

  @override
  String get tasksMenu => 'More';

  @override
  String get quickAddMore => 'More';

  @override
  String get quickAddAttachment => 'Attachment';

  @override
  String quickAddAttachmentRemove(String name) {
    return 'Remove $name';
  }

  @override
  String get quickAddSpeak => 'Dictate the task';

  @override
  String get quickAddStopListening => 'Stop listening';

  @override
  String get quickAddSpeechUnavailable =>
      'This device can\'t listen now. Check that the app may use the microphone and that speech recognition is on.';

  @override
  String get deadlineTitle => 'Deadline';

  @override
  String get orderChanged => 'Order changed';

  @override
  String get addTaskCancel => 'Drop here to cancel';

  @override
  String taskMovedTo(String day) {
    return 'Moved to $day';
  }

  @override
  String get display => 'Display';

  @override
  String get displayCompleted => 'Completed tasks';

  @override
  String get displaySort => 'Sort';

  @override
  String get displayGrouping => 'Grouping';

  @override
  String get displaySorting => 'Sorting';

  @override
  String get displayFilter => 'Filter';

  @override
  String get displayDeadline => 'Deadline';

  @override
  String get displayLabel => 'Label';

  @override
  String get displayReset => 'Reset all';

  @override
  String get displayDone => 'Done';

  @override
  String get displayAll => 'All';

  @override
  String get displayAny => 'Any';

  @override
  String get groupingNone => 'None';

  @override
  String get groupingDate => 'Date';

  @override
  String get groupingDeadline => 'Deadline';

  @override
  String get groupingAdded => 'Added date';

  @override
  String get groupingPriority => 'Priority';

  @override
  String get groupingLabel => 'Label';

  @override
  String get sortingManual => 'Manual';

  @override
  String get sortingName => 'Name';

  @override
  String get sortingDate => 'Date';

  @override
  String get sortingDeadline => 'Deadline';

  @override
  String get sortingAdded => 'Added date';

  @override
  String get sortingPriority => 'Priority';

  @override
  String get rangeToday => 'Today';

  @override
  String get rangeThisWeek => 'This week';

  @override
  String get rangeNext7 => 'Next 7 days';

  @override
  String get rangeThisMonth => 'This month';

  @override
  String get rangeNext30 => 'Next 30 days';

  @override
  String get rangeNoDate => 'No date';

  @override
  String get rangeNoDeadline => 'No deadline';

  @override
  String get viewNothingTitle => 'Nothing matches';

  @override
  String get viewNothingHint =>
      'This view\'s filters leave out every task here. Display changes them.';

  @override
  String get displaySave => 'Save';

  @override
  String get displayCancel => 'Cancel';

  @override
  String get groupNoLabel => 'No label';

  @override
  String get layoutTitle => 'Layout';

  @override
  String get layoutList => 'List';

  @override
  String get taskColumnDescription => 'Description';

  @override
  String get taskColumnCreated => 'Created';

  @override
  String get tableColumns => 'Columns';

  @override
  String get tableDetails => 'Task details';

  @override
  String get tableSubTasks => 'Sub-tasks';

  @override
  String get tableReminders => 'Reminders';

  @override
  String get tableFilter => 'Filter';

  @override
  String get tableSortUp => 'Sort ascending';

  @override
  String get tableSortDown => 'Sort descending';

  @override
  String get tableMoveLeft => 'Move left';

  @override
  String get tableMoveRight => 'Move right';

  @override
  String get tableHide => 'Hide column';

  @override
  String get layoutTable => 'Table';

  @override
  String get taskColumnTask => 'Task';

  @override
  String get taskColumnDate => 'Date';

  @override
  String get taskColumnDeadline => 'Deadline';

  @override
  String get layoutBoard => 'Board';

  @override
  String get boardNoSection => '(No section)';

  @override
  String get layoutCalendar => 'Calendar';

  @override
  String get displayOccurrences => 'Future occurrences';

  @override
  String get calendarNoDate => 'No date';

  @override
  String get calendarNoDateEmpty => 'Every task here has a date';

  @override
  String get calendarNoDateHint =>
      'Tasks of this project without a date show here.';

  @override
  String get taskLater => 'A later time of a repeating task';

  @override
  String get sortingSmart => 'Smart';

  @override
  String get layoutAgenda => 'Agenda';

  @override
  String get layoutThreeDay => '3-day';

  @override
  String get displayColoring => 'Colouring';

  @override
  String get coloringProject => 'Project';

  @override
  String get allDay => 'All day';

  @override
  String get daysPrevious => 'Earlier days';

  @override
  String get daysNext => 'Later days';

  @override
  String get settingsTasks => 'Tasks';

  @override
  String get weekStartTitle => 'Start the week on';

  @override
  String get weekStartLanguage => 'As the language has it';

  @override
  String get resetSubTasksTitle => 'Reset sub-tasks';

  @override
  String get resetSubTasksHint =>
      'Open them again when a recurring task is done';

  @override
  String get completionSoundTitle => 'Sound when done';

  @override
  String get completionSoundHint => 'A short chime as a task is marked done';

  @override
  String get automaticReminderTitle => 'Automatic reminder';

  @override
  String get automaticReminderHint =>
      'For a task given a time, unless it has reminders of its own';

  @override
  String get automaticReminderNone => 'None';

  @override
  String get snoozeTitle => 'When snoozed';

  @override
  String snoozeMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String reminderSnooze(int count) {
    return 'Snooze $count min';
  }

  @override
  String get notificationsOffTitle => 'Notifications are off';

  @override
  String get notificationsOffHint =>
      'Reminders can\'t show until Myrmex may notify you.';

  @override
  String get notificationsOffHintBrowser =>
      'Reminders can\'t show until this site may notify you: allow it in the browser\'s settings for this site.';

  @override
  String get remindersInBrowser =>
      'In a browser, reminders come only while Myrmex is open in a tab.';

  @override
  String get notificationsTurnOn => 'Turn on';

  @override
  String monthMore(int count) {
    return '$count more';
  }

  @override
  String get dayHeadingPattern => 'EEEE, d MMM';

  @override
  String get overdueHide => 'Hide what is overdue';

  @override
  String get overdueShow => 'Show what is overdue';

  @override
  String get paneResize => 'Resize';

  @override
  String planButton(int count) {
    return 'Plan: $count';
  }

  @override
  String get planTitle => 'Plan';

  @override
  String get planShow => 'Show the Plan';

  @override
  String get planHide => 'Hide the Plan';

  @override
  String get planNoDate => 'No date';

  @override
  String get planToPlan => 'To plan';

  @override
  String get planTimeBlocked => 'Time-blocked';

  @override
  String get planEmpty => 'Nothing to plan';

  @override
  String get planDropHint => 'Drop here to take its time away';

  @override
  String planGroupHide(String group) {
    return 'Hide $group';
  }

  @override
  String planGroupShow(String group) {
    return 'Show $group';
  }

  @override
  String get planAllProjects => 'All projects';

  @override
  String planProjectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count projects',
      one: '1 project',
    );
    return '$_temp0';
  }

  @override
  String get planFilterTitle => 'Filter by project';

  @override
  String get locationTitle => 'Location';

  @override
  String get locationAdd => 'Add location';

  @override
  String get locationWhere => 'Where';

  @override
  String get locationAnyOf => 'Any of these';

  @override
  String get locationSearchHint => 'City or district, then the name';

  @override
  String get locationSearchAny => 'Search for a place';

  @override
  String locationSearchFor(String query) {
    return 'Search for “$query”';
  }

  @override
  String get locationSearchUnavailable =>
      'Search isn\'t available here. Move the map and tap to place a pin.';

  @override
  String get locationSearchFailed => 'The search didn\'t work. Try again.';

  @override
  String get locationNoResults => 'Nothing found';

  @override
  String get locationRecent => 'Recent';

  @override
  String get locationNearby => 'Or choose a nearby place';

  @override
  String get locationNearbyFailed => 'Couldn\'t look up what\'s around here';

  @override
  String get locationTryAgain => 'Try again';

  @override
  String get locationPickHint => 'Zoom in and move the map to a spot';

  @override
  String get locationNorth => 'Point north';

  @override
  String locationKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'city': 'City',
        'town': 'Town',
        'village': 'Village',
        'hamlet': 'Hamlet',
        'isolated_dwelling': 'Isolated dwelling',
        'locality': 'Locality',
        'suburb': 'District',
        'neighbourhood': 'Neighbourhood',
        'residential': 'Street',
        'house': 'Address',
        'supermarket': 'Supermarket',
        'convenience': 'Shop',
        'bakery': 'Bakery',
        'butcher': 'Butcher',
        'chemist': 'Chemist',
        'pharmacy': 'Pharmacy',
        'doctors': 'Doctor',
        'dentist': 'Dentist',
        'hospital': 'Hospital',
        'restaurant': 'Restaurant',
        'cafe': 'Café',
        'fast_food': 'Fast food',
        'bar': 'Bar',
        'pub': 'Pub',
        'fuel': 'Petrol station',
        'bank': 'Bank',
        'post_office': 'Post office',
        'school': 'School',
        'kindergarten': 'Nursery',
        'library': 'Library',
        'station': 'Station',
        'bus_stop': 'Bus stop',
        'hotel': 'Hotel',
        'park': 'Park',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String get locationZoomIn => 'Zoom in';

  @override
  String get locationZoomOut => 'Zoom out';

  @override
  String get locationPin => 'Pinned place';

  @override
  String get locationName => 'Name';

  @override
  String get locationMine => 'My position';

  @override
  String get locationRemindNone => 'No reminder';

  @override
  String get locationRemindArrive => 'On arriving';

  @override
  String get locationRemindLeave => 'On leaving';

  @override
  String get locationRemove => 'Remove';

  @override
  String get locationWatching => 'Watching your places';

  @override
  String get locationWatchingChannel => 'Places watched';

  @override
  String get locationAccessTitle => 'Allow location all the time';

  @override
  String get locationAccessHint =>
      'To remind you when you arrive or leave, Myrmex needs your position while it is closed too. It stays on this device. Next, choose “Allow all the time”.';

  @override
  String get locationAccessGo => 'Continue';

  @override
  String get locationOffTitle => 'Location is off for reminders';

  @override
  String get locationOffHint =>
      'Reminders at a place need “Allow all the time”.';

  @override
  String locationArrived(String name) {
    return 'You\'re at $name';
  }

  @override
  String locationLeft(String name) {
    return 'You\'ve left $name';
  }

  @override
  String get tasksDeleteCompleted => 'Delete completed tasks';

  @override
  String tasksCompletedDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count completed tasks deleted',
      one: '1 completed task deleted',
    );
    return '$_temp0';
  }

  @override
  String get projectCalendarTitle => 'Linked calendar';

  @override
  String get projectCalendarAddress => 'Calendar address (iCal)';

  @override
  String get projectCalendarHelp =>
      'Its events show beside this project\'s tasks, read-only. Each of your devices fetches it itself.';

  @override
  String get projectCalendarHelpBrowser =>
      'Its events show beside this project\'s tasks in the apps. A browser may not fetch other sites\' calendars.';

  @override
  String get projectCalendarInvalid =>
      'An address starting with https:// or webcal://';

  @override
  String eventFromCalendar(String project) {
    return 'From $project\'s calendar';
  }

  @override
  String get weatherTitle => 'Weather';

  @override
  String get weatherNeedDry => 'Dry';

  @override
  String get weatherNeedSunny => 'Sunny';

  @override
  String get weatherNeedCalm => 'Calm';

  @override
  String get weatherTemperature => 'Temperature';

  @override
  String get weatherAnyTemperature => 'Any';

  @override
  String get weatherNotFreezing => 'Not freezing';

  @override
  String get weatherWarm => 'Warm';

  @override
  String get weatherOwnRange => 'From … to …';

  @override
  String get weatherFromLabel => 'From';

  @override
  String get weatherToLabel => 'To';

  @override
  String weatherFrom(String degrees) {
    return 'from $degrees °C';
  }

  @override
  String weatherUpTo(String degrees) {
    return 'up to $degrees °C';
  }

  @override
  String weatherBetween(String low, String high) {
    return '$low–$high °C';
  }

  @override
  String get weatherDone => 'Done';

  @override
  String get weatherFits => 'The forecast fits';

  @override
  String weatherDoesNotFit(String missed) {
    return 'The forecast doesn\'t fit: $missed';
  }

  @override
  String weatherMiss(String need) {
    String _temp0 = intl.Intl.selectLogic(
      need,
      {
        'dry': 'rain',
        'sunny': 'clouds',
        'temperature': 'temperature',
        'calm': 'wind',
        'other': 'weather',
      },
    );
    return '$_temp0';
  }

  @override
  String weatherConditions(String conditions) {
    String _temp0 = intl.Intl.selectLogic(
      conditions,
      {
        'clear': 'Clear',
        'partlyCloudy': 'Partly cloudy',
        'cloudy': 'Overcast',
        'fog': 'Fog',
        'drizzle': 'Drizzle',
        'rain': 'Rain',
        'freezingRain': 'Freezing rain',
        'snow': 'Snow',
        'rainShowers': 'Showers',
        'snowShowers': 'Snow showers',
        'thunderstorm': 'Thunderstorm',
        'other': 'Weather',
      },
    );
    return '$_temp0';
  }

  @override
  String get weatherFittingDays => 'Days the weather fits';

  @override
  String get weatherNoFittingDay => 'No day of the forecast fits';

  @override
  String get weatherSettings => 'Weather';

  @override
  String get weatherPlace => 'Place of the forecast';

  @override
  String get weatherPlaceNone => 'None: each task\'s own place';

  @override
  String get weatherPlaceHelp =>
      'Days show this place\'s forecast, and tasks tied to the weather are judged by it. Your device\'s location is never used for it.';

  @override
  String get weatherPlaceRemove => 'Remove the place';

  @override
  String get weatherOff => 'This instance gives no forecasts.';

  @override
  String get weatherBy => 'Weather data by Open-Meteo.com';

  @override
  String get attachmentAdd => 'Attach files';

  @override
  String get attachmentAnyFile => 'Any file';

  @override
  String attachmentTooLarge(String name) {
    return '$name is larger than 100 MB.';
  }

  @override
  String get attachmentPickFailed => 'Files can\'t be picked right now.';

  @override
  String attachmentNotAdded(String name) {
    return '$name wasn\'t attached.';
  }

  @override
  String get attachmentDownload => 'Download';

  @override
  String get attachmentUnavailable =>
      'This file can\'t be fetched right now. Are you online?';

  @override
  String get attachmentSave => 'Save a copy';

  @override
  String get attachmentRemove => 'Remove';

  @override
  String get attachmentRemoveTitle => 'Remove this file?';

  @override
  String get attachmentMenu => 'File options';

  @override
  String attachmentSizeKb(int size) {
    return '$size KB';
  }

  @override
  String attachmentSizeMb(String size) {
    return '$size MB';
  }

  @override
  String sharingInvites(String inviter) {
    return '$inviter wants to share a project with you';
  }

  @override
  String sharingInvitesAgent(String inviter, String agent) {
    return '$inviter wants to share a project with your agent @$agent';
  }

  @override
  String get sharingArriving => 'A project on its way';

  @override
  String get sharingAsEditor =>
      'You can view it, add and change its tasks, and comment.';

  @override
  String get sharingAsViewer => 'You can view it.';

  @override
  String get sharingJoined =>
      'You joined. The project arrives in Browse with the next sync.';

  @override
  String get sharingRoleEditorHint => 'Changes its tasks with you.';

  @override
  String get sharingRoleViewerHint => 'Sees it, but can\'t change it.';

  @override
  String get sharingLeaveBody =>
      'It goes from your projects. Someone has to invite you again to come back.';

  @override
  String get sharingDeleteBody =>
      'It goes for good, with all its tasks, comments and files, from every member\'s projects. This can\'t be undone.';

  @override
  String get sharingRefusedUnavailable =>
      'Your instance doesn\'t share projects.';

  @override
  String get projectShare => 'Share';

  @override
  String shareTitle(String name) {
    return 'Share $name';
  }

  @override
  String get sharePeople => 'People';

  @override
  String sharePartOf(String name) {
    return 'Part of $name, which is shared with these people:';
  }

  @override
  String get sharePeopleIntro =>
      'Plan it and get it done together. The people you invite see it as you do; it is sealed for them alone.';

  @override
  String get shareWithPeople => 'Share with people';

  @override
  String shareWithPeopleTitle(String name) {
    return 'Share $name with people';
  }

  @override
  String get shareWithPeopleBody =>
      'It moves with its sub-projects, sections, tasks, comments and files into a space of its own that you own, at the top of your projects. Then invite people by their handle or email address. Your labels, reminders and favourites stay yours.';

  @override
  String get shareWithPeopleConfirm => 'Share';

  @override
  String get shareSharing => 'Sharing…';

  @override
  String get shareRefusedInbox =>
      'Your Inbox is yours alone and can\'t be shared.';

  @override
  String get shareRefusedKeys =>
      'This device doesn\'t hold your account\'s keys. Sign in with your password first.';

  @override
  String get shareRefusedFileMissing =>
      'A file attached in it isn\'t on this device. Open it once while online, then try again.';

  @override
  String get shareRefusedUnreached =>
      'Your instance couldn\'t be reached. Try again once you\'re online.';

  @override
  String get shareFailed => 'Sharing failed. The project is as it was.';

  @override
  String get projectSharedMark => 'Shared';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get notificationsNone => 'Nothing new';

  @override
  String get notificationsNoneHint =>
      'Invitations and projects shared with you show here.';

  @override
  String get projectMoveIntoShared =>
      'A project can\'t go into a shared one. Share it on its own instead.';

  @override
  String get projectMoveOutOfShared =>
      'A project can\'t leave the shared project it is in.';

  @override
  String get taskMoveFileMissing =>
      'A file attached to it isn\'t on this device. Open it once while online, then move it again.';

  @override
  String taskAssignedTo(String name) {
    return 'Assigned to $name';
  }

  @override
  String get taskAssign => 'Assign';

  @override
  String get taskAssignTitle => 'Assign to';

  @override
  String get taskAssignNobody => 'Nobody';

  @override
  String taskAssignYou(String name) {
    return '$name (you)';
  }

  @override
  String get taskAssignNoMembers =>
      'Nobody else can be assigned yet. Members show here once they joined and were read online.';

  @override
  String get projectViewOnly =>
      'You can view this project, not change it. Your reminders and labels on its tasks are your own.';

  @override
  String get displayAssignee => 'Assigned to';

  @override
  String get assigneeMe => 'Me';

  @override
  String get assigneeMeAndUnassigned => 'Me and unassigned';

  @override
  String get assigneeOthers => 'Others';

  @override
  String get assigneeEveryone => 'Everyone';

  @override
  String get quickAddDiscardTitle => 'Discard this task?';

  @override
  String get quickAddDiscardMessage => 'What you typed is lost.';

  @override
  String get quickAddDiscard => 'Discard';
}

/// The translations for English, as used in the United Kingdom (`en_GB`).
class AppLocalizationsEnGb extends AppLocalizationsEn {
  AppLocalizationsEnGb() : super('en_GB');
}

/// The translations for English, as used in the United States (`en_US`).
class AppLocalizationsEnUs extends AppLocalizationsEn {
  AppLocalizationsEnUs() : super('en_US');

  @override
  String get projectInheritColor => 'Same color as its parent';

  @override
  String get projectFavorite => 'Favorite';

  @override
  String get favoritesTitle => 'Favorites';
}
