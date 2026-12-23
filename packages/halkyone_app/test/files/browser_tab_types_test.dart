import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';

void main() {
  test('what a browser shows itself opens in a tab (ADR 0046, D6)', () {
    for (final type in [
      'application/pdf',
      'image/png',
      'image/jpeg',
      'image/gif',
      'image/webp',
      'image/avif',
      'text/plain',
      'TEXT/PLAIN; charset=utf-8',
      'audio/mpeg',
      'audio/ogg',
      'video/mp4',
      'video/webm',
    ]) {
      expect(opensInBrowserTab(type), isTrue, reason: type);
    }
  });

  test('nothing that could run as the app opens in a tab: a blob: URL has '
      "the page's origin, so it is downloaded instead", () {
    for (final type in [
      'text/html',
      'application/xhtml+xml',
      'image/svg+xml',
      'text/xml',
      'application/xml',
      'application/javascript',
      'text/javascript',
      'application/octet-stream',
      'application/vnd.oasis.opendocument.spreadsheet',
      '',
    ]) {
      expect(opensInBrowserTab(type), isFalse, reason: type);
    }
  });
}
