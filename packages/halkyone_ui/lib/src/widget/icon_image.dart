import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// [image], an app's icon or emblem drawn [size] logical pixels square, as
/// it is kept in memory: on a device no more than three times its size,
/// whatever the source's (the icons are 1024 px square); in a browser as it
/// is, as Firefox drew a resized one as a speck in its corner with WebGL
/// (23 Nov 2026), and a browser holds a 1024 px icon in a few MB anyway.
/// [web] is for tests.
ImageProvider iconImage(
  ImageProvider image,
  double size, {
  @visibleForTesting bool web = kIsWeb,
}) => web ? image : ResizeImage.resizeIfNeeded((size * 3).round(), null, image);
