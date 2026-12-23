import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_access.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/place_search_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/widget/map_tiles.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/widget/place_search_screen.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/pane_widths.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/side_pane.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The key of the bar opening the picker's search.
const locationSearchBarKey = ValueKey('location-search-bar');

/// The key of the bar above the sheet pulled all the way up.
const locationSheetBarKey = ValueKey('location-sheet-bar');

/// The key of the compass.
const locationNorthKey = ValueKey('location-north');

/// The key of the picker's map.
const locationMapKey = ValueKey('location-map');

/// The key of the picker's button adding the place chosen.
const locationAddKey = ValueKey('location-add');

/// The key of the pin in the map's middle.
const locationPinKey = ValueKey('location-pin');

/// The key of the map's credit.
const locationAttributionKey = ValueKey('location-attribution');

/// The places of the person's tasks, the latest tasks' first.
List<TaskLocation> recentsOf(MyrmexState state) => recentLocations(
  state.tasks.reversed.expand((task) => task.content.locations),
);

/// Asks where (ADR 0033, D32): people know a city or district and a name, not
/// an address, so a search of those ([query] to start with), its places as a
/// list that tells two EDEKAs apart and as pins on the map, or the spot under
/// the pin in the map's middle, which stays there as the map moves beneath
/// it, named by what is near, with the places around it to choose from; with
/// what it reminds of. The place chosen, if any.
///
/// On a phone the map keeps its size whatever is found: a sheet of fixed
/// height below it, pulled up over it for the whole list; beside the map in
/// a wider window.
Future<TaskLocation?> showLocationPicker(
  BuildContext context, {
  String? query,
}) {
  final dependencies = MyrmexDependencies.of(context);
  final recents = recentsOf(context.read<MyrmexCubit>().state);
  final myrmex = PersonScope.of<MyrmexPerson>(context);
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (context) => LocationPicker(
        places: dependencies.places,
        mapTiles: dependencies.mapTiles,
        widths: myrmex.paneWidths,
        access: myrmex.locationAccess,
        position: myrmex.locationReminders.lastKnown,
        recents: recents,
        query: query,
      ),
    ),
  );
}

/// The location picker's screen.
class const LocationPicker({
  required final PlaceSearchGateway? places,
  required final MapTiles? mapTiles,
  required final PaneWidths widths,
  required final LocationReminderAccess access,
  required final Future<LatLon?> Function() position,
  required final List<TaskLocation> recents,
  final String? query,
  super.key,
}) extends StatefulWidget {
  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState() extends State<LocationPicker> {
  /// All of Germany until the phone's position says better.
  static const _start = LatLng(51.2, 10.4);

  /// Below this the pin stands for no spot: that far out it would be a
  /// region, and nothing is asked of the instance.
  static const _closeEnough = 13.0;

  /// How long after the map stopped what is around the pin is asked, so
  /// that looking around the map asks once. The public Photon throttles (it
  /// answered 503 to a person moving a map about), and an instance's counts
  /// each of these among a person's searches.
  static const _askAfter = Duration(milliseconds: 800);

  /// How long after the last move the pin comes down.
  static const _landAfter = Duration(milliseconds: 450);

  /// The pin stands on the same spot within this many metres.
  static const _sameSpot = 25.0;

  /// Or this many pixels, further out.
  static const _sameSpotPixels = 12.0;

  /// The Earth's circumference at the equator, in metres.
  static const _earthAround = 40075016.686;

  /// How many answers are kept while the picker is open.
  static const _answersKept = 16;

  /// How long an answer may take: after this the next question may go.
  static const _askedLongEnough = Duration(seconds: 10);

  /// How long nothing is asked after a failure, unless the person asks.
  static const _pauseAfterFailure = Duration(seconds: 30);

  /// How far two fingers turn, in degrees, before the map turns with them.
  static const _turnFrom = 15.0;

  /// The zoom a place is shown at, at least.
  static const _placeZoom = 15.0;

  /// The share of the screen the sheet has unless pulled up, whatever is in
  /// it: the map beside it never changes size.
  static const _sheetShare = 0.42;

  /// How wide the pane beside the map is until it is dragged.
  static const _paneWidth = 380.0;

  /// Keeps the map, and where it is, as the phone turns and a sheet becomes
  /// a pane.
  final _mapHolder = GlobalKey();

  final _sheet = DraggableScrollableController();

  /// Whether the sheet is pulled up.
  var _pulledUp = false;

  /// The map's turn, in radians.
  final _turn = ValueNotifier<double>(0);

  /// The search the map shows the places of.
  String? _query;
  final _name = TextEditingController();
  final _map = MapController();
  var _mapReady = false;
  Timer? _moved;

  /// Whether the map is moving, the pin lifted off it.
  var _moving = false;

  /// The spot under the pin, whose answer is what shows.
  LatLon? _spot;

  /// The spot to ask about next, once nothing moves and nothing is asked.
  LatLon? _wanted;
  Timer? _asking;
  var _lookingUp = false;

  /// Runs while nothing is asked, after a failure.
  Timer? _paused;

  /// What was answered of late, the latest first.
  final _answers = <({LatLon at, PlacesAround found})>[];

  /// Whether the latest look around failed, rather than found nothing.
  var _lookupFailed = false;
  List<TaskLocation> _around = const [];

  /// Whether the person typed a name, which no address then replaces.
  var _renamed = false;

  var _offered = true;
  List<TaskLocation>? _results;
  LatLon? _position;
  TaskLocation? _picked;
  var _byHand = false;
  var _trigger = LocationTrigger.none;

  @override
  void initState() {
    super.initState();
    unawaited(_askOffered());
    _sheet.addListener(_sheetMoved);
    unawaited(_locate());
    if (widget.query?.trim().isNotEmpty ?? false) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(_openSearch(widget.query)),
      );
    }
  }

  @override
  void dispose() {
    _moved?.cancel();
    _asking?.cancel();
    _paused?.cancel();
    _sheet.dispose();
    _turn.dispose();
    _name.dispose();
    _map.dispose();
    super.dispose();
  }

  /// Centres the map on the phone where its last position may be read.
  Future<void> _locate() async {
    final at = await widget.position();
    if (!mounted || at == null) {
      return;
    }
    setState(() => _position = at);
    if (_mapReady && _results == null && _picked == null) {
      _map.move(LatLng(at.lat, at.lon), 14);
      _settled();
    }
  }

  Future<void> _locateAsked() async {
    if (!await widget.access.position()) {
      return;
    }
    final at = await widget.position();
    if (mounted && at != null) {
      setState(() => _position = at);
      _map.move(LatLng(at.lat, at.lon), max(_map.camera.zoom, _placeZoom));
      _settled();
    }
  }

  /// Where a search looks first: where the map shows, else the phone.
  LatLon? get _near {
    if (_mapReady) {
      final centre = _map.camera.center;
      return (lat: centre.latitude, lon: centre.longitude);
    }
    return _position;
  }

  /// Asks once whether there is a search, as the instance may have none.
  Future<void> _askOffered() async {
    final offered = await widget.places?.offered() ?? false;
    if (mounted && !offered) {
      setState(() => _offered = false);
    }
  }

  /// The search's screen, [query] to start with; the place chosen there,
  /// the others as pins on the map to compare it with.
  Future<void> _openSearch(String? query) async {
    final places = widget.places;
    if (places == null) {
      return;
    }
    final searched = await Navigator.of(context).push<PlaceSearched>(
      MaterialPageRoute(
        builder: (context) => PlaceSearchScreen(
          places: places,
          near: _near,
          from: _position ?? _near,
          recents: widget.recents,
          query: query,
        ),
      ),
    );
    if (mounted && searched != null) {
      setState(() {
        _results = searched.found;
        _query = searched.query;
      });
      _pick(searched.picked);
    }
  }

  void _clearSearch() => setState(() {
    _results = null;
    _query = null;
  });

  void _sheetMoved() {
    final up = _sheet.size > _middleOfSheet;
    if (up != _pulledUp) {
      setState(() => _pulledUp = up);
    }
  }

  /// Where the sheet is nearer pulled up than not.
  double get _middleOfSheet => (_sheetShare + _fullSheet) / 2;

  /// The sheet's share of the screen pulled up, under its bar.
  double get _fullSheet {
    final height = MediaQuery.sizeOf(context).height;
    return (height - _sheetBarHeight) / height;
  }

  double get _sheetBarHeight =>
      kToolbarHeight + MediaQuery.paddingOf(context).top;

  void _lowerSheet() {
    if (_sheet.isAttached) {
      _sheet.animateTo(
        _sheetShare,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  /// Fits the map around [places].
  void _show(List<TaskLocation> places) {
    if (!_mapReady || places.isEmpty) {
      return;
    }
    if (places case [final only]) {
      _map.move(LatLng(only.lat, only.lon), 16);
      return;
    }
    _map.fitCamera(
      CameraFit.coordinates(
        coordinates: [for (final at in places) LatLng(at.lat, at.lon)],
        padding: const EdgeInsets.all(48),
        maxZoom: 16,
      ),
    );
  }

  void _pick(TaskLocation place) {
    _unfocus();
    _lowerSheet();
    _moved?.cancel();
    _asking?.cancel();
    _wanted = null;
    _spot = null;
    setState(() {
      _picked = place;
      _byHand = false;
      _moving = false;
    });
    if (_mapReady) {
      _map.move(
        LatLng(place.lat, place.lon),
        max(_map.camera.zoom, _placeZoom),
      );
    }
  }

  /// The person moves the map: the pin lifts, and comes down a moment after
  /// the last move, a fling's too.
  void _gesture() {
    _unfocus();
    _moved?.cancel();
    _asking?.cancel();
    _wanted = null;
    _moved = Timer(
      _landAfter,
      () => _settled(wait: _askAfter - _landAfter),
    );
    if (!_moving) {
      setState(() => _moving = true);
    }
  }

  /// A tap moves the spot there, for those who'd rather point at it.
  void _tapped(LatLng point) {
    _unfocus();
    _map.move(point, _map.camera.zoom);
    _settled();
  }

  void _unfocus() => FocusManager.instance.primaryFocus?.unfocus();

  /// The spot under the pin, which the map stopped at, its name editable,
  /// named by what is near and with the places around it, if anything: by
  /// what is known of the spot, else asked after [wait], so that a map still
  /// moving asks nothing.
  void _settled({Duration wait = _askAfter}) {
    _moved?.cancel();
    _asking?.cancel();
    _wanted = null;
    if (!mounted || !_mapReady) {
      return;
    }
    if (_map.camera.zoom < _closeEnough) {
      setState(() {
        _moving = false;
        _picked = null;
        _spot = null;
        _around = const [];
        _lookupFailed = false;
      });
      return;
    }
    final l10n = AppLocalizations.of(context);
    final centre = _map.camera.center;
    final spot = (lat: centre.latitude, lon: centre.longitude);
    final pin = TaskLocation(
      name: l10n.locationPin,
      lat: spot.lat,
      lon: spot.lon,
    );
    if (!_renamed) {
      _name.text = pin.name;
    }
    setState(() {
      _moving = false;
      _picked = pin;
      _byHand = true;
      _spot = spot;
    });
    if (_known(spot) case final known?) {
      _showAround(known, spot);
      return;
    }
    if (widget.places != null && _offered) {
      _wanted = spot;
      _asking = Timer(wait, () => unawaited(_ask()));
    }
  }

  /// What was answered for a spot so near [spot] that it says the same: how
  /// near depends on how far out the map is, a pixel being more of the
  /// ground there.
  PlacesAround? _known(LatLon spot) {
    final camera = _map.camera;
    final metresPerPixel =
        _earthAround * cos(spot.lat * pi / 180) / (256 * pow(2, camera.zoom));
    final near = max(_sameSpot, _sameSpotPixels * metresPerPixel);
    for (final (:at, :found) in _answers) {
      final apart = const Distance().as(
        LengthUnit.Meter,
        LatLng(at.lat, at.lon),
        LatLng(spot.lat, spot.lon),
      );
      if (apart <= near) {
        return found;
      }
    }
    return null;
  }

  /// Asks what is around the spot wanted; one question at a time, as answers
  /// take a while and the map moves on: when it is answered, the latest spot
  /// wanted is next. Asks nothing during the pause after a failure.
  Future<void> _ask() async {
    final places = widget.places;
    final spot = _wanted;
    if (places == null || spot == null || _lookingUp || _paused != null) {
      return;
    }
    _wanted = null;
    _lookingUp = true;
    final language = Localizations.localeOf(context).languageCode;
    PlacesAround? found;
    try {
      found = await places
          .around(spot, language: language)
          .timeout(_askedLongEnough);
    } on Object catch (error) {
      debugPrint('Nothing looked up around the pin: ${error.runtimeType}');
    }
    _lookingUp = false;
    if (!mounted) {
      return;
    }
    if (found == null) {
      _paused = Timer(_pauseAfterFailure, () => _paused = null);
      setState(() {
        _lookupFailed = true;
        if (spot == _spot) {
          _around = const [];
        }
      });
      return;
    }
    _answers.insert(0, (at: spot, found: found));
    if (_answers.length > _answersKept) {
      _answers.removeLast();
    }
    if (spot == _spot) {
      _showAround(found, spot);
    }
    await _ask();
  }

  /// [found] as what is around [spot], where the pin stands.
  void _showAround(PlacesAround found, LatLon spot) {
    final named = found.spot;
    if (named != null && !_renamed) {
      _name.text = named.name;
    }
    setState(() {
      _around = found.places;
      _lookupFailed = false;
      if (named != null) {
        _picked = TaskLocation(
          name: named.name,
          lat: spot.lat,
          lon: spot.lon,
          address: named.address,
        );
      }
    });
  }

  /// The person asks again, whatever the pause says.
  void _tryAgain() {
    _paused?.cancel();
    _paused = null;
    _wanted = _spot;
    unawaited(_ask());
  }

  /// The place as chosen, the person told first why a reminder needs the
  /// position at all times, and asked (D32).
  Future<void> _add() async {
    final picked = _picked;
    if (picked == null) {
      return;
    }
    final named = _name.text.trim();
    final place = TaskLocation(
      name: _byHand && named.isNotEmpty ? named : picked.name,
      lat: picked.lat,
      lon: picked.lon,
      address: picked.address,
      osmType: picked.osmType,
      osmId: picked.osmId,
      trigger: _trigger,
    );
    if (_trigger != LocationTrigger.none) {
      await _askAccess();
    }
    if (mounted) {
      Navigator.of(context).pop(place);
    }
  }

  Future<void> _askAccess() async {
    await askLocationAccess(context, widget.access);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    // The keyboard rises over the map, which keeps its size.
    resizeToAvoidBottomInset: false,
    body: context.windowSize.isAtLeastMedium
        ? SidePane(
            kind: SidePaneKind.location,
            widths: widget.widths,
            fallback: _paneWidth,
            main: _mapView(context),
            pane: SafeArea(
              left: false,
              child: ListView(children: _details(context)),
            ),
          )
        : _withSheet(context),
  );

  /// The map with the sheet below it, pulled up over it for the whole list,
  /// the map dimming behind it and a bar coming in above it (Threema's).
  Widget _withSheet(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final media = MediaQuery.of(context);
    double share() => switch (_sheet.isAttached) {
      true => ((_sheet.size - _sheetShare) / (_fullSheet - _sheetShare)).clamp(
        0.0,
        1.0,
      ),
      false => 0,
    };
    return PopScope(
      canPop: !_pulledUp,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) {
          _lowerSheet();
        }
      },
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: media.size.height * (1 - _sheetShare),
            child: _mapView(context),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: ListenableBuilder(
                listenable: _sheet,
                builder: (context, _) => ColoredBox(
                  color: scheme.scrim.withValues(alpha: share() * 0.6),
                ),
              ),
            ),
          ),
          Positioned.fill(
            bottom: media.viewInsets.bottom,
            child: DraggableScrollableSheet(
              controller: _sheet,
              initialChildSize: _sheetShare,
              minChildSize: _sheetShare,
              maxChildSize: _fullSheet,
              snap: true,
              builder: (context, scroll) => Material(
                color: scheme.surfaceContainerLow,
                elevation: 3,
                child: ListView(
                  controller: scroll,
                  // A short list is pulled up as a long one is.
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(bottom: media.padding.bottom),
                  children: [
                    Center(
                      child: Container(
                        width: 32,
                        height: 4,
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    ..._details(context),
                  ],
                ),
              ),
            ),
          ),
          if (_pulledUp)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _sheetBar(context),
            ),
        ],
      ),
    );
  }

  /// The bar above the sheet pulled up: lowering it, and the search.
  Widget _sheetBar(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppBar(
      key: locationSheetBarKey,
      leading: BackButton(onPressed: _lowerSheet),
      title: Text(l10n.locationAdd),
      actions: [
        if (widget.places != null && _offered)
          IconButton(
            tooltip: l10n.locationSearchAny,
            icon: const Icon(LucideIcons.search),
            onPressed: () => unawaited(_openSearch(_query)),
          ),
      ],
    );
  }

  /// What the sheet or the pane says: what was chosen, then the list.
  List<Widget> _details(BuildContext context) => [
    switch (_picked) {
      final picked? => _chosen(context, picked),
      null => Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          AppLocalizations.of(context).locationPickHint,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    },
    ..._list(context),
  ];

  /// The bar floating over the map: closing, and the way to the search.
  Widget _bar(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final search = widget.places != null && _offered;
    final query = _query;
    return Material(
      elevation: 3,
      color: scheme.surfaceContainerHigh,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          IconButton(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            icon: const Icon(LucideIcons.x),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: search
                ? InkWell(
                    key: locationSearchBarKey,
                    onTap: () => unawaited(_openSearch(query)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        query ?? l10n.locationSearchHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: query == null
                              ? scheme.onSurfaceVariant
                              : scheme.onSurface,
                        ),
                      ),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      l10n.locationSearchUnavailable,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
          ),
          if (query != null)
            IconButton(
              tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
              icon: const Icon(LucideIcons.circleX),
              onPressed: _clearSearch,
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }

  /// The compass, its needle at north, turning the map back to it.
  Widget _compass(BuildContext context) => SizedBox.square(
    dimension: 40,
    child: IconButton.filledTonal(
      key: locationNorthKey,
      padding: EdgeInsets.zero,
      tooltip: AppLocalizations.of(context).locationNorth,
      icon: ValueListenableBuilder(
        valueListenable: _turn,
        builder: (context, turn, needle) =>
            Transform.rotate(angle: turn, child: needle),
        child: const Icon(LucideIcons.navigation2, size: 20),
      ),
      onPressed: () {
        if (_mapReady) {
          _map.rotate(0);
        }
      },
    ),
  );

  Widget _mapView(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final tiles = widget.mapTiles;
    final position = _position;
    final picked = _picked;
    return Stack(
      key: _mapHolder,
      fit: StackFit.expand,
      children: [
        FlutterMap(
          key: locationMapKey,
          mapController: _map,
          options: MapOptions(
            initialCenter: switch (position) {
              (:final lat, :final lon) => LatLng(lat, lon),
              null => _start,
            },
            initialZoom: position == null ? 5.5 : 14,
            maxZoom: mapMaxZoom,
            // Without the race every pinch turns the map as well: whichever
            // of zooming and turning shows first is what the fingers do,
            // though a turn begun on purpose may zoom too, as Google Maps'.
            interactionOptions: const InteractionOptions(
              enableMultiFingerGestureRace: true,
              rotationThreshold: _turnFrom,
              // flutter_map's 0.5 held a pinch back until it had come that
              // far, which felt like lag.
              pinchZoomThreshold: 0.15,
              rotationWinGestures: MultiFingerGesture.all,
            ),
            backgroundColor: scheme.surfaceContainer,
            onMapReady: () {
              _mapReady = true;
              if (_results case final results?) {
                _show(results);
              } else if (_position case (:final lat, :final lon)) {
                _map.move(LatLng(lat, lon), 14);
                _settled();
              }
            },
            // A turn isn't a change of position to flutter_map.
            onMapEvent: (event) => _turn.value = event.camera.rotationRad,
            onPositionChanged: (_, hasGesture) {
              if (hasGesture) {
                _gesture();
              }
            },
            onTap: (_, point) => _tapped(point),
          ),
          children: [
            ?tiles?.call(),
            MarkerLayer(
              markers: [
                if (position case (:final lat, :final lon))
                  Marker(
                    point: LatLng(lat, lon),
                    width: 16,
                    height: 16,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.surface, width: 2),
                      ),
                    ),
                  ),
                for (final place in _results ?? const <TaskLocation>[])
                  if (place.key != picked?.key) _pin(context, place),
              ],
            ),
          ],
        ),
        if (_results == null || picked != null) _centrePin(context),
        Positioned(
          top: 8,
          left: 12,
          right: 12,
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 8,
              children: [_bar(context), _compass(context)],
            ),
          ),
        ),
        Positioned(
          right: 12,
          bottom: tiles == null ? 12 : 28,
          child: Column(
            spacing: 8,
            children: [
              IconButton.filledTonal(
                tooltip: l10n.locationZoomIn,
                icon: const Icon(LucideIcons.plus),
                onPressed: () => _zoom(1),
              ),
              IconButton.filledTonal(
                tooltip: l10n.locationZoomOut,
                icon: const Icon(LucideIcons.minus),
                onPressed: () => _zoom(-1),
              ),
              IconButton.filled(
                style: filledIconButtonStyle(context),
                tooltip: l10n.locationMine,
                icon: const Icon(LucideIcons.locateFixed),
                onPressed: () => unawaited(_locateAsked()),
              ),
            ],
          ),
        ),
        if (tiles != null)
          Positioned(
            left: 0,
            bottom: 0,
            right: 0,
            child: ColoredBox(
              color: scheme.surface.withValues(alpha: 0.8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                child: Text(
                  mapAttribution,
                  key: locationAttributionKey,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: scheme.onSurface),
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _zoom(int by) {
    if (_mapReady) {
      _map.move(_map.camera.center, _map.camera.zoom + by);
      _settled();
    }
  }

  /// The pin in the map's middle, its point on the spot, lifting off it
  /// while the map moves, with a shadow of where it will land.
  Widget _centrePin(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const size = 44.0;
    const lift = 20.0;
    const shadow = 4.0;
    return IgnorePointer(
      child: Center(
        child: Transform.translate(
          // The foot of the box, where the shadow lies, on the map's middle.
          offset: const Offset(0, shadow / 2 - (size + lift) / 2),
          child: SizedBox(
            key: locationPinKey,
            width: size,
            height: size + lift,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Container(
                  width: 10,
                  height: shadow,
                  decoration: BoxDecoration(
                    color: scheme.shadow.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                AnimatedPadding(
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOut,
                  padding: EdgeInsets.only(bottom: _moving ? lift : 0),
                  child: Icon(
                    LucideIcons.mapPin,
                    size: size,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Marker _pin(
    BuildContext context,
    TaskLocation place, {
    bool chosen = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Marker(
      point: LatLng(place.lat, place.lon),
      width: 44,
      height: 44,
      alignment: Alignment.topCenter,
      child: Semantics(
        button: true,
        label: place.name,
        child: GestureDetector(
          onTap: () => _pick(place),
          child: Icon(
            LucideIcons.mapPin,
            size: chosen ? 40 : 30,
            color: chosen ? scheme.primary : scheme.tertiary,
          ),
        ),
      ),
    );
  }

  /// What the search found, else what is around the pin, else the recent
  /// places.
  List<Widget> _list(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final results = _results;
    final nearby = results == null && _around.isNotEmpty;
    final places = results ?? (nearby ? _around : widget.recents);
    return [
      if (results == null && _lookupFailed)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.locationNearbyFailed,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              TextButton(
                onPressed: _tryAgain,
                child: Text(l10n.locationTryAgain),
              ),
            ],
          ),
        ),
      if (results == null && places.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            nearby ? l10n.locationNearby : l10n.locationRecent,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      for (final place in places)
        ListTile(
          dense: true,
          selected: place.key == _picked?.key,
          leading: const Icon(LucideIcons.mapPin),
          title: Text(place.name),
          subtitle: place.address.isEmpty ? null : Text(place.address),
          onTap: () => _pick(place),
        ),
    ];
  }

  /// The place chosen, what it reminds of, and adding it.
  Widget _chosen(BuildContext context, TaskLocation picked) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (_byHand)
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.locationName),
              onChanged: (_) => _renamed = true,
            )
          else
            Text(
              picked.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          if (picked.address.isNotEmpty) Text(picked.address),
          if (widget.access.available)
            SegmentedButton<LocationTrigger>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: LocationTrigger.none,
                  label: Text(l10n.locationRemindNone),
                ),
                ButtonSegment(
                  value: LocationTrigger.arrive,
                  label: Text(l10n.locationRemindArrive),
                ),
                ButtonSegment(
                  value: LocationTrigger.leave,
                  label: Text(l10n.locationRemindLeave),
                ),
              ],
              selected: {_trigger},
              onSelectionChanged: (chosen) =>
                  setState(() => _trigger = chosen.single),
            ),
          FilledButton(
            key: locationAddKey,
            onPressed: () => unawaited(_add()),
            child: Text(l10n.locationAdd),
          ),
        ],
      ),
    );
  }
}

/// Tells the person why a reminder at a place needs their position at all
/// times, then asks, as Android has it (D32); nothing where the device may
/// already, or can't.
Future<void> askLocationAccess(
  BuildContext context,
  LocationReminderAccess access,
) async {
  if (!access.available || await access.allowed()) {
    return;
  }
  if (!context.mounted) {
    return;
  }
  final l10n = AppLocalizations.of(context);
  final go = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.locationAccessTitle),
      content: Text(l10n.locationAccessHint),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.locationAccessGo),
        ),
      ],
    ),
  );
  if (go ?? false) {
    await access.turnOn();
  }
}

/// A task's places in quick add: each with a way to remove it, and adding
/// more. The list as it then stands.
Future<List<TaskLocation>?> editLocations(
  BuildContext context,
  List<TaskLocation> locations,
) {
  final l10n = AppLocalizations.of(context);
  var kept = locations;
  return showDialog<List<TaskLocation>>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (dialog, setState) => AlertDialog(
        title: Text(l10n.locationWhere),
        contentPadding: const EdgeInsets.only(top: 12, bottom: 8),
        content: SizedBox(
          width: 400,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final place in kept)
                ListTile(
                  leading: const Icon(LucideIcons.mapPin),
                  title: Text(place.name),
                  subtitle: place.address.isEmpty ? null : Text(place.address),
                  trailing: IconButton(
                    tooltip: l10n.locationRemove,
                    icon: const Icon(LucideIcons.x),
                    onPressed: () => setState(
                      () => kept = [
                        for (final other in kept)
                          if (other != place) other,
                      ],
                    ),
                  ),
                ),
              ListTile(
                leading: const Icon(LucideIcons.plus),
                title: Text(l10n.locationAdd),
                onTap: () async {
                  final added = await showLocationPicker(context);
                  if (added != null) {
                    setState(() => kept = withLocation(kept, added));
                  }
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(kept),
            child: Text(MaterialLocalizations.of(dialog).okButtonLabel),
          ),
        ],
      ),
    ),
  );
}
