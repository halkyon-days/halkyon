import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/app/licences.dart';

void main() {
  testWidgets("Polar's notices, whose SDK the Loop goes through, join the "
      'licence list', (tester) async {
    registerPolarLicense();

    final entries = await tester.runAsync(
      () => LicenseRegistry.licenses.toList(),
    );
    final polar = entries!
        .where(
          (entry) => entry.packages.contains(
            "Polar BLE SDK (the Polar Loop's connection)",
          ),
        )
        .map(
          (entry) =>
              entry.paragraphs.map((paragraph) => paragraph.text).join('\n'),
        )
        .toList();
    expect(polar, hasLength(2));
    expect(polar.first, contains('SOFTWARE DEVELOPMENT KIT LIMITED LICENSE'));
    expect(polar.last, contains('Protocol Buffers'));
  });
}
