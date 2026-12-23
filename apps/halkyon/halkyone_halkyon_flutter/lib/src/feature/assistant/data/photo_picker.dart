import 'package:halkyone_app/halkyone_app.dart';
import 'package:image_picker/image_picker.dart'
    show ImagePicker, ImageSource, XFile;

/// Photos to go with a question (ADR 0021, D67; the developer's review of
/// 3 Nov 2026): one taken with the device's camera, or some picked from
/// its photos, read on the device and sent only with the question.
abstract interface class PhotoPicker() {
  /// Whether this device takes photos: phones do, desktops don't.
  bool get hasCamera;

  /// A photo the person takes with the camera's own app; null if they
  /// took none.
  Future<PickedFile?> take();

  /// The photos the person picks; none if they picked none.
  Future<List<PickedFile>> pick();
}

/// [PhotoPicker] through `image_picker`: the camera's own app, and the
/// system's photo picker on Android (no permission asked) and iOS, a file
/// dialog on the desktop. Photos are made at most [maxSide] wide and high,
/// which providers read as well, and small enough to send.
class ImagePickerPhotoPicker({final double maxSide = 2048})
    implements PhotoPicker {
  final _picker = ImagePicker();

  @override
  bool get hasCamera => _picker.supportsImageSource(ImageSource.camera);

  @override
  Future<PickedFile?> take() async {
    final photo = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: maxSide,
      maxHeight: maxSide,
      imageQuality: 85,
    );
    return photo == null ? null : await _read(photo);
  }

  @override
  Future<List<PickedFile>> pick() async => [
    for (final photo in await _picker.pickMultiImage(
      maxWidth: maxSide,
      maxHeight: maxSide,
      imageQuality: 85,
    ))
      await _read(photo),
  ];

  static Future<PickedFile> _read(XFile photo) async =>
      (name: photo.name, bytes: await photo.readAsBytes());
}
