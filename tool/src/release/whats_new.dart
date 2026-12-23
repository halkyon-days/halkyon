/// What's new in a release: the text the app shows after the update
/// (halkyone_app's `WhatsNew`), the release's notes on Forgejo and F-Droid's
/// changelog, one file a release and language in the app's
/// `assets/whats_new/`, drafted here from the commits and edited by the
/// developer (Taygete's ADR 0030, D61).
library;

import 'app_release.dart';
import 'version.dart';

/// The languages each release says what's new in, English first.
const whatsNewLanguages = ['en', 'de'];

/// What marks a line of a draft still to be translated; a text holding it
/// isn't released.
const translateMark = 'TRANSLATE:';

/// The longest changelog F-Droid takes, in characters.
const fdroidChangelogLimit = 500;

/// The file holding what's new in [version] of [app] in [language],
/// relative to the repository's root.
String whatsNewFile(AppRelease app, Version version, String language) =>
    '${app.whatsNewDirectory}/$version.$language.txt';

/// The files' names in the app's folder: `<version>.<language>.txt`.
final whatsNewName = RegExp(r'^(\d+\.\d+\.\d+)\.([a-z]{2,3})\.txt$');

/// The trailer of a commit's message that says, in English, what it changes
/// for the people using the app: `Whats-New: <sentence>`, once a change;
/// each other language's is `Whats-New-<Language>:` (`Whats-New-De:`), its
/// lines in the same order. Written as the commit is (decided 4 Nov 2026), so
/// that a release finds its texts ready rather than drafted from subjects
/// written for developers.
const whatsNewTrailer = 'Whats-New';

/// The drafts of what's new in [app], by language, from [commits] (oldest
/// first), those that count for [app]: a commit whose scope names apps
/// ([apps], the ids of every app, `feat(myrmex,enhydra): …`) counts for those
/// alone, any other for every app it touches.
///
/// Where any of them carries [whatsNewTrailer] lines, those lines, in each
/// language, the features' first; a line without its translation is the
/// English marked with [translateMark]. Else, as before the trailers, the
/// features and fixes among them, the features first: each commit's
/// description without its type, scope and closing references
/// (`(ADR 0030, D60)`), starting with a capital and ending with a full stop,
/// every other language the same lines marked. [first]: the app's first
/// release.
Map<String, String> draftWhatsNew(
  List<Commit> commits, {
  required bool first,
  required String app,
  required Set<String> apps,
}) {
  final counting = [
    for (final commit in commits)
      if (_countsFor(commit, app, apps)) commit,
  ];
  final ordered = [
    ...counting.where((commit) => _hasType(commit, 'feat')),
    ...counting.where((commit) => !_hasType(commit, 'feat')),
  ];
  final written = [for (final commit in ordered) ..._trailerLines(commit)];
  final List<Map<String, String>> lines;
  if (first) {
    lines = [
      {whatsNewLanguages.first: 'The first release.'},
    ];
  } else if (written.isNotEmpty) {
    lines = written;
  } else {
    lines = [
      for (final types in ['feat', 'fix|perf'])
        for (final commit in counting)
          if (RegExp('^($types)(\\([^)]*\\))?!?: (.*)')
                  .firstMatch(commit.subject)
              case final match?)
            {whatsNewLanguages.first: _sentence(match.group(3)!)},
    ];
  }
  return {
    for (final language in whatsNewLanguages)
      language: [
        for (final line in lines)
          if (line[language] case final text?)
            '- $text\n'
          else
            '- $translateMark ${line[whatsNewLanguages.first]}\n',
      ].join(),
  };
}

/// Whether [commit] counts for [app]: its scope names no app of [apps], or
/// names [app].
bool _countsFor(Commit commit, String app, Set<String> apps) {
  final scope = RegExp(r'^[a-z]+\(([^)]*)\)').firstMatch(commit.subject)?[1];
  final named = {
    for (final part in scope?.split(',') ?? <String>[])
      if (apps.contains(part.trim())) part.trim(),
  };
  return named.isEmpty || named.contains(app);
}

bool _hasType(Commit commit, String type) =>
    RegExp('^$type(\\([^)]*\\))?!?:').hasMatch(commit.subject);

/// The [whatsNewTrailer] lines of [commit]'s message, each with its
/// translations by language where given, in the order written.
List<Map<String, String>> _trailerLines(Commit commit) {
  final byLanguage = <String, List<String>>{};
  for (final line in commit.body.split('\n')) {
    final match = RegExp(
      '^$whatsNewTrailer(?:-([A-Za-z]{2,3}))?:\\s*(.+?)\\s*\$',
    ).firstMatch(line);
    if (match == null) {
      continue;
    }
    final language = match[1]?.toLowerCase() ?? whatsNewLanguages.first;
    (byLanguage[language] ??= []).add(match[2]!);
  }
  final english = byLanguage[whatsNewLanguages.first] ?? const [];
  return [
    for (final (index, text) in english.indexed)
      {
        for (final MapEntry(key: language, value: texts) in byLanguage.entries)
          if (index < texts.length) language: texts[index],
        whatsNewLanguages.first: text,
      },
  ];
}

String _sentence(String description) {
  final text = description
      .replaceFirst(RegExp(r'\s*\((ADR|D\d)[^()]*\)\s*$'), '')
      .trim();
  if (text.isEmpty) {
    return text;
  }
  final capital = text[0].toUpperCase() + text.substring(1);
  return RegExp(r'[.!?]$').hasMatch(capital) ? capital : '$capital.';
}

/// The changes [text] lists: its lines starting with `- `, without it, as
/// the app reads them.
List<String> whatsNewChanges(String text) => [
  for (final line in text.split('\n'))
    if (line.trim() case final line when line.startsWith('- '))
      line.substring(2).trim(),
];

/// [text] as the changelog and the notes give it: its changes, one a line.
String whatsNewList(String text) =>
    [for (final change in whatsNewChanges(text)) '- $change'].join('\n');

/// What is wrong with [text], the file [name]; empty when nothing is.
List<String> whatsNewProblems(String name, String text) {
  final problems = <String>[];
  final lines = text.split('\n');
  for (final (index, line) in lines.indexed) {
    if (line.trim().isNotEmpty && !line.trim().startsWith('- ')) {
      problems.add("$name, line ${index + 1}: doesn't start with '- '.");
    }
  }
  if (whatsNewChanges(text).isEmpty) {
    problems.add('$name lists no change.');
  }
  if (text.contains(translateMark)) {
    problems.add('$name is still to be translated ($translateMark).');
  }
  final length = whatsNewList(text).length;
  if (length > fdroidChangelogLimit) {
    problems.add(
      "$name has $length characters, more than F-Droid's "
      '$fdroidChangelogLimit.',
    );
  }
  return problems;
}

/// Where F-Droid looks for a changelog in [language] of the build
/// [build] of [app], relative to the repository's metadata folder.
String fdroidChangelogFile(AppRelease app, int build, String language) =>
    '${app.applicationId}/${language == 'en' ? 'en-US' : language}/'
    'changelogs/$build.txt';
