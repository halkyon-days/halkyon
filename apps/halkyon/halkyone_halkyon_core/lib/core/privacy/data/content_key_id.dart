import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';

/// What a data key is for, as its ID says (ADR 0019, the reading of 22 Oct).
enum ContentKeyScope() {
  /// A private studyset's key, for everything in its tree.
  studyset,

  /// The person's own key, for their tags and settings.
  personal,

  /// No key to write with, but a signed record that the studyset it names
  /// was made readable then, which ends its earlier keys.
  readable,
}

/// A data key's ID, which says what the key is for: its scope, the
/// studyset it names, and when it was made. The ID is sealed with the key
/// and signed by the account (halkyone_keys' `sealDataKey` opens a key only
/// under the ID it was sealed with), so the instance can relabel no key:
/// the `content_key` row's own columns are never trusted.
final class const ContentKeyId({
  /// What the key is for.
  required final ContentKeyScope scope,

  /// The studyset a studyset's key or a readable record names.
  required final String? studysetId,

  /// When it was made, in milliseconds since the epoch (UTC), on the device
  /// that made it: what orders a studyset's records.
  required final int madeAt,

  /// The ID as it is stored.
  required final String value,
}) with Equatable {
  /// A new ID for [scope], naming [studysetId] for a studyset's key or
  /// readable record, made now.
  ///
  /// Made later than [after] (milliseconds), the latest record known about
  /// that studyset, whatever this device's clock says: a clock behind would
  /// make a record that never counts (the short reading of 22 Oct).
  factory next(ContentKeyScope scope, {String? studysetId, int? after}) {
    final random = Random.secure();
    final nonce = base64Url
        .encode([for (var i = 0; i < 12; i++) random.nextInt(256)])
        .replaceAll('=', '');
    final now = clock.now().toUtc().millisecondsSinceEpoch;
    final ms = after != null && after >= now ? after + 1 : now;
    final value = switch (scope) {
      ContentKeyScope.personal => 'p1.$ms.$nonce',
      ContentKeyScope.studyset => 's1.${studysetId!}.$ms.$nonce',
      ContentKeyScope.readable => 'r1.${studysetId!}.$ms.$nonce',
    };
    return ContentKeyId(
      scope: scope,
      studysetId: studysetId,
      madeAt: ms,
      value: value,
    );
  }

  /// [value] read as an ID; null for one of another form (a key made
  /// before IDs said what they are for, or one this app doesn't know),
  /// which never counts as a fact about privacy.
  static ContentKeyId? parse(String value) {
    final parts = value.split('.');
    switch (parts) {
      case ['p1', final ms, final _]:
        final madeAt = int.tryParse(ms);
        return madeAt == null
            ? null
            : ContentKeyId(
                scope: ContentKeyScope.personal,
                studysetId: null,
                madeAt: madeAt,
                value: value,
              );
      case [final kind, final studyset, final ms, final _]
          when (kind == 's1' || kind == 'r1') && studyset.isNotEmpty:
        final madeAt = int.tryParse(ms);
        return madeAt == null
            ? null
            : ContentKeyId(
                scope: kind == 's1'
                    ? ContentKeyScope.studyset
                    : ContentKeyScope.readable,
                studysetId: studyset,
                madeAt: madeAt,
                value: value,
              );
    }
    return null;
  }

  @override
  List<Object?> get props => [scope, studysetId, madeAt, value];

  @override
  String toString() => value;
}
