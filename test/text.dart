import 'dart:io';

/// A text file read as a clone on Linux holds it, where the checks and CI run:
/// with LF line endings, whatever a Windows checkout made of them (git's
/// core.autocrlf), so the tests reading the repository's files pass there too
/// (the developer's, 30 Nov 2026).
extension TextFile on File {
  /// The file's text, each line ending in \n.
  String readTextSync() => readAsStringSync().replaceAll('\r\n', '\n');
}
