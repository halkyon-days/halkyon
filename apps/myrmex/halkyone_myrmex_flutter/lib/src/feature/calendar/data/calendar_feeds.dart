import 'dart:convert';

import 'package:halkyone_core/halkyone_core.dart'
    show DocumentShelf, StoredDocument;
import 'package:http/http.dart' as http;

/// Where a project's calendar is fetched from (ADR 0033, D39): the device
/// itself, so that the instance neither learns its address nor sees its
/// events.
abstract interface class CalendarFeedGateway() {
  /// The file at [url]; throws [CalendarFeedFailed] where it can't be had.
  Future<String> fetch(Uri url);
}

/// A calendar's feed that couldn't be fetched: offline, refused or gone.
final class const CalendarFeedFailed(final String reason) implements Exception {
  @override
  String toString() => 'CalendarFeedFailed: $reason';
}

/// The address a feed is fetched from: `webcal://`, as calendars hand out
/// their feeds, is HTTPS; none for an address that is neither.
Uri? feedUrl(String address) {
  final url = Uri.tryParse(address.trim());
  if (url == null || url.host.isEmpty) {
    return null;
  }
  return switch (url.scheme.toLowerCase()) {
    'webcal' || 'webcals' => url.replace(scheme: 'https'),
    'https' || 'http' => url,
    _ => null,
  };
}

/// Fetches feeds over the device's network, a slow host given up after half
/// a minute.
class HttpCalendarFeeds([final http.Client? _given])
    implements CalendarFeedGateway {
  late final http.Client _client = _given ?? http.Client();

  @override
  Future<String> fetch(Uri url) async {
    try {
      final response = await _client
          .get(url, headers: {'Accept': 'text/calendar, */*;q=0.5'})
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw CalendarFeedFailed('$url answered ${response.statusCode}');
      }
      return utf8.decode(response.bodyBytes, allowMalformed: true);
    } on CalendarFeedFailed {
      rethrow;
    } on Exception catch (error) {
      throw CalendarFeedFailed('$url: $error');
    }
  }
}

/// Fetches nothing, where none is given (tests that don't say).
class const NoCalendarFeeds() implements CalendarFeedGateway {
  @override
  Future<String> fetch(Uri url) async =>
      throw const CalendarFeedFailed('no network here');
}

/// The last copy of each project's calendar the device fetched, for when it
/// is offline (D39); not synced.
abstract interface class CalendarStore() {
  /// The project [projectId]'s copy; none where none is kept.
  Future<String?> read(String projectId);

  Future<void> write(String projectId, String text);

  /// Deletes the project [projectId]'s copy, where one is kept.
  Future<void> delete(String projectId);
}

/// The copies as documents on [shelf], the person's own shelf's
/// `calendars`: `<project>.ics`.
class DocumentCalendarStore(final DocumentShelf shelf)
    implements CalendarStore {
  StoredDocument _document(String projectId) =>
      shelf.document('${Uri.encodeComponent(projectId)}.ics');

  @override
  Future<String?> read(String projectId) => _document(projectId).read();

  // A shelf replaces a document in one step, so a copy is never half a
  // file.
  @override
  Future<void> write(String projectId, String text) =>
      _document(projectId).write(text);

  @override
  Future<void> delete(String projectId) => _document(projectId).delete();
}

/// The copies in memory, kept for the session alone.
class MemoryCalendarStore() implements CalendarStore {
  final _texts = <String, String>{};

  @override
  Future<String?> read(String projectId) async => _texts[projectId];

  @override
  Future<void> write(String projectId, String text) async =>
      _texts[projectId] = text;

  @override
  Future<void> delete(String projectId) async => _texts.remove(projectId);
}
