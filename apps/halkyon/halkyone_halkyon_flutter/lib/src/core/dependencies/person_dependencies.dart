import 'package:flutter/widgets.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_deletions.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_repository.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/suggested_gateways.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_deletions.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_tabs.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/chosen_studyset.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_checks.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/assistant_lookups.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/conversation_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/data/card_drafts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/data/discussion_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/book_uses.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_books.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/learning_path_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/memory_path_answer_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_run_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/practice_link.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/publish_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/studyset_sharing.dart'
    show SpaceSetup;
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_progress_repository.dart';

/// Everything that belongs to one signed-in person: their local database, its
/// sync, and the repositories over it.
///
/// Opened when they sign in and disposed when the person changes, so nothing
/// of one person's session reaches another's (halkyone_app's [PersonScope]).
class PersonDependencies({
  /// The sync of the person's data with the server, and where it stands.
  required final SyncService sync,

  /// This device's registration with the instance, woken to sync while
  /// closed (ADR 0054); none where the device has no distributor library.
  final PushRegistrar? push,

  /// The person's studysets.
  required final StudysetRepository studysets,

  /// The person's flashcards.
  required final CardRepository cards,

  /// The person's notes.
  required final NoteRepository notes,

  /// The person's learning paths and their steps.
  required final LearningPathRepository paths,

  /// Where the person stands in their learning paths.
  required final PathProgressRepository pathProgress,

  /// The person's PDFs and how far they have read them.
  required final PdfSourceRepository pdfSources,

  /// The person's practice: their studysets' environments and scenarios
  /// (ADR 0082).
  required final PracticeRepository practice,

  /// Practising in an editor paired on this device (ADR 0082, D7); none on
  /// a phone, nor in a release until Halkyon's extension is out.
  final PracticeLink? practiceLink,

  /// Books read from the person's Jellyfin server on this device
  /// (Halkyon's ADR 0048).
  required final JellyfinBooks jellyfinBooks,

  /// Where the books read so are in use: the person's studysets and
  /// Explore (Halkyon's ADR 0048, D6, D9).
  required final BookUses bookUses,

  /// The person's reviews.
  required final ReviewRepository reviews,

  /// The progress of every studyset of the person, worked out once for the
  /// library and every studyset open.
  required final StudysetProgressRepository studysetProgress,

  /// The person's tags and which cards, notes and paths have them.
  required final TagRepository tags,

  /// The person's settings, which follow them to every device.
  required final SettingsRepository settings,

  /// The person's conversations with assistants, kept sealed (ADR 0021,
  /// D13).
  required final ConversationRepository conversations,

  /// What an assistant may look up in the person's studysets, within the
  /// scope of a question (ADR 0021, D7).
  required final AssistantLookups assistantLookups,

  /// The files of the person's content: images, sounds and PDFs.
  required final AssetRepository assets,

  /// The deleted studysets: Recently deleted, and deleting them for good.
  required final StudysetDeletions deletions,

  /// The note deletions that can still be undone.
  required final NoteDeletions noteDeletions,

  /// The card deletions that can still be undone.
  required final CardDeletions cardDeletions,

  /// The learning path deletions that can still be undone.
  required final LearningPathDeletions pathDeletions,

  /// The deletions of paths' steps that can still be undone.
  required final StepDeletions stepDeletions,

  /// The PDF deletions that can still be undone.
  required final PdfDeletions pdfDeletions,

  /// The deletions of kept conversations that can still be undone.
  required final ConversationDeletions conversationDeletions,

  /// Where this device keeps the person's Pomodoro timer.
  required final PomodoroRunStore pomodoroRuns,

  /// The tab each of the person's studysets was left on, on this device.
  required final StudysetTabs studysetTabs,

  /// The studyset the reading companion reads for, on this browser
  /// (Halkyon's ADR 0047, D13); kept by the app too, unused there.
  required final ChosenStudyset chosenStudyset,

  /// The cards the composer holds that aren't stored yet, on this device
  /// alone (ADR 0064).
  required final CardDrafts cardDrafts,

  /// The shared spaces someone else owns, as this device last knew.
  required final SpaceOwners spaceOwners,

  /// Each shared space's members, as this device last knew (ADR 0049, D5).
  required final SpaceFaces spaceFaces,

  /// Publishing the person's studysets.
  required final PublishRepository publishing,

  /// What others published, and the person's copies of it.
  required final ExploreRepository explore,

  /// Reports and suggestions on published studysets and within shared ones.
  required final FeedbackRepository feedback,

  /// Published studysets' discussions.
  required final DiscussionRepository discussions,

  /// Spelling and grammar checked by the instance's LanguageTool (ADR
  /// 0024).
  required final GrammarChecks grammar,

  /// The shared spaces the person is in, with their members (Halkyon's ADR
  /// 0044).
  required final SharedSpaceGateway sharedSpaces,

  /// The shared spaces' keys and how this device sees each member's keys.
  required final SharedKeys sharedKeys,

  /// A new space readied on this device as a studyset is shared.
  required final SpaceSetup spaceSetup,

  /// The person's courses, in their own space until shared (ADR 0079; ADR
  /// 0084, D15).
  required final CourseRepository courses,
  final Future<void> Function()? _onDispose,
}) implements Disposable {
  /// The same person's dependencies with their studysets, cards, notes,
  /// paths and PDF sources read as accepting the draft [layer] is made of
  /// would leave them, writing nothing (Halkyon's ADR 0065, D17): for a
  /// studyset looked at as a suggestion. The suggestion's own [files] read
  /// as the person's do, and paths tried keep their answers in memory
  /// alone. Disposing them closes what they opened, never the person's
  /// own.
  PersonDependencies suggesting(SuggestedLayer layer, {ForeignFiles? files}) {
    final pathProgress = PathProgressRepository(MemoryPathAnswerGateway());
    final assets = files == null ? this.assets : this.assets.withForeign(files);
    final studysets = this.studysets.suggesting(layer);
    final cards = this.cards.suggesting(layer);
    final notes = this.notes.suggesting(layer);
    final paths = this.paths.suggesting(layer);
    final pdfSources = this.pdfSources.suggesting(layer);
    final studysetProgress = StudysetProgressRepository(
      studysets: studysets,
      cards: cards,
      notes: notes,
      paths: paths,
      pdfs: pdfSources,
      practice: practice,
      reviews: reviews,
      settings: settings,
    );
    return PersonDependencies(
      sync: sync,
      push: push,
      studysets: studysets,
      cards: cards,
      notes: notes,
      paths: paths,
      pathProgress: pathProgress,
      pdfSources: pdfSources,
      // not in a draft's layers: the person's own, as it is
      practice: practice,
      jellyfinBooks: jellyfinBooks,
      bookUses: bookUses,
      reviews: reviews,
      studysetProgress: studysetProgress,
      tags: tags,
      settings: settings,
      conversations: conversations,
      assistantLookups: assistantLookups,
      assets: assets,
      deletions: deletions,
      noteDeletions: noteDeletions,
      cardDeletions: cardDeletions,
      pathDeletions: pathDeletions,
      stepDeletions: stepDeletions,
      pdfDeletions: pdfDeletions,
      conversationDeletions: conversationDeletions,
      pomodoroRuns: pomodoroRuns,
      studysetTabs: studysetTabs,
      chosenStudyset: chosenStudyset,
      cardDrafts: cardDrafts,
      spaceOwners: spaceOwners,
      spaceFaces: spaceFaces,
      publishing: publishing,
      explore: explore,
      feedback: feedback,
      discussions: discussions,
      grammar: grammar,
      sharedSpaces: sharedSpaces,
      sharedKeys: sharedKeys,
      spaceSetup: spaceSetup,
      courses: courses,
      onDispose: () async {
        await pathProgress.dispose();
        if (files != null) {
          await assets.dispose();
        }
        await studysetProgress.dispose();
        await studysets.dispose();
        await cards.dispose();
        await notes.dispose();
        await paths.dispose();
        await pdfSources.dispose();
      },
    );
  }

  /// The dependencies of the person signed in above [context]
  /// ([PersonScope]).
  static PersonDependencies of(BuildContext context) =>
      PersonScope.of<PersonDependencies>(context);

  /// As [of], or null where nobody is signed in above [context].
  static PersonDependencies? maybeOf(BuildContext context) =>
      PersonScope.maybeOf<PersonDependencies>(context);

  /// Closes what was opened for the person.
  @override
  Future<void> dispose() async {
    await _onDispose?.call();
  }
}
