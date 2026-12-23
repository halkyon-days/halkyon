import 'dart:convert';

import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';

// The rules of a published studyset's discussions (ADR 0013): what may be
// written, and what a question is about.

/// The longest a question's title may be, in characters.
const maxTitleLength = 120;

/// The most a question's or an answer's rich text may take, in bytes of its
/// JSON.
const maxBodyBytes = 50000;

/// The longest a comment may be, in characters.
const maxCommentLength = 600;

/// The most posts a person may write in an hour.
const maxPostsAnHour = 30;

/// How many questions a page of a list holds.
const discussionPage = 30;

/// What a question may be about, as a release names it.
const targetKinds = {'studyset', 'card', 'note', 'step'};

/// [title] as a question takes it, trimmed; throws
/// [DiscussionRefusedException] when it is empty or too long.
String checkedTitle(String title) {
  final trimmed = title.trim();
  if (trimmed.isEmpty) {
    throw DiscussionRefusedException(reason: DiscussionRefusal.empty);
  }
  if (trimmed.runes.length > maxTitleLength) {
    throw DiscussionRefusedException(reason: DiscussionRefusal.tooLong);
  }
  return trimmed;
}

/// [body], rich text as the app writes it (a JSON object); throws
/// [DiscussionRefusedException] when it is empty, no rich text, or too
/// long.
String checkedRichText(String body) {
  if (utf8.encode(body).length > maxBodyBytes) {
    throw DiscussionRefusedException(reason: DiscussionRefusal.tooLong);
  }
  try {
    if (jsonDecode(body) is Map<String, Object?>) {
      return body;
    }
  } on FormatException {
    // As empty: nothing in it can be read.
  }
  throw DiscussionRefusedException(reason: DiscussionRefusal.empty);
}

/// [text], a comment, trimmed; throws [DiscussionRefusedException] when it
/// is empty or too long.
String checkedComment(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    throw DiscussionRefusedException(reason: DiscussionRefusal.empty);
  }
  if (trimmed.runes.length > maxCommentLength) {
    throw DiscussionRefusedException(reason: DiscussionRefusal.tooLong);
  }
  return trimmed;
}

/// The topics [target] is within in its release of the
/// published studyset [published], between bars: the published studyset's
/// id, then each topic's down to the one the target is in, or is (a
/// studyset), as the release's directories name them (`|<id>|<id>|`).
/// Throws [DiscussionRefusedException] when the release doesn't hold it.
Future<String> topicsOf(
  PublishedStudyset published,
  DiscussionTarget target,
) async {
  final paths = target.version < 1 || !targetKinds.contains(target.kind)
      ? const <String>[]
      : await repositoryOf(published.publicId).paths(target.version);
  final item = target.item;
  String? directory;
  if (target.kind == 'studyset' && item == published.studysetId.uuid) {
    directory = paths.isEmpty ? null : '';
  } else {
    for (final path in paths) {
      final parts = path.split('/');
      final found = switch (target.kind) {
        // `<dir>/<id>/studyset.json`
        'studyset' =>
          parts.length >= 2 &&
              parts.last == 'studyset.json' &&
              parts[parts.length - 2] == item,
        // `<dir>/cards/<id>.json`, `<dir>/notes/<id>.json`
        'card' || 'note' =>
          parts.length >= 2 &&
              parts[parts.length - 2] == '${target.kind}s' &&
              parts.last == '$item.json',
        // `<dir>/paths/<path>/steps/<id>.json`
        'step' =>
          parts.length >= 4 &&
              parts[parts.length - 2] == 'steps' &&
              parts[parts.length - 4] == 'paths' &&
              parts.last == '$item.json',
        _ => false,
      };
      if (found) {
        directory = switch (target.kind) {
          'studyset' => parts.sublist(0, parts.length - 1).join('/'),
          'step' => parts.sublist(0, parts.length - 4).join('/'),
          _ => parts.sublist(0, parts.length - 2).join('/'),
        };
        break;
      }
    }
  }
  if (directory == null) {
    throw DiscussionRefusedException(reason: DiscussionRefusal.notInRelease);
  }
  return '|${[published.studysetId.uuid, ...directory.split('/').where((part) => part.isNotEmpty)].join('|')}|';
}
