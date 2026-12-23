import 'package:halkyone_halkyon_companion/companion_manifest.dart';
import 'package:test/test.dart';

/// The companion's manifests (Halkyon's ADR 0047): one source, a manifest
/// for each browser (D1), the extension's own pages alone (D2, D4), any
/// instance under its host permission (D12), fixed IDs (D11).
void main() {
  final build = CompanionBuild(
    version: '0.24.0+30',
    instance: Uri.parse('https://halkyon.li/'),
    chromiumKey: 'MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAtest',
  );
  final chromium = chromiumManifest(build);
  final firefox = firefoxManifest(build);

  group('both browsers', () {
    for (final (browser, manifest) in [
      ('Chromium', chromium),
      ('Firefox', firefox),
    ]) {
      test('$browser: Manifest V3, Halkyon at its version without the '
          'build number', () {
        expect(manifest['manifest_version'], 3);
        expect(manifest['name'], 'Halkyon');
        expect(manifest['version'], '0.24.0');
      });

      test('$browser: the sidebar is the bundled page, its WebAssembly '
          'allowed, nothing from elsewhere', () {
        expect(manifest['content_security_policy'], {
          'extension_pages':
              "script-src 'self' 'wasm-unsafe-eval'; "
              "object-src 'self'",
        });
      });

      test('$browser: no file is exposed to pages and no page is read, so '
          'none can tell it is installed (D4)', () {
        expect(manifest, isNot(contains('web_accessible_resources')));
        expect(manifest, isNot(contains('content_scripts')));
      });

      test("$browser: the build's instance is reached as installed, by its "
          'host alone; any other is asked for as it is chosen (D12)', () {
        expect(manifest['host_permissions'], ['https://halkyon.li/*']);
        expect(manifest['optional_host_permissions'], [
          'https://*/*',
          'http://localhost/*',
          'http://127.0.0.1/*',
        ]);
      });

      test('$browser: a right-click menu on selected text and the '
          "browser's session storage to hand it to the sidebar, which ask "
          'the person nothing at install; never every tab (ADR 0047, step '
          '4a)', () {
        expect(
          manifest['permissions'],
          containsAll(['contextMenus', 'storage']),
        );
        expect(manifest['permissions'], isNot(contains('tabs')));
        expect(manifest['permissions'], isNot(contains('<all_urls>')));
      });

      test('$browser: keeps what it stores, as the web app asks to', () {
        expect(manifest['permissions'], contains('unlimitedStorage'));
      });

      test('$browser: asks for no identity API: it signs in with a password '
          "in its sidebar, SimpleLogin gone (Halkyon's ADR 0055, D9)", () {
        expect(manifest['permissions'], isNot(contains('identity')));
      });

      test('$browser: a toolbar button opens it', () {
        expect(manifest['action'], {'default_title': 'Halkyon'});
      });
    }
  });

  group('Chromium', () {
    test('opens in the side panel, from Chrome 119 on, the first with '
        "WebAssembly's garbage collection, which the page is compiled for", () {
      expect(chromium['side_panel'], {'default_path': 'index.html'});
      expect(chromium['permissions'], contains('sidePanel'));
      expect(chromium['minimum_chrome_version'], '119');
    });

    test('its background script is a service worker', () {
      expect(chromium['background'], {'service_worker': 'background.js'});
    });

    test('its ID is fixed by the public key (D11)', () {
      expect(chromium['key'], build.chromiumKey);
      expect(chromium, isNot(contains('browser_specific_settings')));
    });

    test("a build without the key, on a developer's machine, leaves it "
        "out: Chromium then names it by its folder's path", () {
      final local = chromiumManifest(
        CompanionBuild(version: build.version, instance: build.instance),
      );
      expect(local, isNot(contains('key')));
    });
  });

  group('Firefox', () {
    test('opens in the sidebar, from Firefox 131 on (text fragments, D3)', () {
      expect(firefox['sidebar_action'], {
        'default_panel': 'index.html',
        'default_title': 'Halkyon',
        'open_at_install': false,
      });
      expect(firefox['permissions'], isNot(contains('sidePanel')));
    });

    test('its background script is an event page', () {
      expect(firefox['background'], {
        'scripts': ['background.js'],
      });
    });

    test('its ID is fixed by name (D11), and no key is given', () {
      expect(firefox['browser_specific_settings'], {
        'gecko': {'id': 'companion@halkyon.li', 'strict_min_version': '131.0'},
      });
      expect(firefox, isNot(contains('key')));
    });
  });

  group('the host permission of an instance', () {
    test('names its host without a port, which Firefox would ignore (2a)', () {
      expect(
        hostPermissionOf(Uri.parse('https://example.org:8443/learn/')),
        'https://example.org/*',
      );
    });

    test('keeps plain HTTP for an instance on this machine', () {
      expect(
        hostPermissionOf(Uri.parse('http://localhost:8080')),
        'http://localhost/*',
      );
    });

    test('lowers the host', () {
      expect(
        hostPermissionOf(Uri.parse('https://Halkyon.LI/')),
        'https://halkyon.li/*',
      );
    });

    test('refuses an address that is no http or https one', () {
      expect(
        () => hostPermissionOf(Uri.parse('ftp://example.org/')),
        throwsArgumentError,
      );
    });
  });

  test('a version that is not three numbers is refused, as the browsers '
      'would refuse it', () {
    for (final version in ['0.24', 'v0.24.0', '0.24.0-beta']) {
      expect(
        () => chromiumManifest(
          CompanionBuild(
            version: version,
            instance: build.instance,
            chromiumKey: build.chromiumKey,
          ),
        ),
        throwsArgumentError,
        reason: version,
      );
    }
  });
}
