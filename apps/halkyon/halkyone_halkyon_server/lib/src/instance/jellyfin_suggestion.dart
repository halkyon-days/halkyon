import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_server/src/instance/public_suffix.dart';
import 'package:serverpod/serverpod.dart';

/// The Jellyfin server this instance suggests to its people (decided
/// 2026-10-13), which the app offers to sign in to: the operator's
/// `JELLYFIN_URL` as set (`none`: none), else `https://jellyfin.` on the
/// domain registered for the instance's public host (`learn.halkyon.eu` →
/// `jellyfin.halkyon.eu`, by the [PublicSuffixList], so an instance at
/// `example.co.uk` never names someone else's `jellyfin.co.uk`), once that
/// answers as a Jellyfin server. The instance looks, never the app: no app
/// reaches for a guessed address. It looks as the server starts and, when
/// asked an hour after, again in the background; [url] never waits.
class JellyfinSuggestion {
  JellyfinSuggestion({
    required this.configured,
    required this.host,
    required this._suffixes,
    this._answersAsJellyfin = answersAsJellyfin,
  });

  /// The suggestion of [pod], made the first time it is asked for, from
  /// the environment and its configuration.
  factory JellyfinSuggestion.of(Serverpod pod) =>
      _ofPod[pod] ??= JellyfinSuggestion(
        configured: Platform.environment['JELLYFIN_URL'],
        host: pod.config.apiServer.publicHost,
        suffixes: PublicSuffixList.read,
      );
  static final _ofPod = Expando<JellyfinSuggestion>('Jellyfin suggestion');

  /// The operator's `JELLYFIN_URL`, if set; empty counts as unset, as
  /// Compose passes an unset one so.
  final String? configured;

  /// The operator's setting, unless empty.
  String? get _setting => switch (configured?.trim()) {
    final setting? when setting.isNotEmpty => setting,
    _ => null,
  };

  /// The instance's public host.
  final String? host;

  final PublicSuffixList Function() _suffixes;
  final Future<bool> Function(Uri address) _answersAsJellyfin;

  Uri? _found;
  DateTime? _lookedAt;
  Future<void>? _looking;

  /// How long a look counts.
  static const _fresh = Duration(hours: 1);

  /// The server suggested; null while none is found, or none is to be.
  Uri? get url {
    if (_setting case final setting?) {
      return setting == 'none' ? null : Uri.tryParse(setting);
    }
    if (_lookedAt case final lookedAt?
        when clock.now().difference(lookedAt) > _fresh) {
      unawaited(look());
    }
    return _found;
  }

  /// Looks whether `jellyfin.` on the instance's registered domain answers
  /// as a Jellyfin server; nothing to look at with the operator's own
  /// setting or without such a domain. One look at a time.
  Future<void> look() => _looking ??= () async {
    try {
      if (_setting != null) {
        return;
      }
      final domain = switch (host) {
        final host? => _suffixes().registrableDomain(host),
        null => null,
      };
      if (domain == null) {
        return;
      }
      final candidate = Uri.https('jellyfin.$domain', '/');
      _found = await _answersAsJellyfin(candidate) ? candidate : null;
    } finally {
      _lookedAt = clock.now();
      _looking = null;
    }
  }();
}

/// Whether [address] answers as a Jellyfin server: its public information
/// (`System/Info/Public`, which Jellyfin gives anyone) names the product.
/// Five seconds at most; anything that fails is no.
Future<bool> answersAsJellyfin(Uri address) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final request = await client
        .getUrl(address.resolve('System/Info/Public'))
        .timeout(const Duration(seconds: 5));
    final response = await request.close().timeout(const Duration(seconds: 5));
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      return false;
    }
    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 5));
    final json = jsonDecode(body);
    return json is Map<String, Object?> &&
        json['ProductName'] == 'Jellyfin Server';
  } on Object {
    return false;
  } finally {
    client.close(force: true);
  }
}
