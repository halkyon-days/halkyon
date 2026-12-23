import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_core/halkyone_core.dart';

void main() {
  late SerialQueue queue;

  setUp(() => queue = SerialQueue());

  testWidgets("halkyone_core's SerialQueue works under a widget test when "
      'made outside it, as the stores here are', (tester) async {
    // Made in the real zone, as a store in setUp is.
    expect(await queue.run(() async => 'done'), 'done');
  });
}
