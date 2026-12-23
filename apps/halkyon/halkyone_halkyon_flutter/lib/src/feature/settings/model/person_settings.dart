import 'package:equatable/equatable.dart';
import 'package:halkyone_app/assistant_models.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/home_layout.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_goal.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';

/// A person's settings that follow them to every device (ADR 0004, rule 4).
final class const PersonSettings({
  /// The tags each studyset is studied by, by the studyset's id: its cards
  /// with any of them. A studyset not listed studies all its cards.
  final Map<String, List<TagRef>> studyTags = const {},

  /// How the person studies.
  final StudyOptions study = const StudyOptions(),

  /// The person's study goal; null without one.
  final StudyGoal? goal,

  /// The days the person rests, which keep their streak: local dates,
  /// without a time.
  final Set<DateTime> restDays = const {},

  /// How the home dashboard is arranged.
  final HomeLayout home = const HomeLayout(),

  /// The Pomodoro timer's profiles, and the one chosen.
  final PomodoroSettings pomodoro = const PomodoroSettings(),

  /// Whether the person's learning counts towards how many people learn a
  /// published studyset on the instance (Explore's "learn this here",
  /// ADR 0005); nobody is counted unless they choose to be.
  final bool countLearning = false,

  /// Whether the person answered the library's offer to make every
  /// studyset private (ADR 0019, D4), on any of their devices: asked once,
  /// whatever the answer.
  final bool privateOfferAnswered = false,

  /// The Jellyfin shows, films and videos each studyset is tied to, by the
  /// studyset's id, in the order tied: ids only, of any of the person's
  /// servers.
  final Map<String, List<JellyfinTie>> jellyfinTies = const {},

  /// Whether cards being studied leave out the tags the app made for where
  /// words were met on Jellyfin ([Tag.fromJellyfin]; decided 2026-10-13,
  /// switched in Manage tags).
  final bool hideJellyfinTags = false,

  /// Where words added from a studyset's dictionary or Watch screen go, by
  /// the studyset's id: one of its topics (decided 2026-10-16). A studyset
  /// not listed takes them itself.
  final Map<String, String> addDestinations = const {},

  /// The person's own assistants, each with its key, in the order added
  /// (ADR 0021, point 10): kept only where the settings are sealed with the
  /// person's key (`SettingsRepository.update`).
  final List<OwnAssistant> ownAssistants = const [],

  /// The assistants the person agreed may be sent a private studyset's
  /// content (ADR 0021, D9, D17), by the id of the private studyset its
  /// tree is private by, each as `DeviceSettings.askWith` names it
  /// (`assistant:<id>`, `own:<id>`): asked once per studyset and
  /// assistant, and taken back in the studyset's privacy dialog. The
  /// instance's spelling and grammar checks are agreed to so too, as
  /// [grammarAgreementKey] (ADR 0024).
  final Map<String, Set<String>> privateAgreements = const {},

  /// The private studysets the person said are not to be checked for
  /// spelling and grammar while writing (ADR 0024), by the id of the
  /// studyset each tree is private by: asked once, as an agreement is, and
  /// taken back in the same dialog.
  final Set<String> grammarDeclined = const {},

  /// The studysets whose hints without readings were offered them, by id
  /// (the developer's, 27 Nov 2026): offered once, in a sheet, as the
  /// studyset opens; afterwards the card browser's menu adds them.
  final Set<String> hintReadingsOffered = const {},
}) with Equatable {
  /// The tags the studyset [studysetId] is studied by; none for all its
  /// cards.
  List<TagRef> studyTagsOf(String studysetId) =>
      studyTags[studysetId] ?? const [];

  /// These settings with the studyset [studysetId] studied by [tags], or by
  /// all its cards when there are none.
  PersonSettings withStudyTags(String studysetId, List<TagRef> tags) =>
      copyWith(
        studyTags: {
          for (final MapEntry(:key, :value) in studyTags.entries)
            if (key != studysetId) key: value,
          if (tags.isNotEmpty) studysetId: tags,
        },
      );

  /// The Jellyfin items tied to the studyset [studysetId], in the order
  /// tied.
  List<JellyfinTie> jellyfinTiesOf(String studysetId) =>
      jellyfinTies[studysetId] ?? const [];

  /// These settings with [tie] tied to the studyset [studysetId], once.
  PersonSettings withJellyfinTie(String studysetId, JellyfinTie tie) {
    final ties = jellyfinTiesOf(studysetId);
    return ties.contains(tie)
        ? this
        : _withJellyfinTies(studysetId, [...ties, tie]);
  }

  /// These settings with [tie] untied from the studyset [studysetId].
  PersonSettings withoutJellyfinTie(String studysetId, JellyfinTie tie) =>
      _withJellyfinTies(studysetId, [
        for (final each in jellyfinTiesOf(studysetId))
          if (each != tie) each,
      ]);

  PersonSettings _withJellyfinTies(String studysetId, List<JellyfinTie> ties) =>
      copyWith(
        jellyfinTies: {
          for (final MapEntry(:key, :value) in jellyfinTies.entries)
            if (key != studysetId) key: value,
          if (ties.isNotEmpty) studysetId: ties,
        },
      );

  /// The studyset chosen for words added from the studyset [studysetId];
  /// null while none is, when they go to the studyset itself.
  String? addDestinationOf(String studysetId) => addDestinations[studysetId];

  /// These settings with words added from the studyset [studysetId] going
  /// to [destinationId]; to the studyset itself, the choice is forgotten.
  PersonSettings withAddDestination(String studysetId, String destinationId) =>
      copyWith(
        addDestinations: {
          for (final MapEntry(:key, :value) in addDestinations.entries)
            if (key != studysetId) key: value,
          if (destinationId != studysetId) studysetId: destinationId,
        },
      );

  /// These settings with [assistant] among the person's own, in place of
  /// the one with its ID, else last.
  PersonSettings withOwnAssistant(OwnAssistant assistant) => copyWith(
    ownAssistants: [
      for (final each in ownAssistants)
        if (each.id == assistant.id) assistant else each,
      if (!ownAssistants.any((each) => each.id == assistant.id)) assistant,
    ],
  );

  /// These settings without the person's own assistant [id] names.
  PersonSettings withoutOwnAssistant(String id) => copyWith(
    ownAssistants: [
      for (final each in ownAssistants)
        if (each.id != id) each,
    ],
  );

  /// The assistants agreed to be sent the private studyset [studysetId]'s
  /// content.
  Set<String> privateAgreementsOf(String studysetId) =>
      privateAgreements[studysetId] ?? const {};

  /// Whether the person agreed that [assistantKey] may be sent the private
  /// studyset [studysetId]'s content.
  bool agreedToSend(String studysetId, String assistantKey) =>
      privateAgreementsOf(studysetId).contains(assistantKey);

  /// These settings with [assistantKey] agreed to be sent the content of
  /// each private studyset of [studysetIds].
  PersonSettings withPrivateAgreements(
    Iterable<String> studysetIds,
    String assistantKey,
  ) {
    final agreed = studysetIds.toSet();
    return copyWith(
      privateAgreements: {
        for (final MapEntry(:key, :value) in privateAgreements.entries)
          if (!agreed.contains(key)) key: value,
        for (final id in agreed) id: {...privateAgreementsOf(id), assistantKey},
      },
    );
  }

  /// These settings with the agreement that [assistantKey] may be sent the
  /// private studyset [studysetId]'s content taken back.
  PersonSettings withoutPrivateAgreement(
    String studysetId,
    String assistantKey,
  ) {
    final left = {...privateAgreementsOf(studysetId)}..remove(assistantKey);
    return copyWith(
      privateAgreements: {
        for (final MapEntry(:key, :value) in privateAgreements.entries)
          if (key != studysetId) key: value,
        if (left.isNotEmpty) studysetId: left,
      },
    );
  }

  /// Whether the private studyset [studysetId] is checked for spelling and
  /// grammar while writing: true once agreed, false once declined, null
  /// while not asked (ADR 0024).
  bool? grammarAnswerOf(String studysetId) =>
      agreedToSend(studysetId, grammarAgreementKey)
      ? true
      : (grammarDeclined.contains(studysetId) ? false : null);

  /// These settings with the private studyset [studysetId] checked while
  /// writing ([check]) or not.
  PersonSettings withGrammarAnswer(String studysetId, {required bool check}) {
    final answered = withoutGrammarAnswer(studysetId);
    return check
        ? answered.withPrivateAgreements([studysetId], grammarAgreementKey)
        : answered.copyWith(
            grammarDeclined: {...answered.grammarDeclined, studysetId},
          );
  }

  /// These settings with the answer for the private studyset [studysetId]
  /// taken back: it is asked again.
  PersonSettings withoutGrammarAnswer(String studysetId) =>
      withoutPrivateAgreement(studysetId, grammarAgreementKey).copyWith(
        grammarDeclined: {...grammarDeclined}..remove(studysetId),
      );

  /// These settings with the studyset [studysetId]'s hints offered
  /// readings.
  PersonSettings withHintReadingsOffered(String studysetId) => copyWith(
    hintReadingsOffered: {...hintReadingsOffered, studysetId},
  );

  /// These settings with [study] as how the person studies.
  PersonSettings withStudy(StudyOptions study) => copyWith(study: study);

  /// These settings with [goal] as the study goal, or none when null.
  PersonSettings withGoal(StudyGoal? goal) => PersonSettings(
    studyTags: studyTags,
    study: study,
    goal: goal,
    restDays: restDays,
    home: home,
    pomodoro: pomodoro,
    countLearning: countLearning,
    privateOfferAnswered: privateOfferAnswered,
    jellyfinTies: jellyfinTies,
    hideJellyfinTags: hideJellyfinTags,
    addDestinations: addDestinations,
    ownAssistants: ownAssistants,
    privateAgreements: privateAgreements,
    grammarDeclined: grammarDeclined,
    hintReadingsOffered: hintReadingsOffered,
  );

  /// These settings with [pomodoro] as the Pomodoro timer's profiles.
  PersonSettings withPomodoro(PomodoroSettings pomodoro) =>
      copyWith(pomodoro: pomodoro);

  /// These settings with some fields replaced; [withGoal] clears the goal.
  PersonSettings copyWith({
    Map<String, List<TagRef>>? studyTags,
    StudyOptions? study,
    StudyGoal? goal,
    Set<DateTime>? restDays,
    HomeLayout? home,
    PomodoroSettings? pomodoro,
    bool? countLearning,
    bool? privateOfferAnswered,
    Map<String, List<JellyfinTie>>? jellyfinTies,
    bool? hideJellyfinTags,
    Map<String, String>? addDestinations,
    List<OwnAssistant>? ownAssistants,
    Map<String, Set<String>>? privateAgreements,
    Set<String>? grammarDeclined,
    Set<String>? hintReadingsOffered,
  }) => PersonSettings(
    studyTags: studyTags ?? this.studyTags,
    study: study ?? this.study,
    goal: goal ?? this.goal,
    restDays: restDays ?? this.restDays,
    home: home ?? this.home,
    pomodoro: pomodoro ?? this.pomodoro,
    countLearning: countLearning ?? this.countLearning,
    privateOfferAnswered: privateOfferAnswered ?? this.privateOfferAnswered,
    jellyfinTies: jellyfinTies ?? this.jellyfinTies,
    hideJellyfinTags: hideJellyfinTags ?? this.hideJellyfinTags,
    addDestinations: addDestinations ?? this.addDestinations,
    ownAssistants: ownAssistants ?? this.ownAssistants,
    privateAgreements: privateAgreements ?? this.privateAgreements,
    grammarDeclined: grammarDeclined ?? this.grammarDeclined,
    hintReadingsOffered: hintReadingsOffered ?? this.hintReadingsOffered,
  );

  /// These settings with what only [other] has added: where both have a
  /// setting, these win; rest days of both count. Two devices' settings
  /// fold so.
  PersonSettings foldedWith(PersonSettings other) => PersonSettings(
    studyTags: {...other.studyTags, ...studyTags},
    // Options left as they come count as none.
    study: study == const StudyOptions() ? other.study : study,
    goal: goal ?? other.goal,
    restDays: {...other.restDays, ...restDays},
    home: home == const HomeLayout() ? other.home : home,
    pomodoro: pomodoro == const PomodoroSettings() ? other.pomodoro : pomodoro,
    // Off where either says off (ADR 0019, the final reading of 22 Oct):
    // an instance withholding a newer off and handing back an older on, or
    // an on another device wrote before it, could otherwise switch counting
    // on; the person switches it on again at worst.
    countLearning: countLearning && other.countLearning,
    privateOfferAnswered: privateOfferAnswered || other.privateOfferAnswered,
    jellyfinTies: {...other.jellyfinTies, ...jellyfinTies},
    hideJellyfinTags: hideJellyfinTags || other.hideJellyfinTags,
    addDestinations: {...other.addDestinations, ...addDestinations},
    // By their IDs, as ties are by studyset: these win.
    ownAssistants: [
      ...ownAssistants,
      for (final each in other.ownAssistants)
        if (!ownAssistants.any((own) => own.id == each.id)) each,
    ],
    // Only where both hold them, as Count me: an instance handing back an
    // older row, or a row another device wrote before a Take back, could
    // otherwise send a private studyset again; the person is asked again
    // at worst.
    privateAgreements: {
      for (final MapEntry(key: studysetId, value: agreed)
          in privateAgreements.entries)
        if (agreed.intersection(other.privateAgreementsOf(studysetId))
            case final both when both.isNotEmpty)
          studysetId: both,
    },
    // Declined where either says so, for the same reason.
    grammarDeclined: {...grammarDeclined, ...other.grammarDeclined},
    hintReadingsOffered: {
      ...hintReadingsOffered,
      ...other.hintReadingsOffered,
    },
  );

  @override
  List<Object?> get props => [
    studyTags,
    study,
    goal,
    restDays,
    home,
    pomodoro,
    countLearning,
    privateOfferAnswered,
    jellyfinTies,
    hideJellyfinTags,
    addDestinations,
    ownAssistants,
    privateAgreements,
    grammarDeclined,
    hintReadingsOffered,
  ];
}

/// What [PersonSettings.privateAgreements] name the instance's spelling and
/// grammar checks by (ADR 0024): not an assistant, whose keys are
/// `assistant:<id>` and `own:<id>`.
const grammarAgreementKey = 'grammar';
