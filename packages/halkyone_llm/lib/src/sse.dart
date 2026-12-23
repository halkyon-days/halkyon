import 'dart:async';
import 'dart:convert';

/// One event of a stream of server-sent events.
final class const SseEvent({
  /// Its `event:` field; `message` where it has none.
  required final String type,

  /// Its `data:` lines, joined by line feeds.
  required final String data,
});

/// The events of a `text/event-stream` body, as the HTML Standard reads them
/// (§ 9.2.6, "Interpreting an event stream"): UTF-8 with a byte order mark
/// skipped, lines ended by CR LF, LF or CR, `:` starting a comment, a field's
/// value after its first `:` less one space, `data:` lines joined, and an
/// event dispatched at an empty line, not before: a stream that ends in the
/// middle of an event drops it. `id:` and `retry:` are read and ignored, as
/// a request here is never resumed.
Stream<SseEvent> parseSse(Stream<List<int>> bytes) async* {
  var type = '';
  final data = StringBuffer();
  var hasData = false;
  var first = true;
  await for (var line
      in bytes.transform(utf8.decoder).transform(const LineSplitter())) {
    if (first) {
      first = false;
      if (line.startsWith('\uFEFF')) {
        line = line.substring(1);
      }
    }
    if (line.isEmpty) {
      if (hasData) {
        yield SseEvent(
          type: type.isEmpty ? 'message' : type,
          data: data.toString(),
        );
      }
      type = '';
      data.clear();
      hasData = false;
      continue;
    }
    if (line.startsWith(':')) {
      continue;
    }
    final colon = line.indexOf(':');
    final field = colon < 0 ? line : line.substring(0, colon);
    var value = colon < 0 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) {
      value = value.substring(1);
    }
    switch (field) {
      case 'event':
        type = value;
      case 'data':
        if (hasData) {
          data.write('\n');
        }
        data.write(value);
        hasData = true;
    }
  }
}
