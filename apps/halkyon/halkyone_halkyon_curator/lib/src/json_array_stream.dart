import 'dart:convert';

/// The elements of the array under the top-level key [key] in the JSON
/// object that [chunks] spell out, each decoded on its own once it ends: a
/// file of hundreds of megabytes is read with only one element in memory at
/// a time. What comes before the key (the object's other fields, when they
/// come first) is collected in [prefix].
Stream<Object?> jsonArrayElements(
  Stream<String> chunks, {
  required String key,
  StringBuffer? prefix,
}) async* {
  final scanner = JsonArrayScanner(key, prefix: prefix);
  await for (final chunk in chunks) {
    yield* Stream.fromIterable(scanner.feed(chunk));
  }
  scanner.close();
}

/// Finds the array under a top-level key in JSON fed to it piece by piece
/// ([feed]), and hands out its elements as each one ends.
class JsonArrayScanner(
  /// The key of the array.
  final String key, {

  /// Collects what comes before the key.
  final StringBuffer? prefix,
}) {
  /// What has come so far while the key is still being looked for.
  final _before = StringBuffer();

  /// Where the scan is: looking for the key, for the array's `[`, inside
  /// the array between elements, inside an element, or past the array.
  var _state = _State.key;

  /// Within an element: how deep in brackets, whether inside a string, and
  /// whether right after a backslash there.
  var _depth = 0;
  var _inString = false;
  var _escaped = false;
  final _element = StringBuffer();

  /// The elements [chunk] completes, decoded.
  List<Object?> feed(String chunk) {
    var text = chunk;
    if (_state == _State.key) {
      _before.write(chunk);
      final sofar = _before.toString();
      final at = sofar.indexOf('"$key"');
      if (at < 0) {
        return const [];
      }
      prefix?.write(sofar.substring(0, at));
      text = sofar.substring(at + key.length + 2);
      _state = _State.bracket;
    }
    final elements = <Object?>[];
    var start = 0;
    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      switch (_state) {
        case _State.key || _State.done:
          return elements;
        case _State.bracket:
          if (char == '[') {
            _state = _State.between;
          }
        case _State.between:
          if (char == ']') {
            _state = _State.done;
          } else if (char == '{' || char == '[' || char == '"') {
            _state = _State.element;
            _depth = char == '"' ? 0 : 1;
            _inString = char == '"';
            start = i;
          }
        case _State.element:
          if (_inString) {
            if (_escaped) {
              _escaped = false;
            } else if (char == r'\') {
              _escaped = true;
            } else if (char == '"') {
              _inString = false;
            }
          } else if (char == '"') {
            _inString = true;
          } else if (char == '{' || char == '[') {
            _depth++;
          } else if (char == '}' || char == ']') {
            _depth--;
          }
          if (!_inString && _depth == 0) {
            _element.write(text.substring(start, i + 1));
            elements.add(jsonDecode(_element.toString()));
            _element.clear();
            _state = _State.between;
          }
      }
    }
    if (_state == _State.element) {
      _element.write(text.substring(start));
    }
    return elements;
  }

  /// Ends the input: it must have held the whole array.
  void close() {
    if (_state != _State.done) {
      throw FormatException('The array under "$key" never ends.');
    }
  }
}

enum _State() {
  key,
  bracket,
  between,
  element,
  done,
}
