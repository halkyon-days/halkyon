import 'dart:async';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:fractional_indexing_dart/fractional_indexing_dart.dart';
import 'package:halkyone_core/halkyone_core.dart' show SerialQueue;
import 'package:halkyone_halkyon_core/core/async/latest_value.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/privacy/model/unsigned_edit.dart';
import 'package:halkyone_halkyon_core/core/sync/fractional_position.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/suggested_gateways.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';

/// The person's studysets: read from this device, changed offline, and synced
/// with their other devices in the background. What is deleted waits in
/// Recently deleted ([watchDeleted]), out of every other list ([all],
/// [watchAll]) with everything inside it, until it is restored or deleted
/// for good.
class StudysetRepository(final StudysetGateway _gateway) {
  this {
    _remoteChanges = _gateway.remoteChanges.listen(
      (_) => unawaited(_refresh()),
    );
  }

  /// Every studyset, those deleted too, as last read, and after every
  /// change.
  late final _studysets = LatestValue<List<Studyset>>(
    () => unawaited(_refresh()),
  );
  late final StreamSubscription<void> _remoteChanges;

  // Reads one after another, so an older list never overtakes a newer one.
  final _queue = SerialQueue();

  /// All studysets but those deleted and what is inside them ([all]), and
  /// those being deleted for good with theirs ([leaving]), now and after
  /// every change, local or synced. A read that fails arrives as an error;
  /// the next change reads again.
  Stream<List<Studyset>> watchAll() => _studysets.stream.map((all) {
    final shown = notDeleted(all);
    if (_leaving.isEmpty) {
      return shown;
    }
    final hidden = {for (final id in _leaving) ...subtreeOf(id, all)};
    return [
      for (final studyset in shown)
        if (!hidden.contains(studyset.id)) studyset,
    ];
  });

  /// The studysets waiting in Recently deleted ([recentlyDeleted]), now and
  /// after every change, but those being deleted for good ([leaving]).
  Stream<List<Studyset>> watchDeleted() => _studysets.stream.map(
    (all) => [
      for (final studyset in recentlyDeleted(all))
        if (!_leaving.contains(studyset.id)) studyset,
    ],
  );

  /// The studysets being deleted for good right now, which the library and
  /// Recently deleted leave out at once ([leaving]).
  final _leaving = <String>{};

  /// Leaves the studyset [id] out of the library and Recently deleted at
  /// once, while it is deleted for good, which takes a moment, until [stay]
  /// (optimistic state, decided 2026-11-07).
  void leaving(String id) {
    if (_leaving.add(id)) {
      _showAgain();
    }
  }

  /// Shows the studyset [id] again where it is still
  /// there: deleting it for good is over, done or failed.
  void stay(String id) {
    if (_leaving.remove(id)) {
      _showAgain();
    }
  }

  /// Hands the studysets last read on again, for [_leaving] to apply.
  void _showAgain() {
    if (_studysets.value case final studysets? when !_studysets.isClosed) {
      _studysets.add(studysets);
    }
  }

  /// Reads the studysets again for those following them ([watchAll]), as
  /// after a change: to try once more after a read failed.
  Future<void> reread() => _refresh();

  /// The studysets on this device right now, read once, but those deleted
  /// and what is inside them; [watchAll] follows every change.
  Future<List<Studyset>> all() async => notDeleted(await withDeleted());

  /// The ids of the studyset [id] and everything inside it on this device
  /// right now, archived studysets too, those deleted not: the studyset
  /// first, then the tree's order.
  Future<List<String>> subtree(String id) async => subtreeOf(id, await all());

  /// Every studyset on this device right now, those deleted and inside
  /// them too.
  Future<List<Studyset>> withDeleted() async {
    final rows = await _gateway.all();
    final sharing = await _gateway.sharing();
    return [for (final row in rows) ?_decode(row, sharing[row.id])];
  }

  /// The ids of every studyset on this device, also of those deleted and of
  /// those that can't be read.
  Future<Set<String>> allIds() async => {
    for (final row in await _gateway.all()) row.id,
  };

  /// Creates a studyset with [content] inside [parentId], after the
  /// studysets already there, or at the top level; returns its id, [id]
  /// where given (see [StudysetGateway.insert]).
  Future<String> create(
    StudysetContent content, {
    String? parentId,
    String? id,
  }) async {
    final made = await _gateway.insert(
      encodeStudysetPayload(content),
      _now(),
      parentId: parentId,
      position: _after(await _siblings(parentId)),
      id: id,
    );
    await _refresh();
    return made;
  }

  /// Moves the studyset [id] into [parentId], after the studysets already
  /// there, or to the top level. Throws an [ArgumentError] for a move into
  /// the studyset itself or anything inside it, which would make a cycle.
  Future<void> move(String id, {required String? parentId}) async {
    if (parentId != null && subtreeOf(id, await all()).contains(parentId)) {
      throw ArgumentError.value(
        parentId,
        'parentId',
        'is the studyset itself or inside it',
      );
    }
    final siblings = [
      for (final sibling in await _siblings(parentId))
        if (sibling.id != id) sibling,
    ];
    await _gateway.updateParent(id, parentId, _after(siblings), _now());
    await _refresh();
  }

  /// Moves the studyset [id] to [toIndex] among its siblings the list
  /// shows, those deleted left out as the list leaves them out. Siblings
  /// from before studysets had an order share one position; a run of them it
  /// goes into gets positions of its own ([placeAmong]).
  Future<void> reorder(String id, {required int toIndex}) async {
    final studysets = await all();
    final studyset = studysets.where((each) => each.id == id).firstOrNull;
    if (studyset == null) {
      return;
    }
    final others = [
      for (final sibling in await _siblings(studyset.parentId, studysets))
        if (sibling.id != id) (id: sibling.id, position: sibling.position),
    ];
    final now = _now();
    for (final MapEntry(key: moved, value: position) in placeAmong(
      others,
      toIndex,
      id,
    ).entries) {
      await _gateway.updatePosition(moved, position, now);
    }
    await _refresh();
  }

  /// Stores the studyset [id]'s new [content].
  Future<void> updateContent(String id, StudysetContent content) async {
    await _gateway.updatePayload(id, encodeStudysetPayload(content), _now());
    await _refresh();
  }

  /// Whether this device can make a studyset private: it holds the
  /// account's keys (ADR 0019, D8).
  bool get canMakePrivate => _gateway.canMakePrivate;

  /// The edits in the private studyset [id] written readable without the
  /// account's signature, each with what it says (the final reading of 22
  /// Oct).
  Future<List<UnsignedEdit>> unsignedEditsOf(String id) =>
      _gateway.unsignedEditsOf(id);

  /// Takes exactly the edits [listed] in as the person's, sealed.
  Future<int> adoptUnsignedEdits(String id, List<UnsignedEdit> listed) async {
    final left = await _gateway.adoptUnsignedEdits(id, listed);
    await _refresh();
    return left;
  }

  /// Whether the account has keys this device doesn't hold, so it makes no
  /// studyset here (the reading of 22 Oct).
  bool get keysMissing => _gateway.keysMissing;

  /// Makes the top-level studyset [id] private, with everything inside it,
  /// or readable by the instance again (ADR 0019): each of its rows is
  /// written anew on this device and synced. Returns how many rows couldn't
  /// be opened to do so, which stay as they were.
  Future<int> setPrivate(String id, {required bool private}) async {
    final locked = await _gateway.setPrivate(id, private: private);
    await _refresh();
    return locked;
  }

  /// Stars the studyset [id]: one of the person's favourites, in the app's
  /// sidebar and on Home.
  ///
  /// [since] gives it back the star it had, and so its place among the
  /// favourites, as an Undo does.
  Future<void> star(String id, {DateTime? since}) async {
    final now = _now();
    await _gateway.updateStarredAt(id, since ?? now, now);
    await _refresh();
  }

  /// Takes the studyset [id]'s star away.
  Future<void> unstar(String id) async {
    await _gateway.updateStarredAt(id, null, _now());
    await _refresh();
  }

  /// Archives the studyset [id], and so everything inside it.
  Future<void> archive(String id) async {
    final now = _now();
    await _gateway.updateArchivedAt(id, now, now);
    await _refresh();
  }

  /// Takes the studyset [id] out of the archive.
  Future<void> unarchive(String id) async {
    await _gateway.updateArchivedAt(id, null, _now());
    await _refresh();
  }

  /// Deletes the studyset [id], and so everything inside it: it waits in
  /// Recently deleted, out of every other list, until it is restored or
  /// deleted for good ([delete]).
  Future<void> markDeleted(String id) async {
    final now = _now();
    await _gateway.updateDeletedAt(id, now, now);
    await _refresh();
  }

  /// Brings the studyset [id] back from Recently deleted, with everything
  /// inside it.
  Future<void> restore(String id) async {
    await _gateway.updateDeletedAt(id, null, _now());
    await _refresh();
  }

  /// Deletes a studyset's row for good. Its content is blanked first (ADR
  /// 0002, rule 2).
  Future<void> delete(String id) async {
    await _gateway.updatePayload(id, redactedPayload, _now());
    await _gateway.delete(id);
    await _refresh();
  }

  /// Stops following remote changes.
  /// A repository of its own reading what accepting the draft [layer] is
  /// made of would leave, and writing nothing (Halkyon's ADR 0065, D17).
  /// Its own to dispose.
  StudysetRepository suggesting(SuggestedLayer layer) =>
      StudysetRepository(SuggestedStudysetGateway(_gateway, layer));

  Future<void> dispose() async {
    await _remoteChanges.cancel();
    await _studysets.close();
  }

  /// The refresh waiting in the queue, not started yet: changes meanwhile
  /// (a sync bringing many, several screens opening at once) wait for it
  /// rather than each reading everything again.
  Future<void>? _waitingRefresh;

  // A failed read goes to the listeners and never ends the queue: the next
  // change refreshes again.
  Future<void> _refresh() => _waitingRefresh ??= _queue.run(() async {
    // Started: what changes from now on needs a refresh of its own.
    _waitingRefresh = null;
    // Nobody following: whoever starts to has them read.
    if (_studysets.isClosed || !_studysets.hasListener) {
      return;
    }
    try {
      final studysets = await withDeleted();
      if (!_studysets.isClosed) {
        _studysets.add(studysets);
      }
    } on Object catch (error, st) {
      log('Reading studysets failed', name: 'Studysets', error: error);
      if (!_studysets.isClosed) {
        _studysets.addError(error, st);
      }
    }
  });

  /// The studyset in [row], or null for a row this app can't read: one
  /// written by a newer app version, or one being deleted. A private one
  /// whose key doesn't open here is there, locked, with no content.
  Studyset? _decode(StudysetRow row, StudysetSharing? sharing) {
    try {
      return Studyset(
        id: row.id,
        content: row.locked
            ? StudysetContent.titled('')
            : decodeStudysetPayload(row.payload),
        parentId: row.parentId,
        position: row.position,
        archivedAt: row.archivedAt,
        deletedAt: row.deletedAt,
        starredAt: row.starredAt,
        updatedAt: row.updatedAt,
        isPrivate: row.isPrivate,
        isLocked: row.locked,
        isPartlyReadable: row.isPrivate && !row.fullyPrivate,
        keysOnDevice: row.keysHere,
        sharedIn: sharing?.space,
        viewOnly: sharing?.viewOnly ?? false,
      );
    } on FormatException catch (error) {
      log('Skipped studyset ${row.id}: ${error.message}', name: 'Studysets');
      return null;
    }
  }

  /// The time a change happens, in UTC, as it is stored.
  DateTime _now() => clock.now().toUtc();

  /// The studysets directly inside [parentId], in order; at the top level,
  /// those without a parent.
  Future<List<Studyset>> _siblings(
    String? parentId, [
    List<Studyset>? studysets,
  ]) async {
    final all = studysets ?? await this.all();
    return parentId == null
        ? [
            for (final studyset in all)
              if (studyset.parentId == null) studyset,
          ]
        : childrenOf(parentId, all);
  }

  /// A position after every one of [siblings].
  String _after(List<Studyset> siblings) {
    String? last;
    for (final sibling in siblings) {
      if (last == null || sibling.position.compareTo(last) > 0) {
        last = sibling.position;
      }
    }
    return FractionalIndexing.generateKeyBetween(last, null);
  }
}
