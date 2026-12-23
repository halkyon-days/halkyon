import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_core/halkyone_core.dart'
    show CoalescingRunner, SerialQueue;
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/asset/data/asset_sealing.dart';
import 'package:halkyone_halkyon_core/core/content/asset_refs.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/content_key_id.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/content_keys.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy_ledger.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/tree_files.dart';
import 'package:halkyone_halkyon_core/core/privacy/model/unsigned_edit.dart';
import 'package:halkyone_halkyon_core/core/sync/space_router.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// A write this device refuses, as it would leave what is private readable
/// (ADR 0019, the reading of 22 Oct).
enum PrivacyRefusal() {
  /// This device doesn't hold the account's keys, on an account that has
  /// keys: it writes nothing that would be private.
  keysMissing,

  /// Cards of a private studyset moved into a readable one would be
  /// readable there.
  movedIntoReadable,

  /// A studyset shared in a space none of whose keys is open on this device
  /// yet (Halkyon's ADR 0044, D21): nothing is written into it until a
  /// member's device seals one to the person.
  spaceKeyMissing,

  /// A shared studyset is always sealed with its space's key (D21): it is
  /// neither made readable nor given a key of the person's own.
  shared,
}

/// A write refused for [reason].
final class const PrivacyRefused(final PrivacyRefusal reason)
    implements Exception {
  @override
  String toString() => 'PrivacyRefused(${reason.name})';
}

/// One row of a rewrite: where it is, the item it belongs to, its envelope
/// and what it opened to.
typedef _Row = ({
  String table,
  String id,
  String bound,
  String item,
  Envelope current,
  Opened opened,
});

/// One row to open as `Privacy.openItem` opens it, with what it takes.
typedef ItemToOpen = ({
  Envelope envelope,
  String table,
  String id,
  String bound,
  String item,
  String? treeKey,
  bool protected,
  String column,
});

/// What the synced gateways seal and open with (ADR 0019): the person's
/// keys, the one envelope, and which key each row is written with.
///
/// Since the reading of 22 Oct, which key that is never comes from a column
/// the instance controls alone:
/// - a studyset is private while the latest signed record about it (a key
///   whose sealed ID names it, [ContentKeyId]) says so, and the device keeps
///   the latest it saw ([PrivacyLedger]), so a record withheld or a row
///   replayed changes nothing;
/// - a tree's key is the nearest studyset's, itself or above, with such a
///   record, so moving a private studyset under a readable one changes
///   nothing either;
/// - an item (a card, a note, a path, a step, a PDF, an answer, a studyset,
///   a file) keeps the key it was last seen sealed with, unless this device
///   moves it or a signed record makes its tree readable: nothing is
///   written with a weaker key than it had;
/// - a readable row without the account's signature is locked wherever
///   privacy holds, as the instance could have made it up; a signed one (a
///   device that hadn't heard yet) is shown and sealed anew ([maintain]);
/// - a studyset in a shared space (Halkyon's ADR 0044) takes the latest key
///   of that space, after its own record and the key it was last seen
///   sealed with: a studyset the instance claims is shared keeps the key
///   it had, so nothing of it is written for others to read.
class Privacy(
  final OfflineSyncDatabaseSession _db,

  /// The person's keys on this device.
  final ContentKeys keys,

  /// Rewrites each row in its own space (ADR 0084, Q6).
  final SpaceWrites _writes,
) implements AssetSealing {
  /// The person's files, for moving a tree's to another key; set once they
  /// are open, as they seal through this.
  TreeFiles? files;

  /// Asks for a sync once a rewrite wrote rows.
  void Function()? requestSync;

  /// Which shared space each studyset is in (ADR 0044, D24); none shared
  /// without.
  SpaceRouter? spaces;

  /// The keys of the shared spaces the person is a member of.
  SharedSpaceKeys? spaceKeys;

  /// The shared space of each studyset in one, read with [_parents].
  Map<String, String> _shared = const {};

  StreamSubscription<void>? _merges;

  /// Seals and opens every synced payload; a readable one is signed where
  /// this device holds the account's keys.
  late final envelope = PayloadEnvelope(
    keys.cipher,
    canSign: () => keys.canEncrypt,
  );

  /// What this device has seen of the person's privacy.
  PrivacyLedger get ledger => keys.ledger;

  /// Each studyset's parent, read once, until studysets change.
  Map<String, String?>? _parents;

  /// One rewrite at a time (the short reading of 22 Oct).
  final _rewrites = SerialQueue();

  /// The rewrites under way, each with the studysets it rewrites (null
  /// while not known yet, or for cards on their own): a write into one of
  /// them waits, any other goes on (the final reading of 22 Oct).
  final _running = <_Running>[];

  /// Rows a sweep found it can't move (locked, or readable without a
  /// signature): not looked at again until they change, or more keys open.
  final _unmovable = <String>{};

  /// How many keys were open at the last upkeep.
  int? _openedBefore;

  /// How many rows of each private tree the last sweep left unsealed (rows
  /// that don't open here, or readable ones nobody signed): its marker says
  /// "not fully private" while any are.
  final unsealed = <String, int>{};

  late final _maintaining = CoalescingRunner(
    _maintain,
    onError: (error, st) => log(
      'Keeping private studysets sealed failed',
      name: 'Privacy',
      error: error,
      stackTrace: st,
    ),
  );

  /// Forgets which key each tree has: studysets changed here or came in by
  /// a sync.
  void forgetTrees() => _parents = null;

  /// Waits for the rewrites under way of [studysetId]'s tree (of any tree
  /// without one): a write into it would take the key it is leaving.
  /// Reading waits for none.
  Future<void> _idle([String? studysetId]) async {
    while (true) {
      final waits = [
        for (final running in _running)
          if (studysetId == null ||
              running.scope == null ||
              running.scope!.contains(studysetId))
            running.done.future,
      ];
      if (waits.isEmpty) {
        return;
      }
      await Future.wait(waits);
    }
  }

  /// Each studyset's parent, by id, and which are shared ([_shared]).
  Future<Map<String, String?>> _structure() async {
    if (_parents case final parents?) {
      return parents;
    }
    final shared = await spaces?.studysetSpaces() ?? const {};
    final parents = {
      for (final studyset in await protocol.Studyset.db.find(_db))
        studyset.id!.uuid: studyset.parentId?.uuid,
    };
    _shared = shared;
    return _parents = parents;
  }

  /// The key [studysetId] and its tree's rows are written with: the
  /// nearest private studyset's, itself or above, by the signed records;
  /// else the key its own row was last seen sealed with; null for a
  /// readable one, or a studyset that isn't there.
  @override
  Future<String?> keyOfStudyset(String studysetId) async {
    // The records and the tree a sync brought are known before any key is
    // decided (the final reading of 22 Oct): a studyset missing from a tree
    // read before, or moved since, would look readable.
    await keys.refresh();
    await _idle(studysetId);
    _refuseWhileDamaged();
    forgetTrees();
    final parents = await _structure();
    final locked = await _learnStudysets(parents, studysetId);
    // A studyset on the way up sealed under a key that isn't here is
    // private, whatever the records withheld say: nothing is written into
    // it readable (the final reading of 22 Oct).
    final seen = <String>{};
    for (
      String? current = studysetId;
      current != null && seen.add(current);
      current = parents[current]
    ) {
      if (_decided(current) case (:final keyId)) {
        return _usable(keyId);
      }
      if (locked.contains(current)) {
        throw const PrivacyRefused(PrivacyRefusal.keysMissing);
      }
    }
    return _usable(treeKeyIn(parents, studysetId));
  }

  /// Learns the keys of [studysetId] and the studysets above it from their
  /// own rows, where nothing is known of them yet (the final reading of 22
  /// Oct): `parentId` is the instance's to change, so a topic it moves to
  /// the top level must still be known private by its own row, sealed and
  /// bound to it, before a write decides on a key. Returns those whose row
  /// is sealed under a key not open here.
  Future<Set<String>> _learnStudysets(
    Map<String, String?> parents,
    String studysetId,
  ) async {
    final unknown = <String>{};
    final seen = <String>{};
    for (
      String? current = studysetId;
      current != null && seen.add(current);
      current = parents[current]
    ) {
      if (ledger.factOf(current) == null &&
          ledger.keyOfItem('studyset:$current') == null) {
        unknown.add(current);
      }
    }
    if (unknown.isEmpty) {
      return const {};
    }
    final locked = <String>{};
    for (final row in await protocol.Studyset.db.find(
      _db,
      where: (t) =>
          t.id.inSet(<protocol.UuidValue>{
            for (final id in unknown) _uuid(id),
          }) &
          t.keyId.notEquals(null),
    )) {
      if (!keys.canOpen(row.keyId!)) {
        locked.add(row.id!.uuid);
        continue;
      }
      _learnItem('studyset:${row.id!.uuid}', 'studyset', '', [
        (
          id: row.id!.uuid,
          e: (keyId: row.keyId, nonce: row.nonce, payload: row.payload),
        ),
      ]);
    }
    return locked;
  }

  /// [keyOfStudyset] for something about to be written into
  /// [studysetId]'s tree: refused on a device without the keys of an
  /// account that has them ([_refuseKeyless]).
  @override
  Future<String?> keyToWriteIn(String studysetId) async {
    _refuseKeyless();
    return await keyOfStudyset(studysetId);
  }

  /// Refuses every write of content on a device without the account's keys
  /// where the account has keys (the final reading of 22 Oct): it can open
  /// no record, so it can't tell which trees are private, and every tree
  /// would look readable to it.
  void _refuseKeyless() {
    if (!keys.canEncrypt && keys.accountHasKeys) {
      throw const PrivacyRefused(PrivacyRefusal.keysMissing);
    }
  }

  /// [keyOfStudyset] on [parents] already read, for reading many rows.
  String? treeKeyIn(Map<String, String?> parents, String studysetId) =>
      _nearestPrivate(parents, studysetId);

  /// Every studyset's tree key, for reading many rows at once; reading
  /// waits for no rewrite.
  Future<String? Function(String studysetId)> treeKeys() async {
    final parents = await _structure();
    final known = <String, String?>{};
    String? of(String id) =>
        known.putIfAbsent(id, () => treeKeyIn(parents, id));
    return of;
  }

  /// The key [studysetId] is private with by a signed record of its own;
  /// null where its privacy, if any, is its tree's.
  Future<String?> ownKeyOf(String studysetId) async {
    await _idle(studysetId);
    return _privateKeyOf(studysetId);
  }

  /// Refuses to work out a key while what the device saw couldn't be read:
  /// it might be all that stands between a replayed row and a readable
  /// write (the short reading of 22 Oct).
  void _refuseWhileDamaged() {
    if (ledger.damaged) {
      throw const PrivacyRefused(PrivacyRefusal.keysMissing);
    }
  }

  /// The key of the nearest studyset to [studysetId], itself or above,
  /// that has one: a signed record saying it is private, or the key its own
  /// row was last seen sealed with; null where none has.
  ///
  /// Each studyset on the way keeps its own key before any above it counts
  /// (the final reading of 22 Oct): `parentId` is a column the instance can
  /// change, so a topic it moves under another private studyset goes on
  /// with the key it had, and making that studyset readable never opens what
  /// is written in the topic. `parentId` isn't bound into a studyset's seal:
  /// a move on one device and an edit on another merge column by column, so
  /// the row would lock for no fault; the keys kept here guard it instead.
  /// In a cycle the studysets below it come first, then its members by id,
  /// so every member finds the same.
  String? _nearestPrivate(Map<String, String?> parents, String studysetId) {
    final path = <String>[];
    final seen = <String, int>{};
    String? current = studysetId;
    while (current != null) {
      if (seen.containsKey(current)) {
        final below = path.sublist(0, seen[current]);
        final cycle = path.sublist(seen[current]!)..sort();
        for (final id in [...below, ...cycle]) {
          if (_decided(id) case (:final keyId)) {
            return keyId;
          }
        }
        return null;
      }
      seen[current] = path.length;
      path.add(current);
      if (_decided(current) case (:final keyId)) {
        return keyId;
      }
      if (!parents.containsKey(current)) {
        return null;
      }
      current = parents[current];
    }
    return null;
  }

  /// The key the latest signed record about [studysetId] gives it; null
  /// where it was made readable, or nothing says.
  String? _privateKeyOf(String studysetId) => ledger.factOf(studysetId)?.keyId;

  /// What decides [studysetId]'s privacy on its own, before any studyset
  /// above it: the latest signed record about it (private with its key, or
  /// made readable: `keyId` null), else the key its own row was last seen
  /// sealed with; null where neither does, and its tree's decides. A
  /// studyset made readable by its own record stays readable wherever the
  /// instance moves it (the final reading of 22 Oct).
  ///
  /// A studyset in a shared space takes the space's latest key, after both
  /// (ADR 0044, D21, D22): only one copied there under new IDs, or brought
  /// by its members, has neither, so the instance moving a private
  /// studyset's rows into a space changes nothing.
  ({String? keyId})? _decided(String studysetId) {
    if (ledger.factOf(studysetId) case final fact?) {
      return (keyId: fact.keyId);
    }
    if (_itemKey('studyset:$studysetId') case final keyId?) {
      return (keyId: _latestFor(keyId));
    }
    if (_shared[studysetId] case final space?) {
      return (keyId: _spaceKey(space));
    }
    return null;
  }

  /// [keyId], or for a shared space's key, the latest of that space: new
  /// and changed rows take it, earlier ones keep theirs (D22).
  String _latestFor(String keyId) => switch (SpaceKeyId.parse(keyId)) {
    final id? => _spaceKey(id.space),
    null => keyId,
  };

  /// The latest key of the shared [space]; while none is open here, an ID
  /// naming the space that no key has, so reading locks what is readable
  /// and writing is refused ([_usable]).
  String _spaceKey(String space) =>
      spaceKeys?.latestOf(space)?.value ?? 'h1.$space.0.none';

  /// [keyId] for writing: refused where it is a shared space's and not
  /// open here.
  String? _usable(String? keyId) {
    if (keyId != null &&
        SpaceKeyId.parse(keyId) != null &&
        !keys.canOpen(keyId)) {
      throw const PrivacyRefused(PrivacyRefusal.spaceKeyMissing);
    }
    return keyId;
  }

  /// Refuses to give [studysetId] a privacy of its own where it is shared
  /// (D21).
  Future<void> _refuseShared(String studysetId) async {
    forgetTrees();
    await _structure();
    if (_shared.containsKey(studysetId)) {
      throw const PrivacyRefused(PrivacyRefusal.shared);
    }
  }

  /// The key [item] was last seen sealed with, unless a later signed record
  /// made the tree of that key readable, which releases it.
  String? _itemKey(String item) {
    final keyId = ledger.keyOfItem(item);
    if (keyId == null) {
      return null;
    }
    if (_ended(keyId)) {
      ledger.release(item);
      return null;
    }
    return keyId;
  }

  /// Whether a later signed record made the studyset of [keyId] readable.
  bool _ended(String keyId) {
    final id = ContentKeyId.parse(keyId);
    if (id?.studysetId case final studyset?) {
      final fact = ledger.factOf(studyset);
      return fact != null && fact.keyId == null && fact.at > id!.madeAt;
    }
    return false;
  }

  /// Keeps that [item] was seen sealed with [keyId] (the short reading of 22
  /// Oct): never an ended key, and never another studyset's key while the
  /// one kept still holds, as a replayed row could otherwise lead the item
  /// to a key a record ends, and its next edit be written readable.
  void _sawSealed(String item, String keyId) {
    if (_ended(keyId)) {
      return;
    }
    final kept = _itemKey(item);
    if (kept != null &&
        kept != keyId &&
        _scopeOfKey(kept) != _scopeOfKey(keyId)) {
      return;
    }
    ledger.sealedWith(item, keyId);
  }

  /// What the key [keyId] is for: a studyset, a shared space, or the
  /// person's own (both null). An item never goes from one to another by a
  /// row alone: a row sealed with a space's key could otherwise lead a course
  /// of the person's own to that key, for its members to read.
  static ({String? studyset, String? space}) _scopeOfKey(String keyId) => (
    studyset: ContentKeyId.parse(keyId)?.studysetId,
    space: SpaceKeyId.parse(keyId)?.space,
  );

  /// The key the course [courseId] and its steps are written with (ADR 0079;
  /// ADR 0084, D15): the person's own in their space, the latest of the
  /// shared [space] in one, but the key it was last seen sealed with before
  /// what the instance says of its space. Throws [PrivacyRefused] as
  /// [personalKey] does, or without a key of that space.
  Future<String?> keyOfCourse(String courseId, {required String? space}) async {
    await keys.refresh();
    return _writeKey(
      'course:$courseId',
      space == null ? await personalKey() : _spaceKey(space),
    );
  }

  /// The key rows in the shared [space] outside any studyset are sealed
  /// with, for reading them: null for the person's own space, whose rows
  /// [personalProtected] guards.
  String? keyReadIn(String? space) => space == null ? null : _spaceKey(space);

  /// The key [item], in a tree with [treeKey], is written with: the key the
  /// item has while it still holds, else the tree's. Refused on a device
  /// without the keys of an account that has them.
  String? _writeKey(String item, String? treeKey) {
    _refuseKeyless();
    final kept = _itemKey(item);
    return _usable(kept == null ? treeKey : _latestFor(kept));
  }

  @override
  Future<String?> keyOfItem(ItemKind kind, String id) => switch (kind) {
    ItemKind.card => keyOfCard(id),
    ItemKind.note => keyOfNote(id),
    ItemKind.step => keyOfStep(id),
  };

  /// The key the card [cardId]'s revisions are written with.
  Future<String?> keyOfCard(String cardId) async {
    final card = await protocol.Card.db.findById(_db, _uuid(cardId));
    final tree = card == null
        ? null
        : await keyOfStudyset(card.studysetId.uuid);
    if (ledger.keyOfItem('card:$cardId') == null) {
      _learnItem('card:$cardId', 'card_revision', 'card:$cardId', [
        for (final r in await protocol.CardRevision.db.find(
          _db,
          where: (t) =>
              t.cardId.equals(_uuid(cardId)) & t.keyId.notEquals(null),
        ))
          (
            id: r.id!.uuid,
            e: (keyId: r.keyId, nonce: r.nonce, payload: r.payload),
          ),
      ]);
    }
    return _writeKey('card:$cardId', tree);
  }

  /// The key the note [noteId]'s revisions are written with.
  Future<String?> keyOfNote(String noteId) async {
    final note = await protocol.Note.db.findById(_db, _uuid(noteId));
    final tree = note == null
        ? null
        : await keyOfStudyset(note.studysetId.uuid);
    if (ledger.keyOfItem('note:$noteId') == null) {
      _learnItem('note:$noteId', 'note_revision', 'note:$noteId', [
        for (final r in await protocol.NoteRevision.db.find(
          _db,
          where: (t) =>
              t.noteId.equals(_uuid(noteId)) & t.keyId.notEquals(null),
        ))
          (
            id: r.id!.uuid,
            e: (keyId: r.keyId, nonce: r.nonce, payload: r.payload),
          ),
      ]);
    }
    return _writeKey('note:$noteId', tree);
  }

  /// The key the practice item [itemId]'s revisions are written with (ADR
  /// 0082; ADR 0084, D15), its tree's, as a card's.
  Future<String?> keyOfPractice(String itemId) async {
    final item = await protocol.PracticeItem.db.findById(_db, _uuid(itemId));
    final tree = item == null
        ? null
        : await keyOfStudyset(item.studysetId.uuid);
    if (ledger.keyOfItem('practice:$itemId') == null) {
      _learnItem(
        'practice:$itemId',
        'practice_item_revision',
        'practice:$itemId',
        [
          for (final r in await protocol.PracticeItemRevision.db.find(
            _db,
            where: (t) =>
                t.itemId.equals(_uuid(itemId)) & t.keyId.notEquals(null),
          ))
            (
              id: r.id!.uuid,
              e: (keyId: r.keyId, nonce: r.nonce, payload: r.payload),
            ),
        ],
      );
    }
    return _writeKey('practice:$itemId', tree);
  }

  /// The key the learning path [pathId] is written with.
  Future<String?> keyOfPath(String pathId) async {
    final path = await protocol.LearningPath.db.findById(_db, _uuid(pathId));
    final tree = path == null
        ? null
        : await keyOfStudyset(path.studysetId.uuid);
    if (path != null && ledger.keyOfItem('path:$pathId') == null) {
      _learnItem(
        'path:$pathId',
        'learning_path',
        'studyset:${path.studysetId.uuid}',
        [
          (
            id: pathId,
            e: (keyId: path.keyId, nonce: path.nonce, payload: path.payload),
          ),
        ],
      );
    }
    return _writeKey('path:$pathId', tree);
  }

  /// The key the step [stepId]'s revisions are written with.
  Future<String?> keyOfStep(String stepId) async {
    final step = await protocol.LearningPathStep.db.findById(
      _db,
      _uuid(stepId),
    );
    final tree = step == null ? null : await _treeKeyOfPath(step.pathId.uuid);
    if (ledger.keyOfItem('step:$stepId') == null) {
      _learnItem(
        'step:$stepId',
        'learning_path_step_revision',
        'step:$stepId',
        [
          for (final r in await protocol.LearningPathStepRevision.db.find(
            _db,
            where: (t) =>
                t.stepId.equals(_uuid(stepId)) & t.keyId.notEquals(null),
          ))
            (
              id: r.id!.uuid,
              e: (keyId: r.keyId, nonce: r.nonce, payload: r.payload),
            ),
        ],
      );
    }
    return _writeKey('step:$stepId', tree);
  }

  /// The key an answer given in the step [stepId] is written with.
  Future<String?> keyOfAnswer(String stepId) async =>
      _writeKey('answers:$stepId', await keyOfStep(stepId));

  /// The key the PDF [pdfId] is written with, in [studysetId]'s tree.
  Future<String?> keyOfPdf(String pdfId, String studysetId) async {
    final tree = await keyOfStudyset(studysetId);
    if (ledger.keyOfItem('pdf:$pdfId') == null) {
      if (await protocol.PdfSource.db.findById(_db, _uuid(pdfId))
          case final pdf?) {
        _learnItem(
          'pdf:$pdfId',
          'pdf_source',
          'studyset:${pdf.studysetId.uuid}',
          [
            (
              id: pdfId,
              e: (keyId: pdf.keyId, nonce: pdf.nonce, payload: pdf.payload),
            ),
          ],
        );
      }
    }
    return _writeKey('pdf:$pdfId', tree);
  }

  /// The key a new or changed studyset's own row is written with.
  Future<String?> keyOfStudysetRow(String studysetId) async {
    final tree = await keyOfStudyset(studysetId);
    if (ledger.keyOfItem('studyset:$studysetId') == null) {
      if (await protocol.Studyset.db.findById(_db, _uuid(studysetId))
          case final row?) {
        _learnItem('studyset:$studysetId', 'studyset', '', [
          (
            id: studysetId,
            e: (keyId: row.keyId, nonce: row.nonce, payload: row.payload),
          ),
        ]);
      }
    }
    return _writeKey('studyset:$studysetId', tree);
  }

  /// Learns [item]'s key from its own sealed [rows] of [table], [bound] as
  /// they are stored, before a write decides on a key (the final reading of
  /// 22 Oct): a row that doesn't open for [item] (pointed at it by the
  /// instance) teaches nothing.
  void _learnItem(
    String item,
    String table,
    String bound,
    List<({String id, Envelope e})> rows,
  ) {
    for (final row in rows) {
      final keyId = row.e.keyId;
      if (keyId == null || !keys.canOpen(keyId)) {
        continue;
      }
      if (open(row.e, table: table, id: row.id, bound: bound)
          case Readable(:final payload) when payload.lengthInBytes > 0) {
        _sawSealed(item, keyId);
      }
    }
  }

  Future<String?> _treeKeyOfPath(String pathId) async {
    final path = await protocol.LearningPath.db.findById(_db, _uuid(pathId));
    return path == null ? null : await keyOfStudyset(path.studysetId.uuid);
  }

  /// The key a new top-level studyset is written with: a key of its own
  /// where this device can encrypt (new studysets are private, ADR 0017,
  /// D5), readable for an account without keys (D8); the latest key of the
  /// shared space it was placed in (Halkyon's ADR 0044, D21). Throws
  /// [PrivacyRefused] on a device without the keys of an account that has
  /// them, or without a key of that space.
  Future<String?> keyOfNewTopLevel(String studysetId) async {
    await keys.refresh();
    if (spaces?.placedSpaceOf(studysetId) case final space?) {
      _refuseKeyless();
      return _usable(_spaceKey(space));
    }
    if (keys.canEncrypt) {
      return await keys.newStudysetKey(studysetId);
    }
    if (keys.accountHasKeys) {
      throw const PrivacyRefused(PrivacyRefusal.keysMissing);
    }
    return null;
  }

  /// The key the person's tags and settings are written with: their
  /// personal key; null for an account without keys (D8). Throws
  /// [PrivacyRefused] on a device without the keys of an account that has
  /// them: tags and settings are read-only there.
  Future<String?> personalKey() async {
    await keys.refresh();
    if (keys.canEncrypt) {
      return await keys.personalKey();
    }
    if (keys.accountHasKeys) {
      throw const PrivacyRefused(PrivacyRefusal.keysMissing);
    }
    return null;
  }

  /// What a sealed settings row starts with, before its version vector (2
  /// bytes of length, then JSON: each device's count of writes) and the
  /// payload (the short reading of 22 Oct).
  static final _versionMark = utf8.encode('HLKV');

  /// The sealed settings [rows] (opened, by their ids) without their
  /// version vectors, leaving out those that aren't read (the final reading
  /// of 22 Oct):
  /// - a row this device folded away, whatever is handed back;
  /// - a row older than any version this device has seen of the person's
  ///   settings, or than another row read with it (its own earlier one, a
  ///   row written over, or one folded away elsewhere), so withholding a
  ///   newer row and handing back an older one rolls nothing back;
  /// - one without a vector (sealed before settings had them, or under the
  ///   short reading's counter, `HLKS`): dropped, as nothing sealed so was
  ///   released.
  ///
  /// A row with news from any device is taken, so two devices' changes at
  /// once both count. A blank one is as it is.
  Map<String, ByteData> settingsWithoutCounters(Map<String, ByteData> rows) {
    final read = <String, ({Map<String, int> vector, ByteData payload})>{};
    final blank = <String, ByteData>{};
    for (final MapEntry(key: rowId, value: payload) in rows.entries) {
      if (payload.lengthInBytes == 0) {
        blank[rowId] = payload;
      } else if (!ledger.foldedSettings(rowId)) {
        if (_versioned(payload) case final versioned?) {
          read[rowId] = versioned;
        }
      }
    }
    final newest = [
      ...ledger.settingsFrontier.values,
      for (final row in read.values) row.vector,
    ];
    final kept = {
      for (final MapEntry(key: rowId, value: row) in read.entries)
        if (!newest.any(
          (seen) => PrivacyLedger.isOlderVersion(row.vector, than: seen),
        ))
          rowId: row,
    };
    // A row seen as newest that is gone, without this device folding it
    // and without a row covering it (as another device's fold leaves), was
    // taken away: the rows it doesn't cover are left out too, as what it
    // said might outweigh them (the final reading of 22 Oct; another
    // device's older Count me on is never read alone).
    for (final MapEntry(key: rowId, value: seen)
        in ledger.settingsFrontier.entries) {
      if (read.containsKey(rowId) || ledger.foldedSettings(rowId)) {
        continue;
      }
      if (kept.values.any((row) => _covers(row.vector, seen))) {
        continue;
      }
      kept.removeWhere((_, row) => !_covers(row.vector, seen));
    }
    for (final MapEntry(key: rowId, value: row) in kept.entries) {
      ledger.sawSettingsVersion(rowId, row.vector);
    }
    return {
      ...blank,
      for (final MapEntry(key: rowId, value: row) in kept.entries)
        rowId: row.payload,
    };
  }

  /// Whether [vector] has every count of [seen] at least.
  static bool _covers(Map<String, int> vector, Map<String, int> seen) =>
      seen.entries.every((e) => (vector[e.key] ?? 0) >= e.value);

  /// [payload]'s version vector and the payload after it; null without one.
  ({Map<String, int> vector, ByteData payload})? _versioned(
    ByteData payload,
  ) {
    final bytes = Uint8List.sublistView(payload);
    final mark = _versionMark.length;
    if (bytes.length < mark + 2 || !_startsWith(bytes, _versionMark)) {
      return null;
    }
    final length = bytes[mark] << 8 | bytes[mark + 1];
    if (bytes.length < mark + 2 + length) {
      return null;
    }
    try {
      final json = jsonDecode(
        utf8.decode(Uint8List.sublistView(bytes, mark + 2, mark + 2 + length)),
      );
      return (
        vector: {
          if (json case final Map<String, Object?> map)
            for (final MapEntry(:key, :value) in map.entries)
              if (value case final int count) key: count,
        },
        payload: ByteData.sublistView(bytes, mark + 2 + length),
      );
    } on FormatException {
      return null;
    }
  }

  /// The settings row [rowId]'s [payload] with this device's next version in
  /// front, to be sealed: newer than every version seen, so it stands for
  /// all it folds and writes over.
  ByteData settingsWithCounter(String rowId, ByteData payload) {
    if (payload.lengthInBytes == 0) {
      return payload;
    }
    final device = ledger.deviceId;
    final vector = <String, int>{};
    for (final seen in ledger.settingsFrontier.values) {
      for (final MapEntry(key: d, value: count) in seen.entries) {
        if (count > (vector[d] ?? 0)) {
          vector[d] = count;
        }
      }
    }
    vector[device] = (vector[device] ?? 0) + 1;
    ledger.sawSettingsVersion(rowId, vector);
    final json = utf8.encode(jsonEncode(vector));
    return ByteData.sublistView(
      Uint8List.fromList([
        ..._versionMark,
        json.length >> 8,
        json.length & 0xff,
        ...json,
        ...Uint8List.sublistView(payload),
      ]),
    );
  }

  /// Keeps that the settings row [rowId] was folded away here: never read
  /// again.
  void foldedSettings(String rowId) => ledger.foldSettings(rowId);

  /// Whether a readable tag or settings row is no longer trusted: this
  /// device sealed the person's once their personal key existed.
  bool get personalProtected => ledger.personalSealed;

  /// [envelope]'s payload opened for its [table], row [id], [column] and
  /// the row it is [bound] to: a revision's `card:`, `note:` or `step:`, an
  /// answer's `step:`, a path's or a PDF's `studyset:`, empty for rows whose
  /// key no other row decides (the final reading of 22 Oct). Required, so no
  /// row is opened without what it belongs to.
  Opened open(
    Envelope envelope, {
    required String table,
    required String id,
    required String bound,
    String column = 'payload',
  }) => this.envelope.open(
    envelope,
    table: table,
    id: id,
    column: column,
    bound: bound,
  );

  /// The row [id] of [table] of [item], [bound] as [open] says, in a tree
  /// with [treeKey] (for tags and settings, [protected] once readable ones
  /// aren't trusted), opened: sealed and opened, its key is kept as the
  /// item's, which only a row bound to it can be (the final reading of 22
  /// Oct); readable without the account's signature where privacy holds,
  /// [Locked].
  Opened openItem(
    Envelope envelope, {
    required String table,
    required String id,
    required String bound,
    required String item,
    required String? treeKey,
    bool protected = false,
    String column = 'payload',
  }) {
    final opened = open(
      envelope,
      table: table,
      id: id,
      column: column,
      bound: bound,
    );
    return _asItem(
      envelope,
      opened,
      item: item,
      treeKey: treeKey,
      protected: protected,
    );
  }

  /// Each of [rows] opened as [openItem] opens it, in order, those not
  /// opened yet this session at once and off the isolate that draws the
  /// screen where there is another (the developer's, 18 Nov 2026: a
  /// library's card revisions, opened one by one, froze it for seconds).
  Future<List<Opened>> openItems(List<ItemToOpen> rows) async {
    final opened = await envelope.openAll([
      for (final row in rows)
        (
          envelope: row.envelope,
          table: row.table,
          id: row.id,
          column: row.column,
          bound: row.bound,
        ),
    ]);
    return [
      for (final (index, row) in rows.indexed)
        _asItem(
          row.envelope,
          opened[index],
          item: row.item,
          treeKey: row.treeKey,
          protected: row.protected,
        ),
    ];
  }

  /// [opened], from [envelope], as [item]'s ([openItem]).
  Opened _asItem(
    Envelope envelope,
    Opened opened, {
    required String item,
    required String? treeKey,
    required bool protected,
  }) {
    if (opened case Readable(:final payload) when payload.lengthInBytes > 0) {
      if (envelope.keyId case final keyId?) {
        _sawSealed(item, keyId);
        return opened;
      }
      final private = protected || treeKey != null || _itemKey(item) != null;
      if (private && !opened.trusted) {
        return const Locked();
      }
    }
    return opened;
  }

  /// [plain] sealed with [keyId] for its [table], row [id], [column] and
  /// the row it is [bound] to ([open]); readable without, and signed where
  /// this device can. A sealed row's key is kept as [item]'s.
  Envelope seal(
    ByteData plain, {
    required String? keyId,
    required String table,
    required String id,
    required String bound,
    String column = 'payload',
    String? item,
  }) {
    final sealed = envelope.seal(
      plain,
      keyId: keyId,
      table: table,
      id: id,
      column: column,
      bound: bound,
    );
    if (item != null && keyId != null) {
      _sawSealed(item, keyId);
    }
    return sealed;
  }

  /// Each step's tree key, for reading the answers of [stepIds] (every
  /// step's with null) at once.
  Future<String? Function(String stepId)> stepTreeKeys(
    Set<String>? stepIds,
  ) async {
    final treeKey = await treeKeys();
    final pathOf = {
      for (final step in await protocol.LearningPathStep.db.find(
        _db,
        where: stepIds == null
            ? null
            : (t) => t.id.inSet(<protocol.UuidValue>{
                for (final id in stepIds) _uuid(id),
              }),
      ))
        step.id!.uuid: step.pathId.uuid,
    };
    final studysetOf = {
      for (final path in await protocol.LearningPath.db.find(_db))
        path.id!.uuid: path.studysetId.uuid,
    };
    String? of(String stepId) => switch (studysetOf[pathOf[stepId]]) {
      final studyset? => treeKey(studyset),
      null => null,
    };
    return of;
  }

  /// The edits in [studysetId]'s private scope written readable without the
  /// account's signature (a device without the keys, while it was made
  /// private; or the instance), each with what it says: locked until the
  /// person, having seen them, takes them in ([adoptUnsigned], the final
  /// reading of 22 Oct).
  Future<List<UnsignedEdit>> unsignedIn(String studysetId) async {
    final ids = {for (final id in await scopeOf(studysetId)) _uuid(id)};
    final edits = <UnsignedEdit>[];
    void add(
      UnsignedEditKind kind,
      String table,
      String id,
      String bound,
      Envelope e, {
      String column = 'payload',
    }) {
      if (e.keyId != null || e.payload.lengthInBytes == 0) {
        return;
      }
      if (open(e, table: table, id: id, bound: bound, column: column)
          case Readable(trusted: false, :final payload)) {
        edits.add(
          UnsignedEdit(
            kind: kind,
            table: table,
            id: id,
            preview: kind == UnsignedEditKind.answer
                ? _shortened(
                    utf8.decode(
                      Uint8List.sublistView(payload),
                      allowMalformed: true,
                    ),
                  )
                : previewOf(payload),
            payload: payload,
          ),
        );
      }
    }

    for (final r in await protocol.Studyset.db.find(
      _db,
      where: (t) => t.id.inSet(ids) & t.keyId.equals(null),
    )) {
      add(UnsignedEditKind.studyset, 'studyset', r.id!.uuid, '', (
        keyId: r.keyId,
        nonce: r.nonce,
        payload: r.payload,
      ));
    }
    final cards = {
      for (final card in await protocol.Card.db.find(
        _db,
        where: (t) => t.studysetId.inSet(ids),
      ))
        card.id!,
    };
    for (final r in await protocol.CardRevision.db.find(
      _db,
      where: (t) => t.cardId.inSet(cards) & t.keyId.equals(null),
    )) {
      add(
        UnsignedEditKind.card,
        'card_revision',
        r.id!.uuid,
        'card:${r.cardId.uuid}',
        (keyId: r.keyId, nonce: r.nonce, payload: r.payload),
      );
    }
    final notes = {
      for (final note in await protocol.Note.db.find(
        _db,
        where: (t) => t.studysetId.inSet(ids),
      ))
        note.id!,
    };
    for (final r in await protocol.NoteRevision.db.find(
      _db,
      where: (t) => t.noteId.inSet(notes) & t.keyId.equals(null),
    )) {
      add(
        UnsignedEditKind.note,
        'note_revision',
        r.id!.uuid,
        'note:${r.noteId.uuid}',
        (keyId: r.keyId, nonce: r.nonce, payload: r.payload),
      );
    }
    final practice = await _practiceItemsIn(ids);
    for (final r in await protocol.PracticeItemRevision.db.find(
      _db,
      where: (t) => t.itemId.inSet(practice) & t.keyId.equals(null),
    )) {
      add(
        UnsignedEditKind.practice,
        'practice_item_revision',
        r.id!.uuid,
        'practice:${r.itemId.uuid}',
        (keyId: r.keyId, nonce: r.nonce, payload: r.payload),
      );
    }
    final paths = await protocol.LearningPath.db.find(
      _db,
      where: (t) => t.studysetId.inSet(ids),
    );
    for (final r in paths) {
      add(
        UnsignedEditKind.path,
        'learning_path',
        r.id!.uuid,
        'studyset:${r.studysetId.uuid}',
        (keyId: r.keyId, nonce: r.nonce, payload: r.payload),
      );
    }
    final steps = {
      for (final step in await protocol.LearningPathStep.db.find(
        _db,
        where: (t) => t.pathId.inSet({for (final path in paths) path.id!}),
      ))
        step.id!,
    };
    for (final r in await protocol.LearningPathStepRevision.db.find(
      _db,
      where: (t) => t.stepId.inSet(steps) & t.keyId.equals(null),
    )) {
      add(
        UnsignedEditKind.step,
        'learning_path_step_revision',
        r.id!.uuid,
        'step:${r.stepId.uuid}',
        (keyId: r.keyId, nonce: r.nonce, payload: r.payload),
      );
    }
    for (final r in await protocol.LearningPathAnswer.db.find(
      _db,
      where: (t) => t.stepId.inSet(steps) & t.keyId.equals(null),
    )) {
      if (r.answer case final text?) {
        if (answerEnvelope(r.keyId, r.nonce, text) case final e?) {
          add(
            UnsignedEditKind.answer,
            'learning_path_answer',
            r.id!.uuid,
            'step:${r.stepId.uuid}',
            e,
            column: 'answer',
          );
        }
      }
    }
    for (final r in await protocol.PdfSource.db.find(
      _db,
      where: (t) => t.studysetId.inSet(ids) & t.keyId.equals(null),
    )) {
      add(
        UnsignedEditKind.pdf,
        'pdf_source',
        r.id!.uuid,
        'studyset:${r.studysetId.uuid}',
        (keyId: r.keyId, nonce: r.nonce, payload: r.payload),
      );
    }
    return edits;
  }

  /// What a payload says, for the person to see before taking it in: the
  /// text of its titles, sides and documents, shortened; empty for none.
  static String previewOf(ByteData payload) {
    final parts = <String>[];
    void visit(Object? value, [String? key]) {
      switch (value) {
        case final String text
            when const {
              'insert',
              'title',
              'front',
              'back',
              'text',
              'name',
              'reading',
              'fileName',
            }.contains(key):
          if (text.trim().isNotEmpty) {
            parts.add(text.trim());
          }
        case final Map<String, Object?> map:
          map.forEach((key, value) => visit(value, key));
        case final List<Object?> list:
          for (final item in list) {
            visit(item, key);
          }
      }
    }

    visit(_json(payload));
    return _shortened(parts.join(' · '));
  }

  static String _shortened(String text) {
    final flat = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return flat.length <= 120 ? flat : '${flat.substring(0, 119)}…';
  }

  /// Takes in exactly the edits [listed] ([unsignedIn]), once the person
  /// saw and confirmed them: each is sealed with the tree's key as theirs,
  /// and only while it still says what was listed; nothing else readable
  /// is taken in (the final reading of 22 Oct). Returns how many rows or
  /// files are still left.
  Future<int> adoptUnsigned(
    String studysetId,
    List<UnsignedEdit> listed,
  ) async {
    final keyId = _privateKeyOf(studysetId);
    if (keyId == null || !keys.canEncrypt) {
      throw const PrivacyRefused(PrivacyRefusal.keysMissing);
    }
    _unmovable.clear();
    return await rekeyTree(
      studysetId,
      keyId,
      adoptOnly: {
        for (final edit in listed) '${edit.table}|${edit.id}': edit.payload,
      },
    );
  }

  /// Whether anything in the studysets [ids] is sealed: a studyset, a card's
  /// or a note's revision, a path, a step's revision or a PDF. Publishing
  /// refuses on the device then, before any tag's name goes out (the short
  /// reading of 22 Oct).
  Future<bool> holdsSealed(Set<String> ids) async {
    final uuids = {for (final id in ids) _uuid(id)};
    if (await protocol.Studyset.db.count(
          _db,
          where: (t) => t.id.inSet(uuids) & t.keyId.notEquals(null),
        ) >
        0) {
      return true;
    }
    final cards = {
      for (final card in await protocol.Card.db.find(
        _db,
        where: (t) => t.studysetId.inSet(uuids),
      ))
        card.id!,
    };
    final notes = {
      for (final note in await protocol.Note.db.find(
        _db,
        where: (t) => t.studysetId.inSet(uuids),
      ))
        note.id!,
    };
    final paths = {
      for (final path in await protocol.LearningPath.db.find(
        _db,
        where: (t) => t.studysetId.inSet(uuids),
      ))
        path.id!,
    };
    final steps = {
      for (final step in await protocol.LearningPathStep.db.find(
        _db,
        where: (t) => t.pathId.inSet(paths),
      ))
        step.id!,
    };
    final practice = await _practiceItemsIn(uuids);
    return await protocol.CardRevision.db.count(
              _db,
              where: (t) => t.cardId.inSet(cards) & t.keyId.notEquals(null),
            ) >
            0 ||
        await protocol.NoteRevision.db.count(
              _db,
              where: (t) => t.noteId.inSet(notes) & t.keyId.notEquals(null),
            ) >
            0 ||
        await protocol.PracticeItemRevision.db.count(
              _db,
              where: (t) => t.itemId.inSet(practice) & t.keyId.notEquals(null),
            ) >
            0 ||
        await protocol.LearningPath.db.count(
              _db,
              where: (t) => t.id.inSet(paths) & t.keyId.notEquals(null),
            ) >
            0 ||
        await protocol.LearningPathStepRevision.db.count(
              _db,
              where: (t) => t.stepId.inSet(steps) & t.keyId.notEquals(null),
            ) >
            0 ||
        await protocol.PdfSource.db.count(
              _db,
              where: (t) => t.studysetId.inSet(uuids) & t.keyId.notEquals(null),
            ) >
            0;
  }

  /// The ids of [studysetId] and every studyset inside it.
  Future<Set<String>> treeOf(String studysetId) async {
    final children = <String, List<String>>{};
    for (final MapEntry(key: id, value: parent)
        in (await _structure()).entries) {
      if (parent != null) {
        (children[parent] ??= []).add(id);
      }
    }
    final tree = <String>{};
    final queue = [studysetId];
    while (queue.isNotEmpty) {
      final id = queue.removeLast();
      if (tree.add(id)) {
        queue.addAll(children[id] ?? const []);
      }
    }
    return tree;
  }

  /// [studysetId]'s tree without the studysets inside it that a signed
  /// record of their own makes private or readable: those keep theirs (the
  /// final reading of 22 Oct).
  Future<Set<String>> scopeOf(String studysetId) async {
    final parents = await _structure();
    final children = <String, List<String>>{};
    for (final MapEntry(key: id, value: parent) in parents.entries) {
      if (parent != null) {
        (children[parent] ??= []).add(id);
      }
    }
    final scope = <String>{};
    final queue = [studysetId];
    while (queue.isNotEmpty) {
      final id = queue.removeLast();
      if (id != studysetId && ledger.factOf(id) != null) {
        continue;
      }
      if (scope.add(id)) {
        queue.addAll(children[id] ?? const []);
      }
    }
    return scope;
  }

  /// Makes [studysetId]'s tree private, or readable (ADR 0019): a signed
  /// record says so, then every row and file of it is written anew
  /// ([rekeyTree]). Made private, it keeps the key it has; made readable,
  /// the record ends its keys, which every device then forgets for its
  /// items. Re-running finishes what an earlier run left. Returns how many
  /// rows couldn't be sealed or opened. Throws [PrivacyRefused] where this
  /// device can't encrypt.
  Future<int> setPrivate(
    String studysetId, {
    required bool private,
    bool foreign = false,
  }) async {
    if (!keys.canEncrypt) {
      throw const PrivacyRefused(PrivacyRefusal.keysMissing);
    }
    await _idle(studysetId);
    await _refuseShared(studysetId);
    // Readable rows nobody signed are its content only while it is
    // readable; in a private tree they could be the instance's.
    final adopt = await keyOfStudyset(studysetId) == null;
    final String? keyId;
    if (private) {
      keyId =
          _privateKeyOf(studysetId) ?? await keys.newStudysetKey(studysetId);
    } else {
      if (_privateKeyOf(studysetId) != null) {
        await keys.recordReadable(studysetId);
      }
      keyId = null;
    }
    return await rekeyTree(
      studysetId,
      keyId,
      adopt: adopt,
      foreign: foreign,
    );
  }

  /// Seals everything in [studysetId]'s scope ([scopeOf]) anew with
  /// [keyId], or makes it readable with null: the studysets (their top
  /// row last), their cards', notes' and steps' revisions, their paths, the
  /// answers given in them and their PDFs, each opened with the key it has
  /// and written back in place (the payload's columns only, as blanking
  /// is). Readable rows nobody signed are sealed only where [adopt] (this
  /// device makes the tree private, so they are its content); otherwise
  /// they stay locked, as the instance could have made them up. Its files
  /// go along ([files]). Kept as under way until it finishes, so an
  /// interrupted one is finished later ([maintain]); writes into the tree
  /// wait meanwhile. Returns how many rows or files couldn't be sealed or
  /// opened.
  Future<int> rekeyTree(
    String studysetId,
    String? keyId, {
    bool adopt = false,
    bool foreign = false,
    Map<String, ByteData> adoptOnly = const {},
    bool sweep = false,
  }) => _rewrites.run(() async {
    final running = _Running();
    _running.add(running);
    forgetTrees();
    final rewrite = (studysetId: studysetId, keyId: keyId, adopt: adopt);
    ledger.begin(rewrite);
    try {
      final scope = await scopeOf(studysetId);
      running.scope = {...await treeOf(studysetId)};
      final left = await _rekeyAndSync(
        studysetIds: scope,
        cardIds: null,
        keyId: keyId,
        adopt: adopt,
        adoptOnly: adoptOnly,
        foreign: foreign,
        top: studysetId,
        sweep: sweep,
      );
      // Kept as owed while a file couldn't be moved, to be tried again; a
      // row that doesn't open is the sweep's.
      if (left.files == 0) {
        ledger.finish(rewrite);
      }
      if (keyId != null) {
        unsealed[studysetId] = left.rows + left.files;
      } else {
        unsealed.remove(studysetId);
      }
      return left.rows + left.files;
    } on Object {
      // Cut short: partly readable until it is finished.
      if (keyId != null) {
        unsealed[studysetId] = 1;
      }
      rethrow;
    } finally {
      forgetTrees();
      _running.remove(running);
      running.done.complete();
      await ledger.flush();
    }
  });

  /// Whether [studysetId] is private but something in it may still be
  /// readable or unsealed: what the last rewrite or sweep left, or a
  /// rewrite still owed (the short reading of 22 Oct).
  bool partlyReadable(String studysetId) =>
      (unsealed[studysetId] ?? 0) > 0 ||
      ledger.pending.any((p) => p.studysetId == studysetId);

  /// Seals the cards [cardIds] anew with [keyId] (null: readable), their
  /// revisions and files: the person moves them into a tree with that key,
  /// so whatever key they had is theirs to change. Readable revisions
  /// nobody signed are sealed only where [adopt]. Returns how many couldn't
  /// be.
  Future<int> rekeyCards(
    Set<String> cardIds,
    String? keyId, {
    bool adopt = false,
  }) => _rewrites.run(() async {
    // Cards on their own: every write waits (a move is short).
    final running = _Running();
    _running.add(running);
    try {
      final left = await _rekeyAndSync(
        studysetIds: const {},
        cardIds: cardIds,
        keyId: keyId,
        adopt: adopt,
        adoptOnly: const {},
        foreign: true,
        top: null,
        sweep: false,
      );
      return left.rows + left.files;
    } finally {
      _running.remove(running);
      running.done.complete();
      await ledger.flush();
    }
  });

  Future<({int rows, int files})> _rekeyAndSync({
    required Set<String> studysetIds,
    required Set<String>? cardIds,
    required String? keyId,
    required bool adopt,
    required Map<String, ByteData> adoptOnly,
    required bool foreign,
    required String? top,
    required bool sweep,
  }) async {
    final written = <bool>[false];
    try {
      return await _rekey(
        studysetIds: studysetIds,
        cardIds: cardIds,
        keyId: keyId,
        adopt: adopt,
        adoptOnly: adoptOnly,
        foreign: foreign,
        top: top,
        sweep: sweep,
        written: written,
      );
    } finally {
      if (written.first) {
        requestSync?.call();
      }
    }
  }

  /// Whether [rowKey] is a key a rewrite of [top] to [keyId] may change: none
  /// (readable), the target key itself, one whose signed ID names [top] (its
  /// own older keys), or any where the person moves it ([foreign]). Rows
  /// under another studyset's key, which the instance could have moved into
  /// this tree, are left as they are (the short reading of 22 Oct).
  bool _ownKey(String? rowKey, String? keyId, String? top, bool foreign) =>
      rowKey == null ||
      rowKey == keyId ||
      foreign ||
      (top != null && ContentKeyId.parse(rowKey)?.studysetId == top);

  Future<({int rows, int files})> _rekey({
    required Set<String> studysetIds,
    required Set<String>? cardIds,
    required String? keyId,
    required bool adopt,
    required Map<String, ByteData> adoptOnly,
    required bool foreign,
    required String? top,
    required bool sweep,
    required List<bool> written,
  }) async {
    final ids = {for (final id in studysetIds) _uuid(id)};
    var left = 0;
    var filesLeft = 0;
    // A sweep looks only at rows not under the key already (the final
    // reading of 22 Oct): a merge costs what it brought, not the tree.
    final only = sweep ? keyId : null;

    final studysets = ids.isEmpty
        ? const <protocol.Studyset>[]
        : await protocol.Studyset.db.find(_db, where: (t) => t.id.inSet(ids));
    final cards = cardIds != null
        ? {for (final id in cardIds) _uuid(id)}
        : {
            for (final card in await protocol.Card.db.find(
              _db,
              where: (t) => t.studysetId.inSet(ids),
            ))
              card.id!,
          };
    final cardRevisions = cards.isEmpty
        ? const <protocol.CardRevision>[]
        : await protocol.CardRevision.db.find(
            _db,
            where: only == null
                ? (t) => t.cardId.inSet(cards)
                : (t) =>
                      t.cardId.inSet(cards) &
                      (t.keyId.equals(null) | t.keyId.notEquals(only)),
          );
    final notes = ids.isEmpty
        ? const <protocol.UuidValue>{}
        : {
            for (final note in await protocol.Note.db.find(
              _db,
              where: (t) => t.studysetId.inSet(ids),
            ))
              note.id!,
          };
    final noteRevisions = notes.isEmpty
        ? const <protocol.NoteRevision>[]
        : await protocol.NoteRevision.db.find(
            _db,
            where: only == null
                ? (t) => t.noteId.inSet(notes)
                : (t) =>
                      t.noteId.inSet(notes) &
                      (t.keyId.equals(null) | t.keyId.notEquals(only)),
          );
    final practice = await _practiceItemsIn(ids);
    final practiceRevisions = practice.isEmpty
        ? const <protocol.PracticeItemRevision>[]
        : await protocol.PracticeItemRevision.db.find(
            _db,
            where: only == null
                ? (t) => t.itemId.inSet(practice)
                : (t) =>
                      t.itemId.inSet(practice) &
                      (t.keyId.equals(null) | t.keyId.notEquals(only)),
          );
    final paths = ids.isEmpty
        ? const <protocol.LearningPath>[]
        : await protocol.LearningPath.db.find(
            _db,
            where: (t) => t.studysetId.inSet(ids),
          );
    final steps = paths.isEmpty
        ? const <protocol.UuidValue>{}
        : {
            for (final step in await protocol.LearningPathStep.db.find(
              _db,
              where: (t) =>
                  t.pathId.inSet({for (final path in paths) path.id!}),
            ))
              step.id!,
          };
    final stepRevisions = steps.isEmpty
        ? const <protocol.LearningPathStepRevision>[]
        : await protocol.LearningPathStepRevision.db.find(
            _db,
            where: only == null
                ? (t) => t.stepId.inSet(steps)
                : (t) =>
                      t.stepId.inSet(steps) &
                      (t.keyId.equals(null) | t.keyId.notEquals(only)),
          );
    final pdfs = ids.isEmpty
        ? const <protocol.PdfSource>[]
        : await protocol.PdfSource.db.find(
            _db,
            where: (t) => t.studysetId.inSet(ids),
          );

    _Row row(
      String table,
      String id,
      String bound,
      String item,
      String? rowKey,
      ByteData? nonce,
      ByteData payload,
    ) {
      final current = (keyId: rowKey, nonce: nonce, payload: payload);
      return (
        table: table,
        id: id,
        bound: bound,
        item: item,
        current: current,
        opened: open(current, table: table, id: id, bound: bound),
      );
    }

    /// Whether the person took in the row [row] as it says [payload]: listed
    /// so, and unchanged since.
    bool listed(String row, ByteData payload) => switch (adoptOnly[row]) {
      final shown? => _same(shown, payload),
      null => false,
    };

    // Every row with an envelope, opened once (yielding now and then, so a
    // large tree never holds the screen); the top studyset's last. A sweep
    // skips rows under the key already.
    final rows = <_Row>[];
    Future<void> add(
      String table,
      String id,
      String bound,
      String item,
      String? rowKey,
      ByteData? nonce,
      ByteData payload,
    ) async {
      if (only != null && rowKey == only) {
        return;
      }
      rows.add(row(table, id, bound, item, rowKey, nonce, payload));
      if (rows.length % 64 == 0) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    for (final r in cardRevisions) {
      await add(
        'card_revision',
        r.id!.uuid,
        'card:${r.cardId.uuid}',
        'card:${r.cardId.uuid}',
        r.keyId,
        r.nonce,
        r.payload,
      );
    }
    for (final r in noteRevisions) {
      await add(
        'note_revision',
        r.id!.uuid,
        'note:${r.noteId.uuid}',
        'note:${r.noteId.uuid}',
        r.keyId,
        r.nonce,
        r.payload,
      );
    }
    for (final r in practiceRevisions) {
      await add(
        'practice_item_revision',
        r.id!.uuid,
        'practice:${r.itemId.uuid}',
        'practice:${r.itemId.uuid}',
        r.keyId,
        r.nonce,
        r.payload,
      );
    }
    for (final r in paths) {
      await add(
        'learning_path',
        r.id!.uuid,
        'studyset:${r.studysetId.uuid}',
        'path:${r.id!.uuid}',
        r.keyId,
        r.nonce,
        r.payload,
      );
    }
    for (final r in stepRevisions) {
      await add(
        'learning_path_step_revision',
        r.id!.uuid,
        'step:${r.stepId.uuid}',
        'step:${r.stepId.uuid}',
        r.keyId,
        r.nonce,
        r.payload,
      );
    }
    for (final r in pdfs) {
      await add(
        'pdf_source',
        r.id!.uuid,
        'studyset:${r.studysetId.uuid}',
        'pdf:${r.id!.uuid}',
        r.keyId,
        r.nonce,
        r.payload,
      );
    }
    for (final r in [
      ...studysets.where((r) => r.id!.uuid != top),
      ...studysets.where((r) => r.id!.uuid == top),
    ]) {
      await add(
        'studyset',
        r.id!.uuid,
        '',
        'studyset:${r.id!.uuid}',
        r.keyId,
        r.nonce,
        r.payload,
      );
    }

    /// Whether [r] may be written anew: it opened, and a readable one
    /// nobody signed only where [adopt].
    bool movable(_Row r) =>
        _ownKey(r.current.keyId, keyId, top, foreign) &&
        switch (r.opened) {
          Locked() => false,
          Readable(:final payload, :final trusted) =>
            trusted ||
                adopt ||
                payload.lengthInBytes == 0 ||
                r.current.keyId != null ||
                listed('${r.table}|${r.id}', payload),
        };

    // The files under another key, each added anew under this one.
    final swaps = <String, String>{};
    if (files case final files?) {
      final named = <String>{
        for (final r in rows)
          if (movable(r))
            if (r.opened case Readable(:final payload)) ...assetsIn(payload),
      };
      for (final asset in named) {
        try {
          if (!await files.exists(asset)) {
            // Named, but no such file: nothing to move, nothing missed.
            continue;
          }
          final fileKey = await files.keyIdOf(asset);
          if (fileKey == keyId || !_ownKey(fileKey, keyId, top, foreign)) {
            continue;
          }
          final plain = await files.plainOf(asset);
          if (plain == null) {
            filesLeft++;
            continue;
          }
          swaps[asset] = await files.addWithKey(
            plain.bytes,
            fileName: plain.fileName,
            mimeType: plain.mimeType,
            keyId: keyId,
          );
        } on Object catch (error) {
          // A file that won't move holds back none of the rest (the short
          // reading of 22 Oct): it is owed, and tried again.
          log(
            'Moving a file failed',
            name: 'Privacy',
            error: error.runtimeType,
          );
          filesLeft++;
        }
      }
    }

    // Each row anew, in order: sealed with the key, naming its files' new
    // rows; the top studyset's row last, so the tree counts as moved only
    // once everything in it has.
    /// Whether the row is still what [r] was opened from: one changed
    /// meanwhile (an edit, a blanking merged) is left for the next sweep, so
    /// nothing is written back over it (the short reading of 22 Oct).
    bool unchanged(_Row r, String? key, ByteData? nonce, ByteData payload) =>
        key == r.current.keyId &&
        _same(nonce, r.current.nonce) &&
        _same(payload, r.current.payload);

    Future<void> write(_Row r, Envelope e) async {
      final id = _uuid(r.id);
      switch (r.table) {
        case 'studyset':
          final now = await protocol.Studyset.db.findById(_db, id);
          if (now == null || !unchanged(r, now.keyId, now.nonce, now.payload)) {
            return;
          }
          written.first = true;
          await _writes.forRows(
            protocol.Studyset.t,
            [now.id!],
            (transaction, _) => protocol.Studyset.db.updateRow(
              _db,
              now.copyWith(keyId: e.keyId, nonce: e.nonce, payload: e.payload),
              columns: (t) => [t.keyId, t.nonce, t.payload],
              transaction: transaction,
            ),
          );
        case 'card_revision':
          final now = await protocol.CardRevision.db.findById(_db, id);
          if (now == null || !unchanged(r, now.keyId, now.nonce, now.payload)) {
            return;
          }
          written.first = true;
          await _writes.forRows(
            protocol.CardRevision.t,
            [now.id!],
            (transaction, _) => protocol.CardRevision.db.updateRow(
              _db,
              now.copyWith(keyId: e.keyId, nonce: e.nonce, payload: e.payload),
              columns: (t) => [t.keyId, t.nonce, t.payload],
              transaction: transaction,
            ),
          );
        case 'note_revision':
          final now = await protocol.NoteRevision.db.findById(_db, id);
          if (now == null || !unchanged(r, now.keyId, now.nonce, now.payload)) {
            return;
          }
          written.first = true;
          await _writes.forRows(
            protocol.NoteRevision.t,
            [now.id!],
            (transaction, _) => protocol.NoteRevision.db.updateRow(
              _db,
              now.copyWith(keyId: e.keyId, nonce: e.nonce, payload: e.payload),
              columns: (t) => [t.keyId, t.nonce, t.payload],
              transaction: transaction,
            ),
          );
        case 'practice_item_revision':
          final now = await protocol.PracticeItemRevision.db.findById(_db, id);
          if (now == null || !unchanged(r, now.keyId, now.nonce, now.payload)) {
            return;
          }
          written.first = true;
          await _writes.forRows(
            protocol.PracticeItemRevision.t,
            [now.id!],
            (transaction, _) => protocol.PracticeItemRevision.db.updateRow(
              _db,
              now.copyWith(keyId: e.keyId, nonce: e.nonce, payload: e.payload),
              columns: (t) => [t.keyId, t.nonce, t.payload],
              transaction: transaction,
            ),
          );
        case 'learning_path':
          final now = await protocol.LearningPath.db.findById(_db, id);
          if (now == null || !unchanged(r, now.keyId, now.nonce, now.payload)) {
            return;
          }
          written.first = true;
          await _writes.forRows(
            protocol.LearningPath.t,
            [now.id!],
            (transaction, _) => protocol.LearningPath.db.updateRow(
              _db,
              now.copyWith(keyId: e.keyId, nonce: e.nonce, payload: e.payload),
              columns: (t) => [t.keyId, t.nonce, t.payload],
              transaction: transaction,
            ),
          );
        case 'learning_path_step_revision':
          final now = await protocol.LearningPathStepRevision.db.findById(
            _db,
            id,
          );
          if (now == null || !unchanged(r, now.keyId, now.nonce, now.payload)) {
            return;
          }
          written.first = true;
          await _writes.forRows(
            protocol.LearningPathStepRevision.t,
            [now.id!],
            (transaction, _) => protocol.LearningPathStepRevision.db.updateRow(
              _db,
              now.copyWith(keyId: e.keyId, nonce: e.nonce, payload: e.payload),
              columns: (t) => [t.keyId, t.nonce, t.payload],
              transaction: transaction,
            ),
          );
        case 'pdf_source':
          final now = await protocol.PdfSource.db.findById(_db, id);
          if (now == null || !unchanged(r, now.keyId, now.nonce, now.payload)) {
            return;
          }
          written.first = true;
          await _writes.forRows(
            protocol.PdfSource.t,
            [now.id!],
            (transaction, _) => protocol.PdfSource.db.updateRow(
              _db,
              now.copyWith(keyId: e.keyId, nonce: e.nonce, payload: e.payload),
              columns: (t) => [t.keyId, t.nonce, t.payload],
              transaction: transaction,
            ),
          );
      }
    }

    for (final r in rows) {
      if (!movable(r)) {
        // A row under another studyset's key is sealed: not left unsealed.
        if (r.current.keyId != keyId &&
            _ownKey(r.current.keyId, keyId, top, foreign)) {
          left++;
          _unmovable.add('${r.table}|${r.id}');
        }
        continue;
      }
      final payload = (r.opened as Readable).payload;
      final swapped = withAssets(payload, swaps);
      final trustedAsIs = switch (r.opened) {
        Readable(:final trusted) => trusted || r.current.keyId != null,
        Locked() => false,
      };
      if (r.current.keyId == keyId &&
          identical(swapped, payload) &&
          (keyId != null || trustedAsIs || !keys.canEncrypt)) {
        _keepItem(r.item, keyId);
        continue;
      }
      await write(
        r,
        seal(swapped, keyId: keyId, table: r.table, id: r.id, bound: r.bound),
      );
      _keepItem(r.item, keyId);
    }

    // The answers given in the tree's steps.
    if (steps.isNotEmpty) {
      for (final answer in await protocol.LearningPathAnswer.db.find(
        _db,
        where: only == null
            ? (t) => t.stepId.inSet(steps)
            : (t) =>
                  t.stepId.inSet(steps) &
                  (t.keyId.equals(null) | t.keyId.notEquals(only)),
      )) {
        final text = answer.answer;
        final current = text == null
            ? null
            : answerEnvelope(answer.keyId, answer.nonce, text);
        if (current == null) {
          continue;
        }
        final item = 'answers:${answer.stepId.uuid}';
        final bound = 'step:${answer.stepId.uuid}';
        final opened = open(
          current,
          table: 'learning_path_answer',
          id: answer.id!.uuid,
          column: 'answer',
          bound: bound,
        );
        switch (opened) {
          case Readable(:final payload, :final trusted)
              when _ownKey(current.keyId, keyId, top, foreign) &&
                  (trusted ||
                      adopt ||
                      current.keyId != null ||
                      listed(
                        'learning_path_answer|${answer.id!.uuid}',
                        payload,
                      )):
            if (current.keyId == keyId && (keyId != null || trusted)) {
              _keepItem(item, keyId);
              continue;
            }
            final e = seal(
              payload,
              keyId: keyId,
              table: 'learning_path_answer',
              id: answer.id!.uuid,
              column: 'answer',
              bound: bound,
            );
            written.first = true;
            await protocol.LearningPathAnswer.db.updateRow(
              _db,
              answer.copyWith(
                keyId: e.keyId,
                nonce: e.nonce,
                answer: answerText(e),
              ),
              columns: (t) => [t.keyId, t.nonce, t.answer],
            );
            _keepItem(item, keyId);
          case _:
            if (current.keyId != keyId &&
                _ownKey(current.keyId, keyId, top, foreign)) {
              left++;
            }
        }
      }
    }

    // The old rows of the files moved, once nothing else may name them: not
    // while a row this device can't open, or a sent suggestion, might.
    if (swaps.isNotEmpty) {
      final outside = await _assetsNamedOutside(studysetIds, cardIds ?? {});
      if (!outside.unknown) {
        for (final old in swaps.keys) {
          if (!outside.named.contains(old)) {
            await files?.delete(old);
          }
        }
      }
    }
    return (rows: left, files: filesLeft);
  }

  static bool _same(ByteData? a, ByteData? b) {
    if (a == null || b == null) {
      return a == null && b == null;
    }
    if (a.lengthInBytes != b.lengthInBytes) {
      return false;
    }
    for (var i = 0; i < a.lengthInBytes; i++) {
      if (a.getUint8(i) != b.getUint8(i)) {
        return false;
      }
    }
    return true;
  }

  /// Keeps [item]'s key after a rewrite to [keyId]: forgotten when made
  /// readable here.
  void _keepItem(String item, String? keyId) {
    if (keyId == null) {
      ledger.release(item);
    } else {
      ledger.sealedWith(item, keyId);
    }
  }

  /// The asset rows named outside the studysets [inside] and the cards
  /// [cards] (moved on their own): by every row elsewhere and by the
  /// suggestions sent; `unknown` where a row elsewhere doesn't open here,
  /// so it might name any.
  Future<({Set<String> named, bool unknown})> _assetsNamedOutside(
    Set<String> inside,
    Set<String> cards,
  ) async {
    final insideIds = {for (final id in inside) _uuid(id)};
    final movedCards = {for (final id in cards) _uuid(id)};
    final named = <String>{};
    var unknown = false;
    void add(
      String table,
      protocol.UuidValue? id,
      String bound,
      Envelope envelope,
    ) {
      switch (open(envelope, table: table, id: id!.uuid, bound: bound)) {
        case Readable(:final payload):
          named.addAll(assetsIn(payload));
        case Locked():
          unknown = true;
      }
    }

    for (final row in await protocol.Studyset.db.find(
      _db,
      where: (t) => t.id.notInSet(insideIds),
    )) {
      add('studyset', row.id, '', (
        keyId: row.keyId,
        nonce: row.nonce,
        payload: row.payload,
      ));
    }
    final outsideCards = {
      for (final card in await protocol.Card.db.find(
        _db,
        where: (t) => t.studysetId.notInSet(insideIds),
      ))
        if (!movedCards.contains(card.id)) card.id!,
    };
    for (final row in await protocol.CardRevision.db.find(
      _db,
      where: (t) => t.cardId.inSet(outsideCards),
    )) {
      add('card_revision', row.id, 'card:${row.cardId.uuid}', (
        keyId: row.keyId,
        nonce: row.nonce,
        payload: row.payload,
      ));
    }
    final notes = {
      for (final note in await protocol.Note.db.find(
        _db,
        where: (t) => t.studysetId.notInSet(insideIds),
      ))
        note.id!,
    };
    for (final row in await protocol.NoteRevision.db.find(
      _db,
      where: (t) => t.noteId.inSet(notes),
    )) {
      add('note_revision', row.id, 'note:${row.noteId.uuid}', (
        keyId: row.keyId,
        nonce: row.nonce,
        payload: row.payload,
      ));
    }
    final outsidePractice = {
      for (final item in await protocol.PracticeItem.db.find(
        _db,
        where: (t) => t.studysetId.notInSet(insideIds),
      ))
        item.id!,
    };
    for (final row in await protocol.PracticeItemRevision.db.find(
      _db,
      where: (t) => t.itemId.inSet(outsidePractice),
    )) {
      add('practice_item_revision', row.id, 'practice:${row.itemId.uuid}', (
        keyId: row.keyId,
        nonce: row.nonce,
        payload: row.payload,
      ));
    }
    final paths = await protocol.LearningPath.db.find(
      _db,
      where: (t) => t.studysetId.notInSet(insideIds),
    );
    for (final row in paths) {
      add('learning_path', row.id, 'studyset:${row.studysetId.uuid}', (
        keyId: row.keyId,
        nonce: row.nonce,
        payload: row.payload,
      ));
    }
    final steps = {
      for (final step in await protocol.LearningPathStep.db.find(
        _db,
        where: (t) => t.pathId.inSet({for (final path in paths) path.id!}),
      ))
        step.id!,
    };
    for (final row in await protocol.LearningPathStepRevision.db.find(
      _db,
      where: (t) => t.stepId.inSet(steps),
    )) {
      add('learning_path_step_revision', row.id, 'step:${row.stepId.uuid}', (
        keyId: row.keyId,
        nonce: row.nonce,
        payload: row.payload,
      ));
    }
    for (final row in await protocol.PdfSource.db.find(
      _db,
      where: (t) => t.studysetId.notInSet(insideIds),
    )) {
      add('pdf_source', row.id, 'studyset:${row.studysetId.uuid}', (
        keyId: row.keyId,
        nonce: row.nonce,
        payload: row.payload,
      ));
    }
    // A suggestion sent names its files' rows in its readable payload.
    for (final row in await protocol.FeedbackThread.db.find(_db)) {
      final text = utf8.decode(
        Uint8List.sublistView(row.payload),
        allowMalformed: true,
      );
      for (final match in _uuidPattern.allMatches(text)) {
        named.add(match[0]!);
      }
    }
    return (named: named, unknown: unknown);
  }

  static final _uuidPattern = RegExp(
    '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}',
  );

  /// [maintain]s now, and after every sync that merged changes from
  /// [merges].
  void maintainOn(Stream<void> merges) {
    unawaited(maintain());
    _merges = merges.listen((_) => unawaited(maintain()));
  }

  /// Stops maintaining, once the run under way is over.
  Future<void> dispose() async {
    await _merges?.cancel();
    await _maintaining.idle;
  }

  /// Keeps the person's private studysets sealed (ADR 0019, the reading of
  /// 22 Oct), as their data opens and after every sync that merged: opens
  /// the keys that came; finishes rewrites an earlier run left; seals the
  /// person's readable tags and settings once their personal key exists;
  /// and seals anew, in each private tree, what a device that hadn't heard
  /// wrote readable (signed by the account) or under another key. Readable
  /// rows nobody signed stay locked, and are counted in [unsealed].
  Future<void> maintain() => _maintaining.run();

  Future<void> _maintain() async {
    await keys.refresh();
    if (!keys.canEncrypt || ledger.damaged) {
      return;
    }
    // Rows that didn't open may open with keys that came since (the final
    // reading of 22 Oct).
    if (keys.opened != _openedBefore) {
      _openedBefore = keys.opened;
      _unmovable.clear();
    }
    for (final rewrite in ledger.pending) {
      // One the latest record no longer asks for (another device made the
      // studyset private, or readable, since) is dropped, never run over it
      // (the short reading of 22 Oct).
      if (ledger.factOf(rewrite.studysetId)?.keyId != rewrite.keyId) {
        ledger.finish(rewrite);
        continue;
      }
      // As it was begun: a sweep's never takes in what nobody signed (the
      // final reading of 22 Oct).
      await _guarded(
        () => rekeyTree(
          rewrite.studysetId,
          rewrite.keyId,
          adopt: rewrite.adopt,
        ),
      );
    }
    await _guarded(_sealPersonal);
    forgetTrees();
    final parents = await _structure();
    final owed = {for (final p in ledger.pending) p.studysetId};
    for (final studyset in [...ledger.studysetsWithFacts]) {
      final keyId = _privateKeyOf(studyset);
      if (keyId == null ||
          !parents.containsKey(studyset) ||
          !keys.canOpen(keyId) ||
          // A rewrite still owed is finished as it was begun, never taken
          // over by a sweep.
          owed.contains(studyset)) {
        continue;
      }
      await _guarded(() async {
        final need = await _needsSweep(studyset, keyId);
        if (need.moves) {
          await rekeyTree(studyset, keyId, sweep: true);
        } else {
          // What a sweep can't move still counts (the final reading of 22
          // Oct): the tree stays partly readable while any is there.
          unsealed[studyset] = need.stuck;
        }
      });
    }
  }

  /// Runs [step], logging a failure: one failing holds back none of the
  /// rest of the upkeep (the short reading of 22 Oct).
  Future<void> _guarded(Future<void> Function() step) async {
    try {
      await step();
    } on Object catch (error, st) {
      log(
        'A step of keeping private studysets sealed failed',
        name: 'Privacy',
        error: error,
        stackTrace: st,
      );
    }
  }

  /// Whether a row in [studysetId]'s scope isn't sealed with [keyId] and a
  /// sweep could move it (`moves`): readable, or under one of the
  /// studyset's own older keys, and not known to be unmovable; and how many
  /// such rows are known to be unmovable (`stuck`), which keep the tree
  /// partly readable. Rows are looked up by their key, so a merge costs
  /// little (the short reading of 22 Oct).
  Future<({bool moves, int stuck})> _needsSweep(
    String studysetId,
    String keyId,
  ) async {
    final ids = {for (final id in await scopeOf(studysetId)) _uuid(id)};
    final older = 's1.$studysetId.%';
    var stuck = 0;
    // Whether the row moves; a stuck one is counted.
    bool moves(String table, protocol.UuidValue? id, ByteData payload) {
      if (payload.lengthInBytes == 0) {
        return false;
      }
      if (_unmovable.contains('$table|${id!.uuid}')) {
        stuck++;
        return false;
      }
      return true;
    }

    for (final row in await protocol.Studyset.db.find(
      _db,
      where: (t) =>
          t.id.inSet(ids) &
          (t.keyId.equals(null) |
              (t.keyId.like(older) & t.keyId.notEquals(keyId))),
    )) {
      if (moves('studyset', row.id, row.payload)) {
        return (moves: true, stuck: stuck);
      }
    }
    final cards = {
      for (final card in await protocol.Card.db.find(
        _db,
        where: (t) => t.studysetId.inSet(ids),
      ))
        card.id!,
    };
    for (final row in await protocol.CardRevision.db.find(
      _db,
      where: (t) =>
          t.cardId.inSet(cards) &
          (t.keyId.equals(null) |
              (t.keyId.like(older) & t.keyId.notEquals(keyId))),
    )) {
      if (moves('card_revision', row.id, row.payload)) {
        return (moves: true, stuck: stuck);
      }
    }
    final notes = {
      for (final note in await protocol.Note.db.find(
        _db,
        where: (t) => t.studysetId.inSet(ids),
      ))
        note.id!,
    };
    for (final row in await protocol.NoteRevision.db.find(
      _db,
      where: (t) =>
          t.noteId.inSet(notes) &
          (t.keyId.equals(null) |
              (t.keyId.like(older) & t.keyId.notEquals(keyId))),
    )) {
      if (moves('note_revision', row.id, row.payload)) {
        return (moves: true, stuck: stuck);
      }
    }
    final practice = await _practiceItemsIn(ids);
    for (final row in await protocol.PracticeItemRevision.db.find(
      _db,
      where: (t) =>
          t.itemId.inSet(practice) &
          (t.keyId.equals(null) |
              (t.keyId.like(older) & t.keyId.notEquals(keyId))),
    )) {
      if (moves('practice_item_revision', row.id, row.payload)) {
        return (moves: true, stuck: stuck);
      }
    }
    final paths = await protocol.LearningPath.db.find(
      _db,
      where: (t) => t.studysetId.inSet(ids),
    );
    for (final row in paths) {
      final rowKey = row.keyId;
      if ((rowKey == null ||
              (rowKey != keyId &&
                  ContentKeyId.parse(rowKey)?.studysetId == studysetId)) &&
          moves('learning_path', row.id, row.payload)) {
        return (moves: true, stuck: stuck);
      }
    }
    final steps = {
      for (final step in await protocol.LearningPathStep.db.find(
        _db,
        where: (t) => t.pathId.inSet({for (final path in paths) path.id!}),
      ))
        step.id!,
    };
    for (final row in await protocol.LearningPathStepRevision.db.find(
      _db,
      where: (t) =>
          t.stepId.inSet(steps) &
          (t.keyId.equals(null) |
              (t.keyId.like(older) & t.keyId.notEquals(keyId))),
    )) {
      if (moves('learning_path_step_revision', row.id, row.payload)) {
        return (moves: true, stuck: stuck);
      }
    }
    for (final row in await protocol.PdfSource.db.find(
      _db,
      where: (t) =>
          t.studysetId.inSet(ids) &
          (t.keyId.equals(null) |
              (t.keyId.like(older) & t.keyId.notEquals(keyId))),
    )) {
      if (moves('pdf_source', row.id, row.payload)) {
        return (moves: true, stuck: stuck);
      }
    }
    return (moves: false, stuck: stuck);
  }

  /// Seals the person's tags, courses and settings with their personal key:
  /// once, all that are readable (they were written before the key existed),
  /// and from then on the readable ones a device without word of it signed.
  Future<void> _sealPersonal() async {
    final first = !ledger.personalSealed;
    final keyId = await keys.personalKey();
    if (keyId == null) {
      return;
    }
    var wrote = false;
    // Only the readable ones are read: the upkeep after every merge costs
    // what the merge brought.
    for (final tag in await protocol.Tag.db.find(
      _db,
      where: (t) => t.keyId.equals(null),
    )) {
      if (tag.payload.lengthInBytes == 0) {
        continue;
      }
      final opened = open(
        (keyId: tag.keyId, nonce: tag.nonce, payload: tag.payload),
        table: 'tag',
        id: tag.id!.uuid,
        bound: '',
      );
      if (opened case Readable(:final payload, :final trusted)
          when first || trusted) {
        final e = seal(
          payload,
          keyId: keyId,
          table: 'tag',
          id: tag.id!.uuid,
          bound: '',
        );
        wrote = true;
        await protocol.Tag.db.updateRow(
          _db,
          tag.copyWith(keyId: e.keyId, nonce: e.nonce, payload: e.payload),
          columns: (t) => [t.keyId, t.nonce, t.payload],
        );
      }
    }
    if (await _sealPersonalCourses(keyId, first: first)) {
      wrote = true;
    }
    for (final settings in await protocol.PersonSettings.db.find(
      _db,
      where: (t) => t.keyId.equals(null),
    )) {
      if (settings.payload.lengthInBytes == 0) {
        continue;
      }
      final opened = open(
        (
          keyId: settings.keyId,
          nonce: settings.nonce,
          payload: settings.payload,
        ),
        table: 'person_settings',
        id: settings.id!.uuid,
        bound: '',
      );
      if (opened case Readable(:final payload, :final trusted)
          when first || trusted) {
        final e = seal(
          settingsWithCounter(settings.id!.uuid, payload),
          keyId: keyId,
          table: 'person_settings',
          id: settings.id!.uuid,
          bound: '',
        );
        wrote = true;
        await protocol.PersonSettings.db.updateRow(
          _db,
          settings.copyWith(
            keyId: e.keyId,
            nonce: e.nonce,
            payload: e.payload,
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
        );
      }
    }
    ledger.personalSealed = true;
    await ledger.flush();
    if (wrote) {
      requestSync?.call();
    }
  }

  /// [_sealPersonal]'s part for the courses in the person's own space and
  /// their steps (ADR 0084, D15), one in a shared space left alone; whether
  /// it wrote any.
  Future<bool> _sealPersonalCourses(
    String keyId, {
    required bool first,
  }) async {
    var wrote = false;
    Envelope? sealedAnew(
      Envelope envelope, {
      required String table,
      required String id,
      required String bound,
      required String courseId,
    }) {
      if (envelope.payload.lengthInBytes == 0) {
        return null;
      }
      final opened = open(envelope, table: table, id: id, bound: bound);
      return switch (opened) {
        Readable(:final payload, :final trusted) when first || trusted => seal(
          payload,
          keyId: keyId,
          table: table,
          id: id,
          bound: bound,
          item: 'course:$courseId',
        ),
        _ => null,
      };
    }

    final courses = await protocol.Course.db.find(
      _db,
      where: (t) => t.keyId.equals(null),
    );
    final ownCourses =
        (await _writes.spacesOf(protocol.Course.t, [
          for (final course in courses) course.id!,
        ]))[null] ??
        const {};
    for (final course in courses) {
      if (!ownCourses.contains(course.id)) {
        continue;
      }
      final e = sealedAnew(
        (keyId: null, nonce: course.nonce, payload: course.payload),
        table: 'course',
        id: course.id!.uuid,
        bound: '',
        courseId: course.id!.uuid,
      );
      if (e != null) {
        wrote = true;
        await protocol.Course.db.updateRow(
          _db,
          course.copyWith(keyId: e.keyId, nonce: e.nonce, payload: e.payload),
          columns: (t) => [t.keyId, t.nonce, t.payload],
        );
      }
    }
    final steps = await protocol.CourseStep.db.find(
      _db,
      where: (t) => t.keyId.equals(null),
    );
    final ownSteps =
        (await _writes.spacesOf(protocol.CourseStep.t, [
          for (final step in steps) step.id!,
        ]))[null] ??
        const {};
    for (final step in steps) {
      if (!ownSteps.contains(step.id)) {
        continue;
      }
      final e = sealedAnew(
        (keyId: null, nonce: step.nonce, payload: step.payload),
        table: 'course_step',
        id: step.id!.uuid,
        bound: 'course:${step.courseId.uuid}',
        courseId: step.courseId.uuid,
      );
      if (e != null) {
        wrote = true;
        await protocol.CourseStep.db.updateRow(
          _db,
          step.copyWith(keyId: e.keyId, nonce: e.nonce, payload: e.payload),
          columns: (t) => [t.keyId, t.nonce, t.payload],
        );
      }
    }
    return wrote;
  }

  /// The asset rows [payload] names: [assetsInPayload].
  static Set<String> assetsIn(ByteData payload) => assetsInPayload(payload);

  /// [payload] naming the asset rows [swaps] gives: [payloadWithAssets].
  static ByteData withAssets(ByteData payload, Map<String, String> swaps) =>
      payloadWithAssets(payload, swaps);

  static Object? _json(ByteData payload) => payloadJson(payload);

  /// A path answer's text (its `answer` column) as an envelope: sealed, it
  /// holds the sealed payload in base64; null for one that isn't.
  static Envelope? answerEnvelope(
    String? keyId,
    ByteData? nonce,
    String answer,
  ) {
    if (keyId == null) {
      // A readable one's nonce is the account's signature, if any.
      return (
        keyId: null,
        nonce: nonce,
        payload: ByteData.sublistView(utf8.encode(answer)),
      );
    }
    try {
      return (
        keyId: keyId,
        nonce: nonce,
        payload: ByteData.sublistView(base64Decode(answer)),
      );
    } on FormatException {
      return null;
    }
  }

  /// [envelope] as a path answer's `answer` column keeps it: readable as it
  /// is, sealed in base64.
  static String answerText(Envelope envelope) => envelope.keyId == null
      ? utf8.decode(Uint8List.sublistView(envelope.payload))
      : base64Encode(Uint8List.sublistView(envelope.payload));

  @override
  Uint8List sealFile(
    Uint8List plain, {
    required String keyId,
    required String assetId,
  }) => SealedFile.seal(
    keys.cipher,
    plain,
    keyId: keyId,
    context: _fileContext(assetId),
  );

  @override
  Uint8List? openFile(Uint8List sealed, {required String assetId}) =>
      SealedFile.open(keys.cipher, sealed, context: _fileContext(assetId));

  static List<int> _fileContext(String assetId) =>
      utf8.encode('asset|$assetId|file');

  static bool _startsWith(Uint8List bytes, List<int> prefix) {
    for (var i = 0; i < prefix.length; i++) {
      if (bytes[i] != prefix[i]) {
        return false;
      }
    }
    return true;
  }

  /// A new row's id, made here so its payload is sealed for it before it is
  /// written: a UUID v7, as the database would make (ADR 0001, rule 7).
  static protocol.UuidValue newId() => const protocol.Uuid().v7obj();

  /// The practice items of the studysets [studysetIds] (ADR 0082).
  Future<Set<protocol.UuidValue>> _practiceItemsIn(
    Set<protocol.UuidValue> studysetIds,
  ) async => studysetIds.isEmpty
      ? const {}
      : {
          for (final item in await protocol.PracticeItem.db.find(
            _db,
            where: (t) => t.studysetId.inSet(studysetIds),
          ))
            item.id!,
        };

  static protocol.UuidValue _uuid(String id) =>
      protocol.UuidValue.withValidation(id);
}

/// A rewrite under way: done once it ends; the studysets it rewrites, null
/// while not known yet, or for cards on their own (every write waits then).
final class _Running() {
  final done = Completer<void>();
  Set<String>? scope;
}
