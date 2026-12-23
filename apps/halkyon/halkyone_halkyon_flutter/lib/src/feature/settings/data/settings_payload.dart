import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_app/assistant_models.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/home_layout.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_goal.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';
import 'package:halkyone_llm/halkyone_llm.dart' show LlmProtocol;

// A person's settings as their synced row stores them (see
// core/content/payload).
//
// Schema 1 held the tags each studyset is studied by. Schema 2 added how the
// person studies (mode, order, cards per round, new cards per day, back
// first), each left out while as it comes. Schema 3 added the study goal
// (period and target), the rest days (dates as YYYY-MM-DD) and the home
// layout (the widgets' order and those hidden, by name). Schema 4 added the
// Pomodoro timer's profiles and the one chosen, left out while as they come.
// Schema 5 added quizzing vocabulary as multiple choice (`quizVocabulary`,
// `quizAspect` in `study`; an aspect this app doesn't know reads as the
// meaning). Schema 6 added typing the readings of vocabulary
// (`typeReadings` in `study`). Schema 7 added writing characters and words
// by hand (`writeByHand` in `study`). Schema 8 added counting the person's
// learning in Explore (`countLearning`, ADR 0005), left out while off.
// Schema 9 added the Jellyfin items tied to each studyset (`jellyfinTies`:
// by studyset id, each a server's and an item's id), left out while there
// are none, and hiding the tags made for Jellyfin on cards being studied
// (`hideJellyfinTags`), left out while off. Schema 10 added where words
// added from a studyset go (`addDestinations`: by studyset id, a topic's
// id), left out while none is chosen. Schema 11 added that the library's
// offer to make every studyset private was answered
// (`privateOfferAnswered`, ADR 0019), left out while it wasn't. Schema 12
// added the person's own assistants (`ownAssistants`, ADR 0021, point 10:
// each an id, name, protocol by its key, address, model, API key and
// whether it reads images), left out while there are none, and kept only
// in a row sealed with the person's key. Schema 13 added the agreements to
// send a private studyset's content to an assistant (`privateAgreements`,
// ADR 0021, D17: by studyset id, the assistants as `askWith` names them),
// left out while there are none. Schema 14 added the private studysets not
// to be checked while writing (`grammarDeclined`, ADR 0024: studyset ids),
// left out while there are none; agreeing to it is an agreement as above,
// `grammar`. Schema 15 added how a learning path shows its steps
// (`pathView` in `study`, decided 10 Nov 2026: `steps` or `scroll`; one
// this app doesn't know reads as steps). Schema 16 added the studysets whose
// hints were offered readings (`hintReadingsOffered`: studyset ids, the
// developer's, 27 Nov 2026), left out while there are none. Schema 17
// added the column each of Home's widgets stands in on wide screens where
// the person put it in another than its own (`placed` in `home`: widget to
// `start` or `end`, the developer's, 27 Nov 2026), left out while there
// are none. Older schemas read with what they lack as it comes.

/// The schema this app writes.
const settingsSchemaVersion = 17;

/// Encodes [settings] into their payload.
ByteData encodeSettingsPayload(PersonSettings settings) {
  const defaults = StudyOptions();
  final study = settings.study;
  final pomodoro = settings.pomodoro;
  return encodePayload(
    settingsSchemaVersion,
    {
      'studyTags': {
        for (final MapEntry(key: studysetId, value: tags)
            in settings.studyTags.entries)
          studysetId: [
            for (final tag in tags) {'id': tag.id, 'name': tag.name},
          ],
      },
      'study': {
        if (study.mode != defaults.mode) 'mode': study.mode.name,
        if (study.order != defaults.order) 'order': study.order.name,
        if (study.cardsPerRound != defaults.cardsPerRound)
          'cardsPerRound': study.cardsPerRound,
        if (study.newPerDay != defaults.newPerDay) 'newPerDay': study.newPerDay,
        if (study.backFirst != defaults.backFirst) 'backFirst': study.backFirst,
        if (study.quizVocabulary != defaults.quizVocabulary)
          'quizVocabulary': study.quizVocabulary,
        if (study.quizAspect != defaults.quizAspect)
          'quizAspect': study.quizAspect.name,
        if (study.typeReadings != defaults.typeReadings)
          'typeReadings': study.typeReadings,
        if (study.writeByHand != defaults.writeByHand)
          'writeByHand': study.writeByHand,
        if (study.pathView != defaults.pathView)
          'pathView': study.pathView.name,
      },
      if (settings.goal case final goal?)
        'goal': {'period': goal.period.name, 'target': goal.target},
      if (settings.restDays.isNotEmpty)
        'restDays': [
          for (final day in (settings.restDays.toList()..sort())) _date(day),
        ],
      if (settings.home != const HomeLayout())
        'home': {
          'order': [for (final widget in settings.home.order) widget.name],
          'hidden': [for (final widget in settings.home.hidden) widget.name],
          if (settings.home.placed.isNotEmpty)
            'placed': {
              for (final MapEntry(key: widget, value: column)
                  in settings.home.placed.entries)
                widget.name: column.name,
            },
        },
      if (pomodoro != const PomodoroSettings())
        'pomodoro': {
          'profiles': [
            for (final profile in pomodoro.profiles) profile.toJson(),
          ],
          'selected': pomodoro.selectedId,
        },
      if (settings.countLearning) 'countLearning': true,
      if (settings.privateOfferAnswered) 'privateOfferAnswered': true,
      if (settings.hideJellyfinTags) 'hideJellyfinTags': true,
      if (settings.jellyfinTies.isNotEmpty)
        'jellyfinTies': {
          for (final MapEntry(key: studysetId, value: ties)
              in settings.jellyfinTies.entries)
            studysetId: [
              for (final tie in ties)
                {'server': tie.serverId, 'item': tie.itemId},
            ],
        },
      if (settings.addDestinations.isNotEmpty)
        'addDestinations': settings.addDestinations,
      if (settings.ownAssistants.isNotEmpty)
        'ownAssistants': [
          for (final own in settings.ownAssistants)
            {
              'id': own.id,
              'name': own.name,
              'protocol': own.protocol.key,
              'baseUrl': ?own.baseUrl,
              'model': own.model,
              'apiKey': own.apiKey,
              if (own.images) 'images': true,
            },
        ],
      if (settings.privateAgreements.isNotEmpty)
        'privateAgreements': {
          for (final MapEntry(key: studysetId, value: agreed)
              in settings.privateAgreements.entries)
            studysetId: agreed.toList()..sort(),
        },
      if (settings.grammarDeclined.isNotEmpty)
        'grammarDeclined': settings.grammarDeclined.toList()..sort(),
      if (settings.hintReadingsOffered.isNotEmpty)
        'hintReadingsOffered': settings.hintReadingsOffered.toList()..sort(),
    },
  );
}

/// [day] as YYYY-MM-DD.
String _date(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// Decodes a person's settings.
///
/// Throws a [FormatException] for anything else, including settings written
/// by a newer app version in a schema this one doesn't know.
PersonSettings decodeSettingsPayload(ByteData payload) {
  final json = decodePayload(payload, newestSchema: settingsSchemaVersion);
  if (json case {'studyTags': final Map<String, Object?> studyTags}) {
    return PersonSettings(
      studyTags: {
        for (final MapEntry(key: studysetId, value: tags) in studyTags.entries)
          studysetId: _tagRefs(tags),
      },
      study: _study(json['study']),
      goal: _goal(json['goal']),
      restDays: {
        if (json['restDays'] case final List<Object?> days)
          for (final day in days)
            if (day is String) ?_parseDate(day),
      },
      home: _home(json['home']),
      pomodoro: _pomodoro(json['pomodoro']),
      countLearning: json['countLearning'] == true,
      privateOfferAnswered: json['privateOfferAnswered'] == true,
      jellyfinTies: _jellyfinTies(json['jellyfinTies']),
      hideJellyfinTags: json['hideJellyfinTags'] == true,
      addDestinations: {
        if (json['addDestinations'] case final Map<String, Object?> chosen)
          for (final MapEntry(:key, :value) in chosen.entries)
            if (value is String) key: value,
      },
      ownAssistants: _ownAssistants(json['ownAssistants']),
      privateAgreements: _privateAgreements(json['privateAgreements']),
      grammarDeclined: {
        if (json['grammarDeclined'] case final List<Object?> ids)
          ...ids.whereType<String>(),
      },
      hintReadingsOffered: {
        if (json['hintReadingsOffered'] case final List<Object?> ids)
          ...ids.whereType<String>(),
      },
    );
  }
  throw const FormatException('Not a settings payload.');
}

/// The person's own assistants in [json]; one in a protocol this app
/// doesn't know (a newer one's), or malformed, is left out.
List<OwnAssistant> _ownAssistants(Object? json) => [
  if (json is List<Object?>)
    for (final own in json)
      if (own case {
        'id': final String id,
        'name': final String name,
        'protocol': final String protocol,
        'model': final String model,
        'apiKey': final String apiKey,
      })
        if (LlmProtocol.named(protocol) case final known?)
          OwnAssistant(
            id: id,
            name: name,
            protocol: known,
            baseUrl: switch (own['baseUrl']) {
              final String baseUrl => baseUrl,
              _ => null,
            },
            model: model,
            apiKey: apiKey,
            images: own['images'] == true,
          ),
];

/// The agreements to send private studysets in [json]; an assistant that
/// isn't named by text is skipped, and a studyset left with none.
Map<String, Set<String>> _privateAgreements(Object? json) => {
  if (json is Map<String, Object?>)
    for (final MapEntry(key: studysetId, value: agreed) in json.entries)
      if (agreed is List<Object?>)
        if (agreed.whereType<String>().toSet() case final named
            when named.isNotEmpty)
          studysetId: named,
};

List<TagRef> _tagRefs(Object? json) => switch (json) {
  final List<Object?> tags => [
    for (final tag in tags)
      switch (tag) {
        {'id': final String id, 'name': final String name} => (
          id: id,
          name: name,
        ),
        _ => throw const FormatException('A settings payload has a bad tag.'),
      },
  ],
  _ => throw const FormatException('A settings payload has bad study tags.'),
};

/// The Jellyfin ties in [json]; a tie or a studyset's list that is
/// malformed is left out.
Map<String, List<JellyfinTie>> _jellyfinTies(Object? json) => {
  if (json is Map<String, Object?>)
    for (final MapEntry(key: studysetId, value: ties) in json.entries)
      if (ties is List<Object?>)
        if ([
              for (final tie in ties)
                if (tie case {
                  'server': final String serverId,
                  'item': final String itemId,
                })
                  JellyfinTie(serverId: serverId, itemId: itemId),
            ]
            case final found when found.isNotEmpty)
          studysetId: found,
};

/// The study options in [json]; a value this app doesn't know, e.g. a mode
/// a newer version added, reads as it comes.
StudyOptions _study(Object? json) {
  if (json is! Map<String, Object?>) {
    return const StudyOptions();
  }
  T? named<T extends Enum>(List<T> values, Object? name) =>
      values.where((value) => value.name == name).firstOrNull;
  const defaults = StudyOptions();
  return defaults.copyWith(
    mode: named(LearnMode.values, json['mode']),
    order: named(StudyOrder.values, json['order']),
    cardsPerRound: switch (json['cardsPerRound']) {
      final int count => count,
      _ => null,
    },
    newPerDay: switch (json['newPerDay']) {
      final int count => count,
      _ => null,
    },
    backFirst: switch (json['backFirst']) {
      final bool backFirst => backFirst,
      _ => null,
    },
    quizVocabulary: switch (json['quizVocabulary']) {
      final bool quiz => quiz,
      _ => null,
    },
    quizAspect: named(VocabularyQuizAspect.values, json['quizAspect']),
    typeReadings: switch (json['typeReadings']) {
      final bool type => type,
      _ => null,
    },
    writeByHand: switch (json['writeByHand']) {
      final bool write => write,
      _ => null,
    },
    pathView: named(PathView.values, json['pathView']),
  );
}

/// The Pomodoro profiles in [json]; as they come when there are none, or
/// they are malformed.
PomodoroSettings _pomodoro(Object? json) {
  if (json
      case {
        'profiles': final List<Object?> profiles,
        'selected': final String selected,
      }
      when profiles.isNotEmpty) {
    try {
      return PomodoroSettings(
        profiles: [
          for (final profile in profiles) PomodoroProfile.fromJson(profile),
        ],
        selectedId: selected,
      );
    } on FormatException catch (error) {
      log('Malformed Pomodoro profiles', name: 'Settings', error: error);
    }
  }
  return const PomodoroSettings();
}

/// The study goal in [json]; none for a period this app doesn't know.
StudyGoal? _goal(Object? json) {
  if (json case {'period': final String period, 'target': final int target}) {
    final known = GoalPeriod.values
        .where((each) => each.name == period)
        .firstOrNull;
    if (known != null) {
      return StudyGoal(
        period: known,
        target: target.clamp(StudyGoal.minTarget, StudyGoal.maxTarget),
      );
    }
  }
  return null;
}

/// The day [text] names as YYYY-MM-DD, or null.
DateTime? _parseDate(String text) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (match == null) {
    return null;
  }
  return DateTime(
    int.parse(match[1]!),
    int.parse(match[2]!),
    int.parse(match[3]!),
  );
}

/// The home layout in [json]; widgets this app doesn't know are left out.
HomeLayout _home(Object? json) {
  List<HomeWidget> named(Object? names) => [
    if (names case final List<Object?> list)
      for (final name in list)
        ?HomeWidget.values.where((widget) => widget.name == name).firstOrNull,
  ];
  if (json is! Map<String, Object?>) {
    return const HomeLayout();
  }
  return HomeLayout.reconciled(
    named(json['order']),
    {...named(json['hidden'])},
    placed: {
      if (json['placed'] case final Map<String, Object?> placed)
        for (final MapEntry(key: name, value: column) in placed.entries)
          if ((
                HomeWidget.values.where((widget) => widget.name == name),
                HomeColumn.values.where((each) => each.name == column),
              )
              // Each checked for one before its first is read.
              case (
                Iterable(isNotEmpty: true, first: final widget),
                Iterable(isNotEmpty: true, first: final at),
              ))
            widget: at,
    },
  );
}
