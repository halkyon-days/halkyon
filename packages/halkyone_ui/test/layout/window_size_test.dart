import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

void main() {
  test("Material 3's classes, by the window's width", () {
    expect(WindowSize.fromWidth(0), WindowSize.compact);
    expect(WindowSize.fromWidth(599.9), WindowSize.compact);
    expect(WindowSize.fromWidth(600), WindowSize.medium);
    expect(WindowSize.fromWidth(839.9), WindowSize.medium);
    expect(WindowSize.fromWidth(840), WindowSize.expanded);
    expect(WindowSize.fromWidth(1199.9), WindowSize.expanded);
    expect(WindowSize.fromWidth(1200), WindowSize.large);
    expect(WindowSize.fromWidth(1599.9), WindowSize.large);
    expect(WindowSize.fromWidth(1600), WindowSize.extraLarge);
  });

  test('a rail from medium on, desktop layouts from expanded on', () {
    expect(WindowSize.compact.isAtLeastMedium, isFalse);
    expect(WindowSize.medium.isAtLeastMedium, isTrue);
    expect(WindowSize.medium.isAtLeastExpanded, isFalse);
    expect(WindowSize.expanded.isAtLeastExpanded, isTrue);
    expect(WindowSize.extraLarge.isAtLeastExpanded, isTrue);
  });
}
