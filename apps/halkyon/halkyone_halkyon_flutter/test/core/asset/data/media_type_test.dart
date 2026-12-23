import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/data/media_type.dart';

void main() {
  test('knows the media types of the images and sounds the app takes', () {
    expect(mediaTypeOf('cat.PNG'), 'image/png');
    expect(mediaTypeOf('neko.mp3'), 'audio/mpeg');
    expect(mediaTypeOf('diagram.svg'), isNull);
    expect(mediaTypeOf('noextension'), isNull);
  });

  test('offers the images and the sounds by their extensions', () {
    expect(imageExtensions, containsAll(['png', 'jpg', 'jpeg', 'webp']));
    expect(imageExtensions, isNot(contains('mp3')));
    expect(soundExtensions, containsAll(['mp3', 'm4a', 'ogg', 'wav']));
    expect(soundExtensions, isNot(contains('png')));
  });
}
