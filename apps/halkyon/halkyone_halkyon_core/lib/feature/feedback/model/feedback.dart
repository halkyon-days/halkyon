import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';

/// What a thread of feedback on a published studyset is (ADR 0005, rule 6).
enum FeedbackKind() {
  /// Something wrong, pointed out.
  report,

  /// A change proposed: the content as its writer would have it.
  suggestion,

  /// A draft of new, changed and removed items, reviewed and accepted whole
  /// (Halkyon's ADR 0065): within a shared space alone, about its studyset.
  draft,
}

/// Where a thread stands, as the author decided.
enum FeedbackStatus() {
  open,
  closed,

  /// A suggestion the author took into their studyset.
  accepted,

  /// A suggestion the author turned down.
  declined,
}

/// What kind of item feedback is about.
enum FeedbackTargetKind() {
  studyset,
  card,
  note,
  step,

  /// A card proposed new, within a shared space (Halkyon's ADR 0044, D48):
  /// the target's item is the studyset it goes into.
  newCard,

  /// A note proposed new, as [newCard].
  newNote;

  /// Whether this proposes something new rather than a change.
  bool get isNew => this == newCard || this == newNote;
}

/// What feedback is about: the published studyset itself, or one of its
/// cards, notes or steps, by its id in the release, as of release
/// [version]; within a shared space, the item itself, version 0.
final class const FeedbackTarget({
  required final FeedbackTargetKind kind,
  required final String item,
  required final int version,
}) with Equatable {
  @override
  List<Object?> get props => [kind, item, version];
}

/// A file the content a suggestion proposes names: the writer's asset row,
/// and what the author needs to take it into their own files. Within a
/// shared space (Halkyon's ADR 0071, A43), a file of the writer's own can be
/// kept in the studyset's discussion until it is decided: by its [rootCid],
/// sealed with [fileKey] (base64). Nothing keeps any on the instance's sync.
final class const FeedbackFile({
  required final String assetId,
  required final String sha256,
  required final String mimeType,
  final String fileName = '',
  final String rootCid = '',
  final String fileKey = '',
}) with Equatable {
  /// Whether it is kept in a discussion, for the author to take from there.
  bool get kept => rootCid.isNotEmpty && fileKey.isNotEmpty;

  @override
  List<Object?> get props => [
    assetId,
    sha256,
    mimeType,
    fileName,
    rootCid,
    fileKey,
  ];
}

/// A reply in a thread: by its writer or by the studyset's author.
final class const FeedbackMessage({
  required final String id,
  required final PublicPerson by,
  required final bool fromAuthor,
  required final String body,
  required final DateTime createdAt,

  /// A draft as its writer revised it (Halkyon's ADR 0065, D8); null for
  /// any other reply.
  final DraftRef? draft,

  /// What accepting a draft took of it, its deciders' reply says: each
  /// item as `<kind>:<id in the pack>` (Halkyon's ADR 0065, D7); null for
  /// any other reply.
  final List<String>? taken,
}) with Equatable {
  @override
  List<Object?> get props => [
    id,
    by,
    fromAuthor,
    body,
    createdAt,
    draft,
    taken,
  ];
}

/// A thread of feedback on a published studyset: a report or a suggestion,
/// with its replies; public to everyone learning the studyset unless the
/// author hid it. Or one within the shared [space] (Halkyon's ADR 0044,
/// D46, D47), on its studyset [studysetId], for its members; there the
/// "author" is whoever decides on it, its Owner and Editors.
final class const FeedbackThread({
  required final String threadId,
  required final String publicId,
  required final String studysetTitle,
  required final String location,
  required final FeedbackKind kind,
  required final PublicPerson writer,
  required final FeedbackTarget target,
  required final DateTime createdAt,

  /// What a report says is wrong; null for a suggestion.
  final ReportCategory? category,

  /// What its writer says.
  final String body = '',

  /// A suggestion's content, its payload's JSON as the writer has it; null
  /// for a report.
  final Map<String, Object?>? proposed,
  final List<FeedbackFile> files = const [],
  final List<FeedbackMessage> messages = const [],
  final FeedbackStatus status = FeedbackStatus.open,
  final bool hidden = false,

  /// Whether the person wrote it; whether they are the studyset's author.
  final bool mine = false,
  final bool forMe = false,

  /// Whether something in it is new to the person.
  final bool unseen = false,

  /// The shared space it is in; null on a published studyset.
  final String? space,

  /// The studyset of the shared space it is about; null on a published
  /// studyset.
  final String? studysetId,

  /// A draft's pack, files and summary (Halkyon's ADR 0065); null for any
  /// other thread.
  final DraftRef? draft,
}) with Equatable {
  /// A draft as it is now (Halkyon's ADR 0065, D8): the latest its writer
  /// revised it to in a reply, else as it was submitted; null for any other
  /// thread.
  DraftRef? get currentDraft {
    if (kind != FeedbackKind.draft) {
      return null;
    }
    var current = draft;
    for (final message in messages) {
      if (message.draft case final revised?
          when message.by.handle == writer.handle && !message.fromAuthor) {
        current = revised;
      }
    }
    return current;
  }

  /// This thread read by the person, as the instance will have it once it
  /// has recorded so.
  FeedbackThread get seen => _with(unseen: false);

  /// This thread with [decision] taken, as the instance will have it once
  /// it has recorded it: shown before it has (optimistic state).
  FeedbackThread decided(FeedbackDecision decision) => switch (decision) {
    FeedbackDecision.closed => _with(status: FeedbackStatus.closed),
    FeedbackDecision.reopened => _with(status: FeedbackStatus.open),
    FeedbackDecision.hidden => _with(hidden: true),
    FeedbackDecision.shown => _with(hidden: false),
    FeedbackDecision.accepted => _with(status: FeedbackStatus.accepted),
    FeedbackDecision.declined => _with(status: FeedbackStatus.declined),
  };

  FeedbackThread _with({FeedbackStatus? status, bool? hidden, bool? unseen}) =>
      FeedbackThread(
        threadId: threadId,
        publicId: publicId,
        studysetTitle: studysetTitle,
        location: location,
        kind: kind,
        writer: writer,
        target: target,
        createdAt: createdAt,
        category: category,
        body: body,
        proposed: proposed,
        files: files,
        messages: messages,
        status: status ?? this.status,
        hidden: hidden ?? this.hidden,
        mine: mine,
        forMe: forMe,
        unseen: unseen ?? this.unseen,
        space: space,
        studysetId: studysetId,
        draft: draft,
      );

  @override
  List<Object?> get props => [
    threadId,
    publicId,
    studysetTitle,
    location,
    kind,
    writer,
    target,
    createdAt,
    category,
    body,
    proposed,
    files,
    messages,
    status,
    hidden,
    mine,
    forMe,
    unseen,
    space,
    studysetId,
    draft,
  ];
}

/// An author's decision on a thread, as stored.
enum FeedbackDecision(final String value) {
  closed('closed'),
  reopened('reopened'),
  hidden('hidden'),
  shown('shown'),
  accepted('accepted'),
  declined('declined'),
}
