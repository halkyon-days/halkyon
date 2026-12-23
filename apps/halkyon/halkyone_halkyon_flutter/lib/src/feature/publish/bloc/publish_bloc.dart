import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/publish_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/release_material.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/unsettled_item.dart';

/// Publishing the studyset [_studysetId]: where it stands, and its next
/// release.
///
/// The instance builds a release from what it holds, so publishing syncs
/// first ([_sync]). It refuses a card, note or step with more than one
/// current revision, which the app merges side by side (ADR 0003) and the
/// instance doesn't: those whose changes merge are saved merged here, and
/// publishing tries once more; those changed differently on the same side
/// are left to the person, as [PublishStateReady.unsettled].
///
/// Before a release the person confirms its notes, PDFs and other files
/// (ADR 0044, D8 and D9, [PublishStateReady.material]): those not ticked
/// stay out, and so does whatever the sync before publishing brings that
/// the person never saw.
class PublishBloc(
  final PublishRepository _publishing,
  final PublicProfileRepository _profiles,
  final CardRepository _cards,
  final NoteRepository _notes,
  final LearningPathRepository _paths,
  final PdfSourceRepository _pdfs, {
  required final String _studysetId,
  required final Future<void> Function() _sync,
}) extends Bloc<PublishEvent, PublishState> {
  this : super(const PublishStateLoading()) {
    on<PublishEventStarted>(_onStarted);
    on<PublishEventRequested>(_onRequested);
    on<PublishEventWithdrawn>(_onWithdrawn);
    on<PublishEventReleaseTagged>(_onReleaseTagged);
    on<PublishEventMaterialAsked>(_onMaterialAsked);
    on<PublishEventMaterialChosen>(_onMaterialChosen);
  }

  Future<void> _onMaterialAsked(
    PublishEventMaterialAsked event,
    Emitter<PublishState> emit,
  ) async {
    if (state is! PublishStateReady) {
      return;
    }
    final (items, released) = await (
      _materialOf(event.subtree),
      _released(),
    ).wait;
    if (state case final PublishStateReady ready) {
      emit(ready.withMaterial(MaterialChoice.initial(items, released)));
    }
  }

  void _onMaterialChosen(
    PublishEventMaterialChosen event,
    Emitter<PublishState> emit,
  ) {
    if (state case final PublishStateReady ready) {
      emit(ready.withMaterial(event.choice));
    }
  }

  /// What the latest release held; none where it can't be read, which
  /// leaves everything unticked.
  Future<Set<String>> _released() async {
    try {
      return await _publishing.releasedMaterial(_studysetId);
    } on Object catch (error) {
      log('Reading the release failed', name: 'Publish', error: error);
      return const {};
    }
  }

  /// The notes, PDFs and other files of the studysets [subtree], in the
  /// order the studysets and their lists come.
  Future<List<MaterialItem>> _materialOf(List<String> subtree) async => [
    for (final studysetId in subtree) ...[
      for (final note in await _notes.notesOf(studysetId))
        MaterialItem(
          id: note.id,
          kind: MaterialKind.note,
          title: note.content.title,
          studysetId: studysetId,
        ),
      for (final source in await _pdfs.sourcesOf(studysetId))
        MaterialItem(
          id: source.id,
          kind: switch (source.content.kind) {
            FileKind.pdf => MaterialKind.pdf,
            FileKind.markdown => MaterialKind.file,
            FileKind.web => MaterialKind.web,
          },
          title: source.content.title,
          studysetId: studysetId,
        ),
    ],
  ];

  Future<void> _onWithdrawn(
    PublishEventWithdrawn event,
    Emitter<PublishState> emit,
  ) async {
    if (state case final PublishStateReady ready when !ready.publishing) {
      emit(ready.next(publishing: true));
      try {
        emit(
          PublishStateReady(
            publication: await _publishing.withdraw(_studysetId),
            profile: ready.profile,
            outcome: PublishOutcome.withdrawn,
          ),
        );
      } on Object catch (error) {
        log('Withdrawing failed', name: 'Publish', error: error);
        emit(ready.next(outcome: PublishOutcome.failed));
      }
    }
  }

  Future<void> _onReleaseTagged(
    PublishEventReleaseTagged event,
    Emitter<PublishState> emit,
  ) async {
    if (state case final PublishStateReady ready when !ready.publishing) {
      emit(ready.next(publishing: true));
      try {
        emit(
          PublishStateReady(
            publication: await _publishing.tagRelease(
              _studysetId,
              event.version,
              event.tags,
            ),
            profile: ready.profile,
            material: ready.material,
          ),
        );
      } on Object catch (error) {
        log('Tagging a release failed', name: 'Publish', error: error);
        emit(ready.next(outcome: PublishOutcome.failed));
      }
    }
  }

  Future<void> _onStarted(
    PublishEventStarted event,
    Emitter<PublishState> emit,
  ) async {
    emit(const PublishStateLoading());
    try {
      final (publication, profile) = await (
        _publishing.publication(_studysetId),
        _profiles.mine(),
      ).wait;
      emit(PublishStateReady(publication: publication, profile: profile));
    } on Object catch (error) {
      log('Reading the publication failed', name: 'Publish', error: error);
      emit(const PublishStateUnreachable());
    }
  }

  Future<void> _onRequested(
    PublishEventRequested event,
    Emitter<PublishState> emit,
  ) async {
    if (state case final PublishStateReady ready when !ready.publishing) {
      emit(ready.next(publishing: true));
      Future<Publication> publish() async {
        await _sync();
        // What the sync brought, the person never saw: it stays out.
        final ticked = ready.material?.ticked ?? const <String>{};
        final leftOut = [
          for (final item in await _materialOf(event.subtree))
            if (!ticked.contains(item.id)) item.id,
        ];
        return await _publishing.publish(
          _studysetId,
          slug: event.slug,
          notes: event.notes,
          leftOut: leftOut,
          description: event.description,
          tagNamesShown: event.tagNames,
          releaseTags: event.releaseTags,
        );
      }

      try {
        Publication published;
        try {
          published = await publish();
        } on PublishRefused catch (refused) {
          if (refused.problem != PublishProblem.conflicts ||
              (await _settle(
                refused.items.toSet(),
                event.subtree,
              )).isNotEmpty) {
            rethrow;
          }
          published = await publish();
        }
        emit(
          PublishStateReady(
            publication: published,
            profile: ready.profile,
            outcome: PublishOutcome.published,
          ),
        );
      } on PublishRefused catch (refused) {
        emit(
          ready.next(
            problem: refused.problem,
            items: refused.items,
            license: refused.license,
            unsettled: refused.problem == PublishProblem.conflicts
                ? await _unsettled(refused.items.toSet(), event.subtree)
                : const [],
          ),
        );
      } on Object catch (error) {
        log('Publishing failed', name: 'Publish', error: error);
        emit(ready.next(outcome: PublishOutcome.failed));
      }
    }
  }

  /// Saves merged each of [items] in the studysets [subtree] whose current
  /// revisions merge without a conflict, and returns those that don't.
  Future<List<UnsettledItem>> _settle(
    Set<String> items,
    List<String> subtree,
  ) => _visit(items, subtree, merge: true);

  /// Those of [items] in the studysets [subtree] with a conflict to settle.
  Future<List<UnsettledItem>> _unsettled(
    Set<String> items,
    List<String> subtree,
  ) => _visit(items, subtree, merge: false);

  Future<List<UnsettledItem>> _visit(
    Set<String> items,
    List<String> subtree, {
    required bool merge,
  }) async {
    final unsettled = <UnsettledItem>[];
    for (final studysetId in subtree) {
      for (final card in await _cards.cardsOf(studysetId)) {
        if (!items.contains(card.id)) {
          continue;
        }
        if (card.hasConflict) {
          unsettled.add(
            UnsettledItem(
              kind: UnsettledKind.card,
              id: card.id,
              studysetId: studysetId,
              title: card.content.front.plainText.trim(),
            ),
          );
        } else if (merge) {
          await _cards.saveEdit(card.id, card.content, basedOn: card.heads);
        }
      }
      for (final note in await _notes.notesOf(studysetId)) {
        if (!items.contains(note.id)) {
          continue;
        }
        if (note.hasConflict) {
          unsettled.add(
            UnsettledItem(
              kind: UnsettledKind.note,
              id: note.id,
              studysetId: studysetId,
              title: note.content.title,
            ),
          );
        } else if (merge) {
          await _notes.saveEdit(note.id, note.content, basedOn: note.heads);
        }
      }
      for (final path in await _paths.pathsOf(studysetId)) {
        for (final step in await _paths.stepsOf(path.id)) {
          if (!items.contains(step.id)) {
            continue;
          }
          if (step.hasConflict) {
            unsettled.add(
              UnsettledItem(
                kind: UnsettledKind.step,
                id: step.id,
                studysetId: studysetId,
                pathId: path.id,
                title: step.content.title,
              ),
            );
          } else if (merge) {
            await _paths.saveStep(step.id, step.content, basedOn: step.heads);
          }
        }
      }
    }
    return unsettled;
  }
}

/// What publishing came to, said once.
enum PublishOutcome() {
  /// A new release is out.
  published,

  /// It is off Explore.
  withdrawn,

  /// The instance couldn't be reached; nothing was published.
  failed,
}

/// Where publishing the studyset stands.
sealed class const PublishState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Being read.
final class const PublishStateLoading() extends PublishState;

/// The instance can't be reached.
final class const PublishStateUnreachable() extends PublishState;

/// Read: the studyset as published ([publication], null while it never
/// was), the person's public [profile] (null while they have none), whether
/// a release is on its way, why the last try was refused ([problem], about
/// [items]; the cards, notes and steps to settle as [unsettled]), and what
/// it came to ([outcome]); the last four cleared by the next try. The
/// notes, PDFs and other files going with the next release are [material],
/// null until asked for.
final class const PublishStateReady({
  final Publication? publication,
  final PublicProfile? profile,
  final bool publishing = false,
  final PublishProblem? problem,
  final List<String> items = const [],
  final String? license,
  final List<UnsettledItem> unsettled = const [],
  final PublishOutcome? outcome,
  final MaterialChoice? material,
}) extends PublishState {
  /// This state with [publishing], [problem], [items], [license],
  /// [unsettled] and [outcome] as given.
  PublishStateReady next({
    bool publishing = false,
    PublishProblem? problem,
    List<String> items = const [],
    String? license,
    List<UnsettledItem> unsettled = const [],
    PublishOutcome? outcome,
  }) => PublishStateReady(
    publication: publication,
    profile: profile,
    publishing: publishing,
    problem: problem,
    items: items,
    license: license,
    unsettled: unsettled,
    outcome: outcome,
    material: material,
  );

  /// This state with [material] chosen, the last try's outcome cleared.
  PublishStateReady withMaterial(MaterialChoice material) => PublishStateReady(
    publication: publication,
    profile: profile,
    publishing: publishing,
    problem: problem,
    items: items,
    license: license,
    unsettled: unsettled,
    material: material,
  );

  @override
  List<Object?> get props => [
    publication,
    profile,
    publishing,
    problem,
    items,
    license,
    unsettled,
    outcome,
    material,
  ];
}

/// What happens to publishing the studyset.
sealed class const PublishEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The sheet opens: read where publishing stands.
final class const PublishEventStarted() extends PublishEvent;

/// The person takes the studyset off Explore.
final class const PublishEventWithdrawn() extends PublishEvent;

/// The person is to confirm the material of the next release: read the
/// notes, PDFs and other files of the studysets [subtree] (the studyset
/// and those inside it).
final class const PublishEventMaterialAsked({
  required final List<String> subtree,
}) extends PublishEvent {
  @override
  List<Object?> get props => [subtree];
}

/// The person changed which material goes, to [choice].
final class const PublishEventMaterialChosen(final MaterialChoice choice)
    extends PublishEvent {
  @override
  List<Object?> get props => [choice];
}

/// The person publishes the next release, named [slug] (fixed after the
/// first), [notes] saying what changed; [subtree] the studyset and those
/// inside it, where the cards, notes and steps to settle are looked for.
final class const PublishEventRequested({
  required final String slug,
  required final String notes,
  required final List<String> subtree,

  /// The names of the tags the sheet showed going with it, by their ids;
  /// null where it showed none. Nothing else goes (the final reading of 22
  /// Oct).
  required final Map<String, String>? tagNames,

  /// What Explore shows as its description; null to leave it to the
  /// studyset's own.
  final RichContent? description,

  /// The tags its author gives the release.
  final List<String> releaseTags = const [],
}) extends PublishEvent {
  @override
  List<Object?> get props => [
    slug,
    notes,
    subtree,
    tagNames,
    description,
    releaseTags,
  ];
}

/// The person gives release [version] exactly [tags].
final class const PublishEventReleaseTagged({
  required final int version,
  required final List<String> tags,
}) extends PublishEvent {
  @override
  List<Object?> get props => [version, tags];
}
