import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// The side of an avatar, in pixels.
const avatarSide = 400;

/// [picture] as an avatar: its middle square, drawn anew at [avatarSide]
/// pixels a side (or its own, if smaller), encoded as a PNG. Drawing it
/// anew leaves out everything but the pixels: metadata such as where a
/// photo was taken stays on the device. Throws for what isn't a picture.
Future<Uint8List> avatarPng(Uint8List picture) async {
  final codec = await ui.instantiateImageCodec(picture);
  final ui.Image source;
  try {
    source = (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
  try {
    final square = math.min(source.width, source.height);
    final side = math.min(square, avatarSide);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      source,
      ui.Rect.fromLTWH(
        (source.width - square) / 2,
        (source.height - square) / 2,
        square.toDouble(),
        square.toDouble(),
      ),
      ui.Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    final drawn = await recorder.endRecording().toImage(side, side);
    try {
      final png = await drawn.toByteData(format: ui.ImageByteFormat.png);
      return png!.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
    } finally {
      drawn.dispose();
    }
  } finally {
    source.dispose();
  }
}
