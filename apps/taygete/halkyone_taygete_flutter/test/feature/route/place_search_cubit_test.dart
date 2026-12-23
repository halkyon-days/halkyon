import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/bloc/place_search_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/place_search_gateway.dart';
import 'package:latlong2/latlong.dart';

import '../../support/fake_place_search_gateway.dart';

/// The planner's search (ADR 0030, D50): asked once typing pauses, nearest
/// the map first, in the app's language; a later query's answer the one
/// that counts.
void main() {
  const feld = FoundPlace(
    name: 'Tempelhofer Feld',
    detail: 'Berlin, Germany',
    kind: 'other',
    point: LatLng(52.47, 13.4),
  );
  const centre = LatLng(52.5, 13.4);
  const pause = Duration(milliseconds: 20);

  Future<void> paused() => Future<void>.delayed(pause * 3);

  test('asks once typing pauses, with the map centre and the language, '
      'and lists what it found', () async {
    final search = FakePlaceSearchGateway(found: const [feld]);
    final cubit = PlaceSearchCubit(search, pause: pause);
    addTearDown(cubit.close);
    await cubit.open();
    expect(cubit.state.offered, isTrue);

    cubit
      ..typed('Tem', near: centre, language: 'de')
      ..typed('Tempel', near: centre, language: 'de');
    expect(cubit.state.searching, isTrue);
    await paused();

    expect(search.asked, hasLength(1));
    expect(search.asked.single.query, 'Tempel');
    expect(search.asked.single.near, centre);
    expect(search.asked.single.language, 'de');
    expect(cubit.state.places, const [feld]);
    expect(cubit.state.searching, isFalse);
  });

  test('asks nothing for fewer than two characters, and clears', () async {
    final search = FakePlaceSearchGateway(found: const [feld]);
    final cubit = PlaceSearchCubit(search, pause: pause);
    addTearDown(cubit.close);
    cubit.typed('Tempel');
    await paused();
    expect(cubit.state.places, isNotEmpty);

    cubit.typed(' T ');
    await paused();
    expect(search.asked, hasLength(1));
    expect(cubit.state.query, isEmpty);
    expect(cubit.state.places, isEmpty);
  });

  test("an answer to a query cleared since doesn't come back", () async {
    final answer = Completer<void>();
    final search = _HeldSearch(answer.future);
    final cubit = PlaceSearchCubit(search, pause: pause);
    addTearDown(cubit.close);
    cubit.typed('Tempel');
    await paused();
    cubit.clear();
    answer.complete();
    await paused();

    expect(cubit.state.places, isEmpty);
    expect(cubit.state.query, isEmpty);
  });

  test('says why where the instance refused', () async {
    final search = FakePlaceSearchGateway(refusal: SearchRefusal.tooOften);
    final cubit = PlaceSearchCubit(search, pause: pause);
    addTearDown(cubit.close);
    cubit.typed('Berlin');
    await paused();

    expect(cubit.state.refusal, SearchRefusal.tooOften);
    expect(cubit.state.places, isEmpty);
  });

  test("where the instance doesn't search, it says so", () async {
    final cubit = PlaceSearchCubit(
      FakePlaceSearchGateway(isOffered: false),
      pause: pause,
    );
    addTearDown(cubit.close);
    await cubit.open();
    expect(cubit.state.offered, isFalse);
  });
}

/// Answers once [_answer] completes.
class _HeldSearch(final Future<void> _answer) implements PlaceSearchGateway {
  @override
  Future<bool> offered() async => true;

  @override
  Future<List<FoundPlace>> places(
    String query, {
    LatLng? near,
    String? language,
  }) async {
    await _answer;
    return const [
      FoundPlace(name: 'Late', kind: 'other', point: LatLng(0, 0)),
    ];
  }
}
