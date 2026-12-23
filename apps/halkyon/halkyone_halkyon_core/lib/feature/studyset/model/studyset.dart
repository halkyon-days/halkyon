import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';

/// A studyset: the cards, notes and paths that belong together.
final class const Studyset({
  /// A UUID v7, made on the device that created it.
  required final String id,

  /// What the person wrote about it.
  required final StudysetContent content,

  /// The studyset it sits in; null at the top level.
  final String? parentId,

  /// Where it stands among its siblings: a fractional index.
  final String position = 'a0',

  /// When the person archived it, in UTC; null while it is active.
  final DateTime? archivedAt,

  /// When the person deleted it, in UTC; null while it isn't. It waits in
  /// Recently deleted for [keptWhenDeleted], then goes for good.
  final DateTime? deletedAt,

  /// When the person starred it, in UTC; null when it isn't starred.
  final DateTime? starredAt,

  /// When it last changed itself (its content, place, star or archive), in
  /// UTC; null for a studyset from before that was recorded.
  final DateTime? updatedAt,

  /// Whether it is private: its tree sealed on this device with a key the
  /// instance never has (ADR 0019).
  final bool isPrivate = false,

  /// Whether it is private and its key doesn't open on this device: lost
  /// in an account reset without the recovery phrase, or not on this device
  /// ([keysOnDevice] false). Nothing of it can be read here.
  final bool isLocked = false,

  /// Whether it is private but something in its tree is still readable or
  /// unsealed: rows a device wrote before it heard, files not moved yet
  /// (ADR 0019, the reading of 22 Oct).
  final bool isPartlyReadable = false,

  /// Whether this device holds the account's keys: without them, a locked
  /// studyset is not lost, but opens once the person signs in with their
  /// password here.
  final bool keysOnDevice = true,

  /// The shared space it is in (Halkyon's ADR 0044); null for one of the
  /// person's own.
  final String? sharedIn,

  /// Whether the person only views and studies it there, a Viewer (D30).
  final bool viewOnly = false,
}) with Equatable {
  /// Whether it is shared with others (D31).
  bool get isShared => sharedIn != null;

  /// Whether it was archived itself; a studyset inside an archived one rests
  /// in the archive too.
  bool get isArchived => archivedAt != null;

  /// How long a deleted studyset waits in Recently deleted, restorable
  /// (decided 2026-10-12, as Vaia keeps them).
  static const keptWhenDeleted = Duration(days: 14);

  /// Whether it was deleted itself, waiting in Recently deleted; a studyset
  /// inside a deleted one waits with it.
  bool get isDeleted => deletedAt != null;

  /// When it goes for good, once deleted; null while it isn't.
  DateTime? get goesAt => deletedAt?.add(keptWhenDeleted);

  /// Whether it is starred, to stay at the top of the library.
  bool get isStarred => starredAt != null;

  @override
  List<Object?> get props => [
    id,
    content,
    parentId,
    position,
    archivedAt,
    deletedAt,
    starredAt,
    updatedAt,
    isPrivate,
    isLocked,
    isPartlyReadable,
    keysOnDevice,
    sharedIn,
    viewOnly,
  ];

  /// This studyset with [content] instead of its own.
  Studyset withContent(StudysetContent content) => Studyset(
    id: id,
    content: content,
    parentId: parentId,
    position: position,
    archivedAt: archivedAt,
    deletedAt: deletedAt,
    starredAt: starredAt,
    updatedAt: updatedAt,
    isPrivate: isPrivate,
    isLocked: isLocked,
    isPartlyReadable: isPartlyReadable,
    keysOnDevice: keysOnDevice,
    sharedIn: sharedIn,
    viewOnly: viewOnly,
  );
}
