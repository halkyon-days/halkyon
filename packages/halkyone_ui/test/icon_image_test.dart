import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

void main() {
  const icon = AssetImage('icon.png');

  test('an icon is kept at three times its size on a device', () {
    final kept = iconImage(icon, 40, web: false);

    expect(kept, isA<ResizeImage>());
    expect((kept as ResizeImage).width, 120);
    expect(kept.imageProvider, icon);
  });

  test('an icon is kept as it is in a browser, which Firefox draws as a '
      'speck once resized', () {
    expect(iconImage(icon, 40, web: true), same(icon));
  });
}
