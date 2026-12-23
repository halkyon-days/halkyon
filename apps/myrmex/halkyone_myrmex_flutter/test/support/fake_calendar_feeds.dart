import 'package:halkyone_myrmex_flutter/src/feature/calendar/data/calendar_feeds.dart';

/// Serves the calendar files [served] by their address, as a feed's host
/// would, and remembers each address fetched; one it doesn't serve fails.
class FakeCalendarFeeds() implements CalendarFeedGateway {
  final served = <Uri, String>{};
  final fetched = <Uri>[];

  @override
  Future<String> fetch(Uri url) async {
    fetched.add(url);
    return served[url] ?? (throw CalendarFeedFailed('$url not served'));
  }
}
