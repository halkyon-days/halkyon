import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_halkyon_server/src/asset/asset_endpoint.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';
import 'package:halkyone_halkyon_server/src/studyset/deleted_studysets.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';

/// What a release holds (ADR 0005, rule 3), as read from its person's
/// synced rows: each file of its repository by path, the licence each of its
/// studysets is under (its own, else the one above it), and how much of
/// each kind it holds.
final class ReleaseFiles {
  ReleaseFiles({
    required this.files,
    required this.licenses,
    required this.root,
    required this.studysets,
    required this.cards,
    required this.notes,
    required this.paths,
    required this.pdfs,
  });

  /// The repository's files, by path.
  final Map<String, ReleaseFile> files;

  /// Each studyset's licence, its own or the nearest above; null for none.
  final Map<UuidValue, String?> licenses;

  /// The published studyset's payload, as the release holds it.
  final Map<String, Object?> root;

  final int studysets;
  final int cards;
  final int notes;
  final int paths;
  final int pdfs;
}

/// The studyset [studysetId] of [person], with everything inside it, as a
/// release's files: a directory per studyset of the tree (the published one
/// at the top, each inside it named by its id), and in each `studyset.json`,
/// `cards/<id>.json`, `notes/<id>.json`, `paths/<id>/path.json` with
/// `paths/<id>/steps/<id>.json`, `pdfs/<id>.json`; the files their content
/// names in `files/<sha256>`, described in `files.json`. Each item file
/// holds its id, its position, its tags by name and its payload, the JSON
/// as synced, keys sorted and indented, so a diff of two releases reads,
/// without what is only its author's ([_personal]).
///
/// The items' tags are named as the person's device names them in
/// [tagNames] (tag id to name), where it sent any: tags are encrypted with
/// the person's key (ADR 0019, D2). A tag the instance can read keeps its
/// own name.
///
/// Throws [NotFoundException] for a studyset that isn't the person's, and
/// [PublishRefusedException] for a topic (a studyset with a parent: only
/// whole, top-level studysets are published, the developer's, 17 Nov
/// 2026), a private studyset (ADR 0019), a card,
/// note or step with a conflict to settle (more than one current
/// revision), a file the content names that hasn't reached the instance
/// yet, or a tag the release needs that has no name (or a name sent for a
/// tag that isn't the person's).
///
/// The notes, PDFs and other files named in [leftOut] stay out, with the
/// files only they name (ADR 0044, D9: the person confirms the material
/// that goes); cards, learning paths and studysets always go, whatever
/// it names.
Future<ReleaseFiles> readReleaseFiles(
  Session session, {
  required UuidValue person,
  required UuidValue studysetId,
  Map<String, String>? tagNames,
  Set<UuidValue> leftOut = const {},
}) async {
  // SELECT "id" FROM "offline_sync_spaces" WHERE "uuidSpaceId" = $1
  final space = (await OfflineSyncSpace.db.findFirstRow(
    session,
    where: (t) => t.uuidSpaceId.equals(person),
  ))?.id;
  if (space == null) {
    throw NotFoundException(what: 'studyset');
  }
  // Every studyset of the person's space; the sync engine hides those
  // deleted for good, and those waiting in Recently deleted, with what is
  // inside them, are neither published nor part of a release.
  final all = notDeleted(
    await Studyset.db.find(session, where: (t) => t.spaceId.equals(space)),
  );
  final byId = {for (final studyset in all) studyset.id!: studyset};
  // Only whole, top-level studysets are published: a topic goes with its
  // studyset, whose introduction, languages and subject it inherits (the
  // developer's, 17 Nov 2026; ADR 0005's amendment).
  if (byId[studysetId]?.parentId != null) {
    throw PublishRefusedException(reason: PublishRefusal.topic);
  }
  // A private studyset is encrypted on its person's devices (ADR 0019):
  // nothing here reads it, and it is never published.
  if (byId[studysetId]?.keyId != null) {
    throw PublishRefusedException(reason: PublishRefusal.private);
  }
  // A studyset whose payload is blank is being deleted, with everything
  // inside it (ADR 0002, rule 2): it isn't published.
  final payloads = <UuidValue, Map<String, Object?>>{
    for (final studyset in all)
      if (studyset.keyId == null) studyset.id!: ?_decoded(studyset.payload),
  };
  if (!payloads.containsKey(studysetId)) {
    throw NotFoundException(what: 'studyset');
  }

  // The tree: each studyset's directory, the published one at the top.
  final childrenOf = <UuidValue, List<Studyset>>{};
  for (final studyset in all) {
    if (studyset.parentId case final parent?) {
      (childrenOf[parent] ??= []).add(studyset);
    }
  }
  final directoryOf = <UuidValue, String>{studysetId: ''};
  final queue = [studysetId];
  while (queue.isNotEmpty) {
    final parent = queue.removeAt(0);
    for (final child in childrenOf[parent] ?? const <Studyset>[]) {
      // Nothing of a release is private: privacy is its tree's.
      _readable(child.keyId);
      // A studyset caught in a cycle comes once.
      if (directoryOf.containsKey(child.id) ||
          !payloads.containsKey(child.id)) {
        continue;
      }
      directoryOf[child.id!] = '${directoryOf[parent]}${child.id!.uuid}/';
      queue.add(child.id!);
    }
  }
  final ids = directoryOf.keys.toSet();

  final files = <String, ReleaseFile>{};
  for (final id in ids) {
    files['${directoryOf[id]}studyset.json'] = _item({
      'id': id.uuid,
      if (id != studysetId) 'position': byId[id]!.position,
      'payload': _published(payloads[id]!, 'studyset'),
    });
  }

  // Each studyset's licence, its own or the nearest above.
  final licenses = <UuidValue, String?>{};
  String? licenseOf(UuidValue id) =>
      licenses[id] ??= switch (payloads[id]?['license']) {
        final String own when own.trim().isNotEmpty => own.trim(),
        _ when id == studysetId => null,
        _ => switch (byId[id]?.parentId) {
          final parent? when ids.contains(parent) => licenseOf(parent),
          _ => null,
        },
      };
  ids.forEach(licenseOf);

  final (:names, :encrypted) = await _tagNames(
    session,
    space,
    sent: tagNames,
  );
  final unnamed = <UuidValue>{};
  // An item's tags by name, sorted, once each; an encrypted tag its device
  // sent no name for is noted, which refuses the release below, and a
  // readable one without a name (being deleted) is left out.
  List<String> tagsOf(Set<UuidValue>? tags) {
    final named = <String>{};
    for (final tag in tags ?? const <UuidValue>{}) {
      if (names[tag] case final name?) {
        named.add(name);
      } else if (encrypted.contains(tag)) {
        unnamed.add(tag);
      }
    }
    return named.toList()..sort();
  }

  final unsettled = <UuidValue>[];
  final contentText = StringBuffer();

  // Cards: their current revision; refused while there are several.
  final cards = await Card.db.find(
    session,
    where: (t) => t.spaceId.equals(space) & t.studysetId.inSet(ids),
  );
  final cardTags = _tagsByItem(
    await CardTag.db.find(
      session,
      where: (t) =>
          t.spaceId.equals(space) &
          t.cardId.inSet({for (final c in cards) c.id!}),
    ),
    (tag) => tag.cardId,
    (tag) => tag.tagId,
  );
  final cardHeads = _heads(
    await CardRevision.db.find(
      session,
      where: (t) =>
          t.spaceId.equals(space) &
          t.cardId.inSet({for (final card in cards) card.id!}),
    ),
    owner: (revision) => revision.cardId,
    id: (revision) => revision.id!,
    parents: (revision) => revision.parents,
  );
  var cardCount = 0;
  for (final card in cards) {
    final heads = cardHeads[card.id!] ?? const [];
    if (heads.length != 1) {
      if (heads.length > 1) {
        unsettled.add(card.id!);
      }
      continue;
    }
    _readable(heads.single.keyId);
    // A card being deleted has its revisions blanked first.
    final decoded = _decoded(heads.single.payload);
    if (decoded == null) {
      continue;
    }
    final payload = _published(decoded, 'card');
    contentText.write(jsonEncode(payload));
    cardCount++;
    files['${directoryOf[card.studysetId]}cards/${card.id!.uuid}.json'] = _item(
      {
        'id': card.id!.uuid,
        'position': card.position,
        'tags': tagsOf(cardTags[card.id!]),
        'payload': payload,
      },
    );
  }

  // Notes, as cards.
  final notes = await Note.db.find(
    session,
    where: (t) => t.spaceId.equals(space) & t.studysetId.inSet(ids),
  );
  final noteTags = _tagsByItem(
    await NoteTag.db.find(
      session,
      where: (t) =>
          t.spaceId.equals(space) &
          t.noteId.inSet({for (final n in notes) n.id!}),
    ),
    (tag) => tag.noteId,
    (tag) => tag.tagId,
  );
  final noteHeads = _heads(
    await NoteRevision.db.find(
      session,
      where: (t) =>
          t.spaceId.equals(space) &
          t.noteId.inSet({for (final note in notes) note.id!}),
    ),
    owner: (revision) => revision.noteId,
    id: (revision) => revision.id!,
    parents: (revision) => revision.parents,
  );
  var noteCount = 0;
  for (final note in notes) {
    if (leftOut.contains(note.id)) {
      continue;
    }
    final heads = noteHeads[note.id!] ?? const [];
    if (heads.length != 1) {
      if (heads.length > 1) {
        unsettled.add(note.id!);
      }
      continue;
    }
    _readable(heads.single.keyId);
    final decoded = _decoded(heads.single.payload);
    if (decoded == null) {
      continue;
    }
    final payload = _published(decoded, 'note');
    contentText.write(jsonEncode(payload));
    noteCount++;
    files['${directoryOf[note.studysetId]}notes/${note.id!.uuid}.json'] = _item(
      {
        'id': note.id!.uuid,
        'position': note.position,
        'tags': tagsOf(noteTags[note.id!]),
        'payload': payload,
      },
    );
  }

  // Learning paths, and their steps' current revisions.
  final paths = await LearningPath.db.find(
    session,
    where: (t) => t.spaceId.equals(space) & t.studysetId.inSet(ids),
  );
  final pathIds = {for (final path in paths) path.id!};
  final pathTags = _tagsByItem(
    await LearningPathTag.db.find(
      session,
      where: (t) => t.spaceId.equals(space) & t.pathId.inSet(pathIds),
    ),
    (tag) => tag.pathId,
    (tag) => tag.tagId,
  );
  final steps = await LearningPathStep.db.find(
    session,
    where: (t) => t.spaceId.equals(space) & t.pathId.inSet(pathIds),
  );
  final stepHeads = _heads(
    await LearningPathStepRevision.db.find(
      session,
      where: (t) =>
          t.spaceId.equals(space) &
          t.stepId.inSet({for (final step in steps) step.id!}),
    ),
    owner: (revision) => revision.stepId,
    id: (revision) => revision.id!,
    parents: (revision) => revision.parents,
  );
  final pathDirectory = <UuidValue, String>{};
  var pathCount = 0;
  for (final path in paths) {
    _readable(path.keyId);
    final payload = _decoded(path.payload);
    if (payload == null) {
      continue;
    }
    contentText.write(jsonEncode(payload));
    pathCount++;
    final directory = pathDirectory[path.id!] =
        '${directoryOf[path.studysetId]}paths/${path.id!.uuid}/';
    files['${directory}path.json'] = _item({
      'id': path.id!.uuid,
      'position': path.position,
      'tags': tagsOf(pathTags[path.id!]),
      'payload': payload,
    });
  }
  for (final step in steps) {
    final directory = pathDirectory[step.pathId];
    if (directory == null) {
      continue;
    }
    final heads = stepHeads[step.id!] ?? const [];
    if (heads.length != 1) {
      if (heads.length > 1) {
        unsettled.add(step.id!);
      }
      continue;
    }
    _readable(heads.single.keyId);
    final payload = _decoded(heads.single.payload);
    if (payload == null) {
      continue;
    }
    contentText.write(jsonEncode(payload));
    files['${directory}steps/${step.id!.uuid}.json'] = _item({
      'id': step.id!.uuid,
      'position': step.position,
      'kind': step.kind,
      'payload': payload,
    });
  }

  // PDFs, and the file each names.
  final pdfs = await PdfSource.db.find(
    session,
    where: (t) => t.spaceId.equals(space) & t.studysetId.inSet(ids),
  );
  final named = <UuidValue>{};
  var pdfCount = 0;
  for (final pdf in pdfs) {
    if (leftOut.contains(pdf.id)) {
      continue;
    }
    _readable(pdf.keyId);
    final decoded = _decoded(pdf.payload);
    if (decoded == null) {
      continue;
    }
    pdfCount++;
    final payload = _published(decoded, 'pdf');
    if (payload['asset'] case final String asset when _uuid.hasMatch(asset)) {
      named.add(UuidValue.fromString(asset));
    }
    files['${directoryOf[pdf.studysetId]}pdfs/${pdf.id!.uuid}.json'] = _item({
      'id': pdf.id!.uuid,
      'position': pdf.position,
      'payload': payload,
    });
  }

  if (unsettled.isNotEmpty) {
    throw PublishRefusedException(
      reason: PublishRefusal.conflicts,
      items: unsettled,
    );
  }
  if (unnamed.isNotEmpty) {
    throw PublishRefusedException(reason: PublishRefusal.tagNamesMismatch);
  }

  // The files the content names (`asset:<id>`), and the PDFs'.
  for (final match in _assetUrl.allMatches(contentText.toString())) {
    named.add(UuidValue.fromString(match[1]!));
  }
  final assets = named.isEmpty
      ? const <Asset>[]
      : await Asset.db.find(
          session,
          where: (t) => t.spaceId.equals(space) & t.id.inSet(named),
        );
  final index = <String, Object?>{};
  for (final asset in assets) {
    _readable(asset.keyId);
    final path = assetPath(person, asset.sha256);
    if (!await session.storage.fileExists(
      storageId: assetStorage,
      path: path,
    )) {
      throw PublishRefusedException(reason: PublishRefusal.filesMissing);
    }
    files['files/${asset.sha256}'] = () async => Uint8List.sublistView(
      await session.storage.retrieveFile(storageId: assetStorage, path: path),
    );
    index[asset.id!.uuid] = {
      'sha256': asset.sha256,
      'mimeType': asset.mimeType,
      'size': asset.byteSize,
      'payload': ?_decoded(asset.payload),
    };
  }
  if (index.isNotEmpty) {
    files['files.json'] = _item(index);
  }

  return ReleaseFiles(
    files: files,
    licenses: licenses,
    root: _published(payloads[studysetId]!, 'studyset'),
    studysets: ids.length,
    cards: cardCount,
    notes: noteCount,
    paths: pathCount,
    pdfs: pdfCount,
  );
}

const _uuidPattern =
    '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}';
final _uuid = RegExp('^$_uuidPattern\$');

/// A file a content names: `asset:<id>`.
final _assetUrl = RegExp('asset:($_uuidPattern)');

/// What a payload of each kind holds that is only its author's, never
/// published: a card's report that something on it is wrong (their own
/// reminder; reports to an author are another thing, ADR 0005 rule 6), the
/// exam a studyset's author prepares for with its date (its plans are
/// published) and a PDF's reading deadline. A card's or note's passage of a
/// web source neither: it quotes the site's text, which a release never
/// carries (Halkyon's ADR 0047, D8).
const _personal = {
  'card': {'report', 'web'},
  'note': {'web'},
  'studyset': {'exam'},
  'pdf': {'deadline'},
};

/// [payload] without what is only its author's.
Map<String, Object?> _published(Map<String, Object?> payload, String kind) => {
  for (final MapEntry(:key, :value) in payload.entries)
    if (!_personal[kind]!.contains(key)) key: value,
};

/// The current revisions of each owner (a card, a note, a step): those no
/// other revision of it replaces.
Map<UuidValue, List<R>> _heads<R>(
  List<R> revisions, {
  required UuidValue Function(R) owner,
  required UuidValue Function(R) id,
  required List<UuidValue> Function(R) parents,
}) {
  final replaced = {for (final revision in revisions) ...parents(revision)};
  final heads = <UuidValue, List<R>>{};
  for (final revision in revisions) {
    if (!replaced.contains(id(revision))) {
      (heads[owner(revision)] ??= []).add(revision);
    }
  }
  return heads;
}

/// Each tag's name in [space], by its id: a tag the instance can read by
/// its own name, an encrypted one (ADR 0019, D2) by the name its person's
/// device [sent], if any; a tag without one is left out. With the ids of
/// the encrypted tags. Refused ([PublishRefusal.tagNamesMismatch]) for a
/// name sent for a tag that isn't one of the space's.
Future<({Map<UuidValue, String> names, Set<UuidValue> encrypted})> _tagNames(
  Session session,
  int space, {
  Map<String, String>? sent,
}) async {
  // SELECT … FROM "tag" WHERE "spaceId" = $1
  final tags = await Tag.db.find(
    session,
    where: (t) => t.spaceId.equals(space),
  );
  final byId = {for (final tag in tags) tag.id!: tag};
  final sentById = <UuidValue, String>{};
  for (final MapEntry(key: id, value: name) in (sent ?? const {}).entries) {
    final tag = _uuid.hasMatch(id) ? UuidValue.fromString(id) : null;
    if (tag == null || !byId.containsKey(tag)) {
      throw PublishRefusedException(reason: PublishRefusal.tagNamesMismatch);
    }
    sentById[tag] = name;
  }
  final names = <UuidValue, String>{};
  for (final tag in tags) {
    final name = tag.keyId == null
        ? switch (_decodedOrNull(tag.payload)?['name']) {
            final String name => name,
            _ => null,
          }
        : sentById[tag.id!];
    if (name != null && name.trim().isNotEmpty) {
      names[tag.id!] = name.trim();
    }
  }
  return (
    names: names,
    encrypted: {
      for (final tag in tags)
        if (tag.keyId != null) tag.id!,
    },
  );
}

/// The tags [rows] give each item, by the item's id; an item without any is
/// left out. Gathered in one pass: a release of thousands of cards would
/// otherwise look through every assignment for each card.
Map<UuidValue, Set<UuidValue>> _tagsByItem<T>(
  List<T> rows,
  UuidValue Function(T) itemOf,
  UuidValue Function(T) tagOf,
) {
  final byItem = <UuidValue, Set<UuidValue>>{};
  for (final row in rows) {
    (byItem[itemOf(row)] ??= {}).add(tagOf(row));
  }
  return byItem;
}

/// Refuses ([PublishRefusal.private]) a row encrypted with a key (ADR
/// 0019): a release's every row is readable, as its tree isn't private.
void _readable(String? keyId) {
  if (keyId != null) {
    throw PublishRefusedException(reason: PublishRefusal.private);
  }
}

/// A payload's JSON; null for a blank one or one that isn't a JSON object.
Map<String, Object?>? _decodedOrNull(ByteData payload) {
  try {
    return _decoded(payload);
  } on FormatException {
    return null;
  }
}

/// A synced payload's JSON; null for a blank one, of a row being deleted.
Map<String, Object?>? _decoded(ByteData payload) => payload.lengthInBytes == 0
    ? null
    : switch (jsonDecode(utf8.decode(Uint8List.sublistView(payload)))) {
        final Map<String, Object?> json => json,
        _ => throw const FormatException('A payload that is no JSON object.'),
      };

const _encoder = JsonEncoder.withIndent('  ');

/// [fields] as an item's file: JSON with its keys sorted at every level,
/// indented, ending in a new line.
ReleaseFile _item(Map<String, Object?> fields) {
  final bytes = utf8.encode('${_encoder.convert(_sorted(fields))}\n');
  return () async => bytes;
}

Object? _sorted(Object? json) => switch (json) {
  final Map<String, Object?> map => {
    for (final key in map.keys.toList()..sort()) key: _sorted(map[key]),
  },
  final List<Object?> list => [for (final value in list) _sorted(value)],
  _ => json,
};
