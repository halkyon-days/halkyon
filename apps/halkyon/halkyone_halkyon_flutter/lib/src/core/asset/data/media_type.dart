/// The media type of a file named [name], by its extension: the images and
/// sounds the app shows and plays; null for any other.
String? mediaTypeOf(String name) {
  final dot = name.lastIndexOf('.');
  return dot < 0 ? null : _mediaTypes[name.substring(dot + 1).toLowerCase()];
}

/// The extensions of the images the app shows.
final imageExtensions = [
  for (final MapEntry(:key, :value) in _mediaTypes.entries)
    if (value.startsWith('image/')) key,
];

/// The extensions of the sounds the app plays.
final soundExtensions = [
  for (final MapEntry(:key, :value) in _mediaTypes.entries)
    if (value.startsWith('audio/')) key,
];

const _mediaTypes = {
  'png': 'image/png',
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'gif': 'image/gif',
  'webp': 'image/webp',
  'bmp': 'image/bmp',
  'mp3': 'audio/mpeg',
  'm4a': 'audio/mp4',
  'aac': 'audio/aac',
  'ogg': 'audio/ogg',
  'oga': 'audio/ogg',
  'opus': 'audio/ogg',
  'wav': 'audio/wav',
  'flac': 'audio/flac',
};
