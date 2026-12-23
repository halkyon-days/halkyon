import 'dart:developer';

import 'package:halkyone_app/halkyone_app.dart' show SharedSpaceGateway;
import 'package:halkyone_myrmex_flutter/src/feature/archive/data/project_exporter.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/data/project_importer.dart';
import 'package:halkyone_myrmex_flutter/src/feature/archive/model/project_archive.dart';

/// Why a project isn't shared.
enum ProjectSharingRefusal() {
  /// It is the Inbox, which is never shared (ADR 0052, D3).
  inbox,

  /// This device doesn't hold the account's keys: a shared project is
  /// always sealed (Halkyon's ADR 0044, D21).
  keysMissing,

  /// A file attached in it is neither on this device nor to be had now, so
  /// it can't be sealed for the space.
  fileMissing,

  /// The new space didn't reach this device: no connection, or the
  /// instance didn't answer in time. Nothing was written into it.
  notReached,
}

/// A project not shared, for [reason].
final class const ProjectSharingRefused(final ProjectSharingRefusal reason)
    implements Exception {
  @override
  String toString() => 'ProjectSharingRefused(${reason.name})';
}

/// What sharing needs of the device beyond the person's repositories.
abstract interface class SpaceSetup() {
  /// Whether this device can seal (it holds the account's keys).
  bool get canSeal;

  /// Waits until [space], just made, reached this device, the person a
  /// member who writes there, then makes the space's first key and seals
  /// it to them. Throws [ProjectSharingRefused] (`notReached`) where it
  /// doesn't come.
  Future<void> ready(String space);
}

/// Shares a project (ADR 0052, D3, D4, D17): a shared space is made with
/// the person its Owner, and the project with its sub-projects, sections,
/// tasks, comments and files is moved there by its export and import, so
/// it takes new IDs and stands at the top level; once the copy is whole,
/// the old tree is deleted.
///
/// Exported before anything is made, so that the Inbox, a device that
/// can't seal or a file not to be had refuses it with nothing made. Failing
/// before the copy is whole, what was written is taken back (the import's
/// own doing) and the space deleted; the project stays as it was. Once it
/// is whole, the shared project stays, whatever deleting the old one does.
class ProjectSharing(
  final SharedSpaceGateway _spaces,
  final SpaceSetup _setup,
  final ProjectExporter _exporter,
  final ProjectImporter _importer,

  /// Deletes a project with all it holds (`MyrmexPerson.deleteProject`).
  final Future<void> Function(String projectId) _deleteProject,
) {
  /// What a Myrmex space holds, in the module's words for it.
  static const spaceKind = 'project';

  /// Shares the project [projectId]; returns the shared project's ID.
  /// Throws [ProjectSharingRefused] where it isn't shared.
  Future<String> share(String projectId) async {
    if (!_setup.canSeal) {
      throw const ProjectSharingRefused(ProjectSharingRefusal.keysMissing);
    }
    final ProjectArchive archive;
    try {
      archive = await _exporter.export(projectId);
    } on ProjectExportRefused catch (refused) {
      throw ProjectSharingRefused(switch (refused.reason) {
        ProjectExportRefusal.inbox => ProjectSharingRefusal.inbox,
        ProjectExportRefusal.fileMissing => ProjectSharingRefusal.fileMissing,
      });
    }

    final space = await _spaces.create(spaceKind);
    final String shared;
    try {
      await _setup.ready(space);
      shared = await _importer.import(archive, space: space);
    } on Object {
      try {
        await _spaces.delete(space);
      } on Object catch (error, st) {
        log(
          'Deleting the space of a share that failed failed',
          name: 'ProjectSharing',
          error: error,
          stackTrace: st,
        );
      }
      rethrow;
    }
    // Whole now: the old one goes, and the shared one stays whatever
    // happens to it.
    await _deleteProject(projectId);
    return shared;
  }
}
