import 'package:halkyone_halkyon_server/src/auth/halkyon_base.dart';
import 'package:halkyone_halkyon_server/src/instance/app_compatibility.dart';
import 'package:test/test.dart';

import '../support/auth_fixtures.dart';
import '../test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('What the instance offers', (sessionBuilder, endpoints) {
    setUp(() => useHalkyonBase(sessionBuilder));

    test('names this repository as the source when the operator set '
        'nothing', () async {
      // The tests run without SOURCE_URL.
      final info = await endpoints.instance.info(
        sessionBuilder.copyWith(
          authentication: AuthenticationOverride.unauthenticated(),
        ),
      );

      expect(info.sourceCodeUrl, upstreamSourceCodeUrl);
    });

    test('says which domain handles are on', () async {
      final info = await endpoints.instance.info(
        sessionBuilder.copyWith(
          authentication: AuthenticationOverride.unauthenticated(),
        ),
      );

      expect(info.accountDomain, isNotEmpty);
    });

    test('names the oldest app build it still works with, to anyone, so an '
        'older app can say it needs an update', () async {
      final info = await endpoints.instance.info(
        sessionBuilder.copyWith(
          authentication: AuthenticationOverride.unauthenticated(),
        ),
      );

      expect(info.minimumAppBuild, minimumAppBuild);
    });

    test('suggests no Jellyfin server where the operator set none and the '
        'instance has no domain of its own (localhost)', () async {
      final info = await endpoints.instance.info(
        sessionBuilder.copyWith(
          authentication: AuthenticationOverride.unauthenticated(),
        ),
      );

      expect(info.jellyfinUrl, isNull);
    });

    test('says nothing of where its data and backups are where the '
        'operator said nothing', () async {
      // The tests run without DATA_LOCATION and BACKUP_LOCATION.
      final info = await endpoints.instance.info(
        sessionBuilder.copyWith(
          authentication: AuthenticationOverride.unauthenticated(),
        ),
      );

      expect(info.dataLocation, isNull);
      expect(info.backupLocation, isNull);
    });

    test('names no web app where the operator set none, so the reading '
        "companion offers no link to one (Halkyon's ADR 0047, D18)", () async {
      // The tests run without WEB_APP_ORIGIN.
      final info = await endpoints.instance.info(
        sessionBuilder.copyWith(
          authentication: AuthenticationOverride.unauthenticated(),
        ),
      );

      expect(info.webAppUrl, isNull);
    });
  });
}
