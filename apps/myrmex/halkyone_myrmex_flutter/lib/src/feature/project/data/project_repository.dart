import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/own_setting_repository.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/model/own_setting.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/sealed_project_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';

/// Refused: the Inbox stays as long as the person does (ADR 0033, D6).
final class InboxKept() implements Exception {
  @override
  String toString() => "InboxKept: the Inbox can't be deleted";
}

/// Why a project isn't moved where it was asked to go (ADR 0052, D18).
enum ProjectMoveRefusal() {
  /// Under a shared project, or into one's sub-projects, from the person's
  /// own: it would be shared with everyone in it.
  intoShared,

  /// Out of the shared project it is in, under another project or to the
  /// top: it would leave everyone else's project. A shared project itself
  /// stays where it is too.
  outOfShared,
}

/// Refused: a project moved across spaces, for [reason] (ADR 0052, D18,
/// for now); it would have to be copied with all it holds, as a task is.
final class const ProjectMoveRefused(final ProjectMoveRefusal reason)
    implements Exception {
  @override
  String toString() => 'ProjectMoveRefused(${reason.name})';
}

/// The person's projects (ADR 0033, D6), kept by their [ProjectGateway]:
/// sealed rows on Serverpod's engine. The Inbox is the one every device of the
/// person's makes under the same ID ([ProjectGateway.inboxId]), so two that make it offline write
/// one.
///
/// A project in a shared space ([spaces], ADR 0052) is sealed with its key
/// and keeps what is each member's own ([ProjectOwn]) in [own]'s rows, not
/// in what every member reads: it is laid over the project as it is read,
/// and split from it as it is written. A sub-project goes in its parent's
/// space.
class ProjectRepository(
  final ProjectGateway _rows, {

  /// What the person keeps of shared projects for themselves; none: nothing
  /// is shared.
  final OwnSettingRepository? own,

  /// Which shared space each project is in; none: none is shared.
  final RowSpaces? spaces,
}) {
  /// The projects in sealed rows on Serverpod's engine
  /// ([SealedProjectGateway]).
  factory sealed(
    SealedRowGateway rows,
    MyrmexKeys keys, {
    OwnSettingRepository? own,
    RowSpaces? spaces,
  }) => ProjectRepository(
    SealedProjectGateway(rows, keys, spaces: spaces),
    own: own,
    spaces: spaces,
  );

  static const _table = 'project';

  /// Fires when the projects changed, here or on the person's other devices.
  Stream<void> get changes => _rows.changes;

  /// The Inbox's row ID; throws [KeysMissing] without the account's keys.
  String get inboxId => _rows.inboxId;

  /// Every project, the Inbox first, then by their position, ties by when
  /// they were made; one that doesn't open here with its content null.
  Future<List<StoredProject>> all() async {
    final rows = await _rows.all();
    final inbox = _rows.knowsInbox ? inboxId : null;
    final mine = (await own?.all())?.projects ?? const {};
    final shared = await spaces?.sharedProjects() ?? const {};
    final viewOnly = shared.isEmpty
        ? const <String>{}
        : await spaces!.viewOnly();
    return [
      for (final (:id, :content) in rows)
        StoredProject(
          id,
          switch ((content, mine[id])) {
            (final content?, final kept?) => kept.applyTo(content),
            _ => content,
          },
          inbox: id == inbox,
          sharedIn: shared[id],
          viewOnly: viewOnly.contains(shared[id]),
        ),
    ]..sort(_order);
  }

  /// Makes the Inbox where it isn't yet and returns its ID; throws
  /// [KeysMissing] where this device can't seal.
  Future<String> ensureInbox() async {
    await _rows.refresh();
    final id = inboxId;
    if (!await _rows.has(id)) {
      await _rows.insert(ProjectContent.inbox, id: id);
    }
    return id;
  }

  /// Keeps a new project, under [id] where given (an import's), in the
  /// shared [space] where given (the top of a project shared, ADR 0052,
  /// D4), else in its parent's, and returns its ID; throws [KeysMissing]
  /// where this device can't seal, and [SpaceKeyMissing] where the space
  /// has no key open here.
  Future<String> save(
    ProjectContent content, {
    String? id,
    String? space,
  }) async {
    final into =
        space ??
        switch (content.parentId) {
          final parent? => await spaces?.of(_table, parent),
          null => null,
        };
    final own = this.own;
    if (own == null || into == null) {
      return await _rows.insert(content, id: id, space: into);
    }
    final kept = await _rows.insert(
      sharedProjectOf(content),
      id: id,
      space: into,
    );
    await own.put(ProjectOwn.of(kept, content));
    return kept;
  }

  /// Replaces the project [id]'s content; a shared one's own part goes to
  /// the person's own row, the rest to every member's. Throws
  /// [ProjectMoveRefused], nothing written, where it would move into or
  /// out of a shared project.
  Future<void> update(String id, ProjectContent content) async {
    final space = await spaces?.of(_table, id);
    await _mayMove(id, content.parentId, space);
    final own = this.own;
    if (own != null && space != null) {
      await own.put(ProjectOwn.of(id, content));
      await _rows.update(id, sharedProjectOf(content));
      return;
    }
    await _rows.update(id, content);
  }

  /// Throws [ProjectMoveRefused] where the project [id], in [space] (null:
  /// the person's own), would leave it for one under [parent] (D18).
  Future<void> _mayMove(String id, String? parent, String? space) async {
    final spaces = this.spaces;
    if (spaces == null) {
      return;
    }
    final was = (await all())
        .where((project) => project.id == id)
        .firstOrNull
        ?.content
        ?.parentId;
    if (parent == was) {
      return;
    }
    // A project at the top of its space is the one shared: where it stands
    // among the person's own is theirs, but it goes under none.
    final atTop =
        space != null && (was == null || await spaces.of(_table, was) != space);
    final belongs = switch (parent) {
      final parent? => await spaces.of(_table, parent),
      null => atTop ? space : null,
    };
    if (belongs != space) {
      throw ProjectMoveRefused(
        space == null
            ? ProjectMoveRefusal.intoShared
            : ProjectMoveRefusal.outOfShared,
      );
    }
  }

  /// Deletes the project [id]; throws [InboxKept] for the Inbox. Its tasks
  /// and sections go with it (the caller's, `MyrmexData`).
  Future<void> delete(String id) async {
    if (_rows.knowsInbox && id == inboxId) {
      throw InboxKept();
    }
    await _rows.delete([id]);
    await own?.forget(projectIds: [id]);
  }

  /// Closes what it holds open.
  Future<void> dispose() => _rows.dispose();

  static int _order(StoredProject a, StoredProject b) {
    if (a.inbox != b.inbox) {
      return a.inbox ? -1 : 1;
    }
    final byPosition = (a.content?.position ?? double.infinity).compareTo(
      b.content?.position ?? double.infinity,
    );
    return byPosition != 0 ? byPosition : a.id.compareTo(b.id);
  }
}
