import 'package:equatable/equatable.dart';

/// A release's content, to make a copy of or take into one: its files of
/// JSON by path, decoded, as the release holds them (`studyset.json`,
/// `cards/<id>.json`, …), and the SHA-256 of each file their content names.
final class const PublishedRelease({
  required final String publicId,
  required final int version,
  required final Map<String, Map<String, Object?>> items,
  final List<String> files = const [],
}) with Equatable {
  @override
  List<Object?> get props => [publicId, version, items, files];
}
