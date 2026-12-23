import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart' show SpaceKeyId;
import 'package:halkyone_halkyon_core/core/privacy/data/content_key_id.dart';

/// A studyset's key's ID: never a shared space's (Halkyon's ADR 0044, D21),
/// whose keys are halkyone_content's `SpaceKeyId`.
void main() {
  test("a space key's ID is no studyset key's", () {
    const space = '01a1c000-0000-7000-8000-000000000001';

    expect(ContentKeyId.parse(SpaceKeyId.next(space).value), isNull);
  });
}
