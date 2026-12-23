import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/photo_picker.dart';

/// A [PhotoPicker] that takes [taken] and picks [picked], noting each ask.
class FakePhotoPicker() implements PhotoPicker {
  @override
  bool hasCamera = true;

  /// What the camera takes next; null as if the person took none.
  PickedFile? taken;

  /// What the photos picked next are.
  List<PickedFile> picked = const [];

  /// How often the camera and the photos were asked, in order.
  final asked = <String>[];

  @override
  Future<PickedFile?> take() async {
    asked.add('camera');
    return taken;
  }

  @override
  Future<List<PickedFile>> pick() async {
    asked.add('photos');
    return picked;
  }
}
