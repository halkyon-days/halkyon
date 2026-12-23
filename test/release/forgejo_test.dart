import 'package:test/test.dart';

import '../../tool/src/release/forgejo.dart';
import 'fixtures.dart';

// What a release asks of its Forgejo token and of the Snap Store, said before
// anything is built: on 22 Nov 2026 a token without read:user passed every
// check and failed half an hour in, at the registry's login, and a snap
// whose name was never registered failed at the very end.

void main() {
  group('the Forgejo token', () {
    test('is asked for with every scope a release uses: the repository, the '
        "registry and the account's name, which the registry's login "
        'takes', () {
      expect(forgejoTokenScopes(testApp), [
        'write:repository',
        'write:package',
        'read:user',
      ]);
    });
  });

  group("Forgejo's refusal", () {
    test('names the status and what Forgejo said', () {
      expect(
        forgejoRefusal(
          403,
          '{"message":"token does not have at least one of required '
          'scope(s): [read:user]","url":"https://code.example.org/api/swagger"}',
        ),
        'HTTP 403: token does not have at least one of required scope(s): '
        '[read:user]',
      );
    });

    test('names the status alone where Forgejo said nothing readable', () {
      expect(forgejoRefusal(502, '<html>Bad Gateway</html>'), 'HTTP 502');
      expect(forgejoRefusal(401, '{"message":"  "}'), 'HTTP 401');
      expect(forgejoRefusal(404, '[]'), 'HTTP 404');
    });
  });

  group('the snap names registered', () {
    test("are the first column of snapcraft names' table", () {
      expect(
        registeredSnapNames(
          'Name           Since                 Visibility    Notes\n'
          'halkyon        2026-11-12T21:31:37Z  public        -\n'
          'myrmex         2026-11-12T21:31:46Z  public        -\n',
        ),
        {'halkyon', 'myrmex'},
      );
    });

    test('are none where snapcraft lists none', () {
      expect(registeredSnapNames(''), isEmpty);
      expect(registeredSnapNames('No registered snaps\n'), isEmpty);
    });
  });
}
