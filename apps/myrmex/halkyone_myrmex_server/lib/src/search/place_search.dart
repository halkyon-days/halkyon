import 'dart:collection';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:halkyone_myrmex_server/src/generated/protocol.dart';
import 'package:halkyone_myrmex_server/src/search/photon.dart';
import 'package:serverpod/serverpod.dart';

/// Searching for places on this instance (ADR 0033, D32), through its Photon
/// where it has one, for a person as often as [perMinute] allows. Neither
/// the query nor the places are kept or logged; the counts live in memory
/// alone.
class PlaceSearch {
  PlaceSearch({this.finder});

  /// The search of [pod], made the first time it is asked for, from the
  /// operator's `PHOTON_URL` (empty: none). Tests set their own.
  factory PlaceSearch.of(Serverpod pod) => _ofPod[pod] ??= PlaceSearch(
    finder: switch (Platform.environment['PHOTON_URL']?.trim()) {
      final url? when url.isNotEmpty => HttpPhoton(Uri.parse(url)),
      _ => null,
    },
  );
  static final _ofPod = Expando<PlaceSearch>('PlaceSearch');

  /// Makes [search] the one of [pod].
  static void use(Serverpod pod, PlaceSearch search) => _ofPod[pod] = search;

  /// The instance's Photon; none: it finds nothing.
  final PlaceFinder? finder;

  /// The fewest and the most characters a query has.
  static const minQuery = 2;
  static const maxQuery = 200;

  /// The most places an answer lists.
  static const limit = 8;

  /// The most asked of Photon, as what is no place to go is left out of it.
  static const _askedOfPhoton = 12;

  /// How far around a point a person looks for a place to go, and for the
  /// address naming it.
  static const nearbyKm = 0.5;
  static const addressKm = 0.1;

  /// What a list of places around a point is made of: a plain lookup finds
  /// the nearest house numbers alone (komoot's Photon, 5 Nov 2026).
  static const _placesToGo = {'shop', 'amenity', 'tourism', 'leisure'};

  /// The most asked of Photon around a point, as more is left out of it.
  static const _askedAround = 20;

  /// The most searches a person may make in a minute: the location sheet asks
  /// as they type, a pause after each word, and as the map stops moving.
  static const perMinute = 60;

  /// The languages Photon names places in; any other gets its own names.
  static const languages = {'en', 'de'};

  final _asked = HashMap<UuidValue, Queue<DateTime>>();

  /// The places [query] finds for [person], those nearest [near] first, named
  /// in [language]. Refused ([SearchRefused]) without a Photon, for a query
  /// or a point it doesn't take, beyond [perMinute], where Photon doesn't
  /// answer.
  Future<List<Place>> places(
    UuidValue person,
    String query, {
    PlacePoint? near,
    String? language,
  }) async {
    final finder = this.finder;
    if (finder == null) {
      throw SearchRefused(reason: 'off');
    }
    final trimmed = query.trim();
    if (trimmed.length < minQuery ||
        trimmed.length > maxQuery ||
        (near != null && !_onEarth(near))) {
      throw SearchRefused(reason: 'invalid');
    }
    _count(person);
    try {
      return placesOf(
        await finder.search(
          trimmed,
          near: near,
          language: languages.contains(language) ? language : null,
          limit: _askedOfPhoton,
        ),
      ).take(limit).toList();
    } on PhotonFailed {
      throw SearchRefused(reason: 'unreachable');
    }
  }

  /// What is around [at] for [person], named in [language]: the address
  /// that names a pin, and the places to go to. Refused as [places] is, and
  /// counted as one search.
  Future<Nearby> nearby(
    UuidValue person,
    PlacePoint at, {
    String? language,
  }) async {
    final finder = this.finder;
    if (finder == null) {
      throw SearchRefused(reason: 'off');
    }
    if (!_onEarth(at)) {
      throw SearchRefused(reason: 'invalid');
    }
    _count(person);
    final named = languages.contains(language) ? language : null;
    try {
      final [address, around] = await Future.wait([
        finder.around(at, radiusKm: addressKm, language: named, limit: 1),
        finder.around(
          at,
          radiusKm: nearbyKm,
          tags: _placesToGo,
          language: named,
          limit: _askedAround,
        ),
      ]);
      return Nearby(
        spot: placesOf(address).firstOrNull,
        places: neighboursOf(around).take(limit).toList(),
      );
    } on PhotonFailed {
      throw SearchRefused(reason: 'unreachable');
    }
  }

  static bool _onEarth(PlacePoint point) =>
      point.lat.isFinite &&
      point.lon.isFinite &&
      point.lat.abs() <= 90 &&
      point.lon.abs() <= 180;

  /// Counts a search of [person]'s, refusing it beyond [perMinute] in the
  /// last minute.
  void _count(UuidValue person) {
    final now = clock.now();
    final asked = _asked.putIfAbsent(person, Queue.new);
    while (asked.isNotEmpty &&
        now.difference(asked.first) >= const Duration(minutes: 1)) {
      asked.removeFirst();
    }
    if (asked.length >= perMinute) {
      throw SearchRefused(reason: 'tooOften');
    }
    asked.addLast(now);
    // Those who searched nothing for a minute are forgotten.
    _asked.removeWhere(
      (_, times) =>
          times.isEmpty ||
          now.difference(times.last) >= const Duration(minutes: 1),
    );
  }
}
