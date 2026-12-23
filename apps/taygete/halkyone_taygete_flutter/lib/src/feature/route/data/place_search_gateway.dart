import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

/// A place the instance's search found (ADR 0030, D50): its name, where it
/// is (street, town, country; null where nothing more is known), what kind
/// of place, and its point.
final class const FoundPlace({
  required final String name,
  final String? detail,
  required final String kind,
  required final LatLng point,
}) with Equatable {
  @override
  List<Object?> get props => [name, detail, kind, point];
}

/// Why the instance found nothing.
enum SearchRefusal() {
  /// The instance searches nothing: no Photon beside it.
  off,

  /// Too short or too long a query.
  invalid,

  /// More searches a minute than the instance allows.
  tooOften,

  /// The instance, or its Photon, can't be reached now.
  unreachable,
}

/// The instance refused to search, or couldn't.
final class const SearchRefused(final SearchRefusal reason)
    implements Exception;

/// Searches for places through the instance's Photon (D50).
abstract interface class PlaceSearchGateway() {
  /// Whether the instance searches; false where it can't be asked.
  Future<bool> offered();

  /// The places [query] finds, nearest [near] first, named in [language];
  /// [SearchRefused] where it can't.
  Future<List<FoundPlace>> places(
    String query, {
    LatLng? near,
    String? language,
  });
}
