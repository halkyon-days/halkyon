import 'package:halkyone_base_server/base.dart';
import 'package:test/test.dart';

/// The page an app on Linux opens for a passkey (Halkyon's ADR 0077, D11).
void main() {
  test('runs its own script alone, posts to this machine alone, and is never '
      'kept nor framed', () {
    final policy = passkeyPageHeaders['content-security-policy']!.single;
    for (final part in [
      "default-src 'none'",
      "script-src 'self'",
      'form-action http://127.0.0.1:*',
      "frame-ancestors 'none'",
      "base-uri 'none'",
    ]) {
      expect(policy, contains(part));
    }
    expect(policy, isNot(contains('connect-src')));
    expect(policy, isNot(contains('unsafe-eval')));
    expect(passkeyPageHeaders['cache-control'], ['no-store']);
    // Under no-referrer a browser sends the app `Origin: null`.
    expect(passkeyPageHeaders['referrer-policy'], ['origin']);
  });

  test("hands its script the texts in the visitor's language", () {
    final page = passkeyPage('Myrmex', built: true);
    for (final part in [
      '<script src="/passkey/page.js" defer></script>',
      'id="status"',
      'id="go"',
      'data-ready="Myrmex sent you here.',
      'data-working=',
      'data-sending=',
      'data-wrong=',
      'Continue with a passkey',
      'noindex',
    ]) {
      expect(page, contains(part));
    }
    final german = passkeyPage(
      'Myrmex',
      built: true,
      acceptLanguage: 'de-CH,de;q=0.9',
    );
    expect(german, contains('<html lang="de">'));
    expect(german, contains('Mit Passkey fortfahren'));
  });

  test('says where the app goes on, and that it was built without its '
      'script, running none', () {
    for (final (page, said) in [
      (
        passkeyPage('Myrmex', step: PasskeyPageStep.done, built: true),
        'goes on',
      ),
      (
        passkeyPage('Myrmex', step: PasskeyPageStep.ended, built: true),
        'Try again in Myrmex.',
      ),
      (passkeyPage('Myrmex', built: false), 'Sign in to Myrmex'),
    ]) {
      expect(page, contains(said));
      expect(page, isNot(contains('<script')));
    }
  });
}
