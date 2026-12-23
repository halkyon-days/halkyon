import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_language_scope.dart';
import 'package:material_ui/material_ui.dart';

/// Where finding a studyset's dictionary stands.
enum DictionaryStatus() {
  /// It is being asked for.
  finding,

  /// There is one.
  found,

  /// The instance has none for the studyset's languages, the studyset
  /// has no front language, or its subject isn't one of languages
  /// ([offersDictionary]).
  none,

  /// The instance can't be reached; it is asked again once a sync goes
  /// through.
  unreachable,
}

/// Whether a studyset of [subject] is offered a dictionary: one of
/// languages, or none chosen. Elsewhere its languages only set how its
/// cards are written (Dart in British English is no English course: the
/// developer's, 1 Dec 2026).
bool offersDictionary(Subject? subject) =>
    subject == null ||
    subject == Subject.languages ||
    subject == Subject.linguistics;

/// [dictionary] by name: the language of its words, then of its meanings,
/// "Japanese–English dictionary".
String dictionaryNameOf(AppLocalizations l10n, Dictionary dictionary) =>
    l10n.dictionaryNamed(
      languageNameOf(l10n, dictionary.language),
      languageNameOf(l10n, dictionary.glossLanguage),
    );

/// The language [tag] by name (`zh-Hans`: Chinese); the tag itself for a
/// language without one here.
String languageNameOf(AppLocalizations l10n, String tag) {
  final name = l10n.languageName(tag.split('-').first.toLowerCase());
  return name == tag.split('-').first.toLowerCase() ? tag : name;
}

/// [builder]'s widget with the dictionary of the studyset around: the one
/// of [kind] (words unless given) for its languages
/// (`DictionaryRepository.dictionaryFor`), where its subject is offered
/// one ([offersDictionary]); null while it
/// is being found, when there is none, or when the instance can't be
/// reached. So whatever uses a dictionary shows only where there is one.
/// [missing], when given, stands in for [builder] without a dictionary, and
/// says why, with a way to ask again.
///
/// An instance that couldn't be reached (the app started offline) is asked
/// again once a sync goes through.
class const StudysetDictionary({
  required final Widget Function(BuildContext context, Dictionary? dictionary)
  builder,
  final Widget Function(
    BuildContext context,
    DictionaryStatus status,
    VoidCallback retry,
  )?
  missing,
  final DictionaryKind kind = DictionaryKind.words,
  super.key,
}) extends StatefulWidget {
  @override
  State<StudysetDictionary> createState() => _StudysetDictionaryState();
}

class _StudysetDictionaryState() extends State<StudysetDictionary> {
  StudysetLanguages? _languages;
  var _offered = true;
  Dictionary? _dictionary;
  var _status = DictionaryStatus.finding;

  /// Counts the askings, so only the latest one's answer counts.
  var _asked = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final languages = StudysetLanguageScope.of(context);
    final offered = offersDictionary(
      StudysetLanguageScope.subjectAround(context),
    );
    if (languages != _languages || offered != _offered) {
      _languages = languages;
      _offered = offered;
      unawaited(_find());
    }
  }

  @override
  void didUpdateWidget(StudysetDictionary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.kind != oldWidget.kind) {
      _dictionary = null;
      unawaited(_find());
    }
  }

  Future<void> _find() async {
    final asked = ++_asked;
    final dictionaries = Dependencies.of(context).dictionaries;
    final languages = _languages!;
    _status = DictionaryStatus.finding;
    try {
      final dictionary = !_offered
          ? null
          : await dictionaries.dictionaryFor(
              languages,
              kind: widget.kind,
            );
      if (mounted && asked == _asked) {
        setState(() {
          _dictionary = dictionary;
          _status = dictionary == null
              ? DictionaryStatus.none
              : DictionaryStatus.found;
        });
      }
    } on Object {
      if (mounted && asked == _asked) {
        setState(() {
          _dictionary = null;
          _status = DictionaryStatus.unreachable;
        });
      }
    }
  }

  void _retry() {
    setState(() => _status = DictionaryStatus.finding);
    unawaited(_find());
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<SyncStatusBloc, SyncStatus>(
        listenWhen: (before, now) => before.lastSyncedAt != now.lastSyncedAt,
        listener: (context, _) {
          if (_status == DictionaryStatus.unreachable) {
            _retry();
          }
        },
        child: switch ((_dictionary, widget.missing)) {
          (null, final missing?) => missing(context, _status, _retry),
          (final dictionary, _) => widget.builder(context, dictionary),
        },
      );
}
