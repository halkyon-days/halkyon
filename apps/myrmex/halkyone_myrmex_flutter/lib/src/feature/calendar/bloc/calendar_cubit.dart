import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/data/calendar_feeds.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/model/ical.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';

/// An event of the calendar linked to the project [projectId] (D39).
final class const FeedEvent(final String projectId, final IcalEvent event)
    with Equatable {
  @override
  List<Object?> get props => [projectId, event];
}

/// The calendars the person's projects show (ADR 0033, D39): each one's
/// file as last fetched or kept, and those whose last fetch failed.
final class CalendarState({
  final Map<String, String> texts = const {},
  final Set<String> failed = const {},
}) with Equatable {
  /// What [eventsIn] read, by its span: read once a state.
  final _read = <(DateTime, DateTime), List<FeedEvent>>{};

  /// The events running within [from] to [until], of every calendar, in
  /// order.
  List<FeedEvent> eventsIn(DateTime from, DateTime until) =>
      _read[(from, until)] ??= [
        for (final MapEntry(key: projectId, value: text) in texts.entries)
          for (final event in readIcal(text, from: from, until: until))
            FeedEvent(projectId, event),
      ]..sort((a, b) => a.event.start.compareTo(b.event.start));

  @override
  // `_read` stays out: it caches what the others give.
  // ignore: leancode_lint/missing_equatable_props
  List<Object?> get props => [texts, failed];
}

/// Follows the calendars linked to the person's projects (D39): fetched by
/// the device as a project is linked, as the app opens, every hour while
/// it is open ([start]) and when a list is pulled down ([refresh]); the
/// last copy kept in [_store] for when the device is offline.
class CalendarCubit(
  final CalendarFeedGateway _feeds,
  final CalendarStore _store,
) extends Cubit<CalendarState> {
  this : super(CalendarState());

  /// The address each project's calendar is fetched from.
  var _urls = <String, Uri>{};
  Timer? _hourly;

  /// Fetches every calendar every hour, until closed.
  void start() {
    _hourly?.cancel();
    _hourly = Timer.periodic(const Duration(hours: 1), (_) => refresh());
  }

  /// Follows [projects]: a calendar linked newly or anew is shown from its
  /// copy at once and fetched; an unlinked one's events and copy go.
  Future<void> follow(List<StoredProject> projects) async {
    final urls = <String, Uri>{
      for (final project in projects)
        project.id: ?feedUrl(project.content?.calendarUrl ?? ''),
    };
    final gone = {
      ..._urls.keys,
      for (final project in projects)
        if (project.content != null) project.id,
    }.difference(urls.keys.toSet());
    final fresh = [
      for (final MapEntry(:key, :value) in urls.entries)
        if (_urls[key] != value) key,
    ];
    _urls = urls;
    if (gone.isNotEmpty) {
      for (final id in gone) {
        await _store.delete(id);
      }
      _emit(
        texts: {...state.texts}..removeWhere((id, _) => gone.contains(id)),
        failed: state.failed.difference(gone),
      );
    }
    for (final id in fresh) {
      if (!state.texts.containsKey(id)) {
        if (await _store.read(id) case final kept?) {
          _emit(texts: {...state.texts, id: kept});
        }
      }
    }
    await Future.wait([for (final id in fresh) _fetch(id)]);
  }

  /// Fetches every calendar followed again.
  Future<void> refresh() async {
    await Future.wait([for (final id in _urls.keys) _fetch(id)]);
  }

  Future<void> _fetch(String projectId) async {
    final url = _urls[projectId];
    if (url == null) {
      return;
    }
    String? text;
    try {
      text = await _feeds.fetch(url);
    } on CalendarFeedFailed {
      text = null;
    }
    // Unlinked or linked elsewhere meanwhile: this answer is old.
    if (isClosed || _urls[projectId] != url) {
      return;
    }
    if (text == null || !isIcal(text)) {
      _emit(failed: {...state.failed, projectId});
      return;
    }
    await _store.write(projectId, text);
    if (!isClosed) {
      _emit(
        texts: {...state.texts, projectId: text},
        failed: {...state.failed}..remove(projectId),
      );
    }
  }

  void _emit({Map<String, String>? texts, Set<String>? failed}) {
    if (!isClosed) {
      emit(
        CalendarState(
          texts: texts ?? state.texts,
          failed: failed ?? state.failed,
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _hourly?.cancel();
    return super.close();
  }
}
