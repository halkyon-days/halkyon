import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';

void main() {
  test("Polar's marks for no value (-1, -100, 0) are no value, the "
      "person's own figures kept", () {
    const fromBand = Recharge(
      ansStatus: -100,
      recovery: -1,
      recoverySubLevel: -1,
      rri: 1000,
      rmssd: 69,
      breathInterval: 4380,
      baselineRri: 0,
      baselineRmssd: -1,
    );
    expect(
      fromBand.known,
      const Recharge(rri: 1000, rmssd: 69, breathInterval: 4380),
    );
  });

  test('figures in their ranges stay as they are', () {
    const fromBand = Recharge(
      ansStatus: -2.5,
      recovery: 4,
      recoverySubLevel: 2,
      rmssd: 48,
      baselineRmssd: 45,
    );
    expect(fromBand.known, fromBand);
  });
}
