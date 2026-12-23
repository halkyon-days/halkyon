import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/map_groups.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/atlas.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/geo_map.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What tapping a country with a map of its own (Japan: its prefectures)
/// does.
enum CountryTaps() {
  /// Picks the country, and once it or a region within it is picked, a
  /// chip opens its map: while writing a question, which may be about
  /// either.
  pickOrOpen,

  /// Picks the country: a question about the country.
  pick,

  /// Opens its map: a question about a region within it.
  open,
}

/// The bundled maps as one, for picking a region in layers: on the whole
/// world one taps a group (a continent or a part of one) or its chip, and
/// the map flies there; there one taps the country. Japan holds a map of
/// its own, its prefectures, in groups too (Kantō, Kansai …), which opens
/// from Japan as [countryTaps] says. Back goes up a layer. So a region one
/// can hardly hit on a phone is picked where it is large enough: Cyprus in
/// Europe rather than on the world, Tokyo in Kantō. A country's own map is
/// offered only once the country is picked, so the prefectures don't stand
/// beside East Asia's other countries as if they were one.
///
/// Even there some are too small to hit (Liechtenstein, Malta, the
/// Caribbean's islands): they get a ring, which picks them. A tap picks the
/// ring it is on, the nearest of several; else the region it is in; else,
/// in the sea, the nearest ring within 24 dp (half the 48 dp Material makes
/// the least a finger is sure to hit) or outline within 8 dp. Where rings
/// crowd, one zooms in, on any layer: pinching, or scrolling with Ctrl (⌘
/// on a Mac) held, as maps on web pages do, so plain scrolling still scrolls
/// the page; scrolling without it says so, unless [wheelZooms]. Drags pan. In a page that
/// scrolls, the map is 4:3 but never taller than
/// [RegionMapState.screenShare] of the screen, so all of it shows while
/// zooming.
///
/// The [selected] region is filled in the primary colour; once checked,
/// the [right] region green and a [wrong] one red. The map opens on the
/// deepest layer showing them and the regions [around] it (the map
/// questions studied: on Japan when they are all prefectures), and once
/// checked flies to a layer showing the right and the wrong region, unless
/// it shows them already.
class const RegionMap({
  /// The maps.
  required final Atlas atlas,

  /// Called with the code of the region picked; null makes it read-only
  /// (one can still look at the layers).
  final ValueChanged<String>? onRegionTapped,

  /// What a tap on a country with a map of its own does.
  final CountryTaps countryTaps = CountryTaps.pickOrOpen,

  /// The regions the map opens around, at the deepest layer showing them
  /// all.
  final Set<String> around = const {},

  /// The region picked.
  final String? selected,

  /// The region that was right to pick, once checked.
  final String? right,

  /// The region picked wrongly, once checked.
  final String? wrong,

  /// Whether the mouse's wheel zooms without Ctrl (or ⌘): where nothing
  /// around the map scrolls.
  final bool wheelZooms = false,

  /// Whether a country's own map offers a chip for each of its parts
  /// (Japan's Kantō, Kansai …), as while writing a question (decided
  /// 2026-10-14). While answering one they would give it away: a part may
  /// be the answer itself (Hokkaidō, Okinawa), or name where it lies. The
  /// world's continents keep theirs, as shortcuts no question asks for.
  final bool namesCountryParts = true,
  super.key,
}) extends StatefulWidget {
  @override
  State<RegionMap> createState() => RegionMapState();
}

/// The state of a [RegionMap]: the layer shown and how far it is zoomed.
class RegionMapState()
    extends State<RegionMap>
    with SingleTickerProviderStateMixin {
  /// How far a region's ring reaches: half the 48 dp touch target.
  static const _markerReach = 24.0;

  /// How near its outline a tap in the sea still means a region.
  static const _slop = 8.0;

  /// How far a layer zooms in at most, from showing it whole.
  static const _maxZoom = 24.0;

  /// How long the note that Ctrl zooms shows.
  static const _zoomNoteTime = Duration(milliseconds: 1500);

  /// How much of the screen's height the map takes at most in a page that
  /// scrolls.
  static const screenShare = 0.6;

  /// The maps' outlines as paths, each made once.
  final _geometries = <GeoMap, _MapGeometry>{};

  /// The layer shown.
  late MapLevel _level = _firstLevel();

  /// What is shown, once the box is known, and the box.
  _View? _view;
  Size? _size;

  /// A flight from one view to another.
  late final _flight = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
  )..addListener(_fly);
  _View? _from;
  _View? _to;

  /// Where a pinch started: the view, and the point between the fingers.
  _View? _pinchView;
  Offset? _pinchFocus;

  /// Whether the note that Ctrl zooms shows, and until when.
  var _zoomNote = false;
  Timer? _zoomNoteTimer;

  @override
  void didUpdateWidget(RegionMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.atlas != widget.atlas) {
      _flight.stop();
      _geometries.clear();
      _level = _firstLevel();
      _size = null;
    } else if (oldWidget.right != widget.right ||
        oldWidget.wrong != widget.wrong) {
      final shown = {?widget.right, ?widget.wrong};
      if (shown.isNotEmpty &&
          !widget.atlas.levelsShowing(shown).contains(_level)) {
        _open(widget.atlas.levelFor(shown));
      }
    }
  }

  @override
  void dispose() {
    _zoomNoteTimer?.cancel();
    _flight.dispose();
    super.dispose();
  }

  /// The deepest layer showing what is coloured and what the map is
  /// around.
  MapLevel _firstLevel() => widget.atlas.levelFor({
    ...widget.around,
    ?widget.selected,
    ?widget.right,
    ?widget.wrong,
  });

  _MapGeometry _geometryOf(GeoMap map) =>
      _geometries[map] ??= _MapGeometry(map);

  /// Whether the region picked is [country] or lies within it: only then
  /// does a chip offer the country's own map.
  bool _pickedIn(String country) => switch (widget.atlas.mapOf(
    widget.selected,
  )) {
    null => false,
    final map =>
      widget.selected == country || widget.atlas.countryOf(map) == country,
  };

  /// Whether a tap picks a region here, rather than a group.
  bool get _picksRegions => _level.group != null || _level.map.groups.isEmpty;

  /// The regions marked with a ring when too small to tap: any in a group,
  /// on a whole map only those picked there, and those coloured.
  Set<String>? get _markable => _picksRegions
      ? null
      : {
          for (final region in _level.map.regions)
            if (_pickedAtOnce(region.code)) region.code,
          ?widget.selected,
          ?widget.right,
          ?widget.wrong,
        };

  /// Whether the whole map picks [code] at once: in no group, or alone in
  /// its one.
  bool _pickedAtOnce(String code) => switch (_level.map.groupsOf(code)) {
    [] => true,
    [final group] => group.members.length == 1,
    _ => false,
  };

  GeoBox _frameOf(MapLevel level) => switch (level.group) {
    final group? => level.map.frameOf(group),
    null => level.map.bounds,
  };

  void _fly() {
    setState(
      () => _view = _View.lerp(
        _from!,
        _to!,
        Curves.easeInOutCubic.transform(_flight.value),
      ),
    );
  }

  /// Shows [target], flying there unless animations are off.
  void _goTo(_View target) {
    if (_view == null || MediaQuery.disableAnimationsOf(context)) {
      setState(() => _view = target);
      return;
    }
    _from = _view;
    _to = target;
    _flight.forward(from: 0);
  }

  /// Shows [level] whole.
  void _open(MapLevel level) {
    setState(() => _level = level);
    if (_size case final size?) {
      _goTo(_View.fit(_frameOf(level), size));
    }
  }

  /// A group chosen: its region at once when it holds only that and can be
  /// picked, else the group.
  void _choose(MapGroup group) {
    if (group.members.length == 1 && widget.onRegionTapped != null) {
      _pick(group.members.single);
    } else {
      _open((map: _level.map, group: group));
    }
  }

  /// [code] tapped: a country with a map of its own opens it where
  /// [RegionMap.countryTaps] says so; anything else is picked, and comes
  /// to the middle of the map.
  void _pick(String code) {
    if (widget.atlas.inside[code] case final inside?
        when widget.countryTaps == CountryTaps.open) {
      _open((map: inside, group: null));
    } else if (widget.onRegionTapped case final picked?) {
      _centreOn(code);
      picked(code);
    }
  }

  /// Flies to the region [code], towards the middle at the zoom shown
  /// (decided 2026-10-16), so the region picked stays in view: as far as
  /// the layer still fills the map, so a layer shown whole stays put. A
  /// region beyond the layer's frame, panned to, comes to the middle
  /// all the same (the developer's review, 16 Nov 2026: Hokkaidō picked
  /// from Tōhoku had been pulled back south into Tōhoku's frame).
  void _centreOn(String code) {
    final region = widget.atlas.region(code);
    final view = _view;
    final size = _size;
    if (region == null || view == null || size == null) {
      return;
    }
    final marker = _nearLon(region.marker);
    final target = _filling(
      view.placing(marker, size.center(Offset.zero), size),
      size,
      reaching: marker,
    );
    if ((target.lon - view.lon).abs() > 1e-9 ||
        (target.lat - view.lat).abs() > 1e-9) {
      _goTo(target);
    }
  }

  /// [view] moved as little as it takes for the layer to fill the map:
  /// where the layer is narrower than what the map shows, in its middle.
  /// With [reaching] beyond the layer's frame, the frame grows to let the
  /// map's middle reach it; one inside changes nothing.
  _View _filling(_View view, Size size, {GeoPoint? reaching}) {
    final halfWidth = size.width / 2 / (view.xScale * view.scale);
    final halfHeight = size.height / 2 / view.scale;
    final frame = _frameOf(_level);
    final (west, south, east, north) = switch (reaching) {
      (final lon, final lat)
          when lon < frame.$1 ||
              lon > frame.$3 ||
              lat < frame.$2 ||
              lat > frame.$4 =>
        unionOf([
          frame,
          (
            lon - halfWidth,
            lat - halfHeight,
            lon + halfWidth,
            lat + halfHeight,
          ),
        ]),
      _ => frame,
    };
    double within(double at, double low, double high, double half) =>
        high - low <= 2 * half
        ? (low + high) / 2
        : at.clamp(low + half, high - half);
    return _View(
      lon: within(view.lon, west, east, halfWidth),
      lat: within(view.lat, south, north, halfHeight),
      scale: view.scale,
      xScale: view.xScale,
    );
  }

  void _tapped(Offset point) {
    final view = _view;
    final size = _size;
    if (view == null || size == null || _flight.isAnimating) {
      return;
    }
    final hits = _geometryOf(_level.map).hitsAt(
      point,
      view,
      size,
      markable: _markable,
      markerReach: _markerReach,
      slop: _slop,
    );
    if (hits.isEmpty) {
      return;
    }
    final code = _meant(hits).region.code;
    if (_picksRegions || _pickedAtOnce(code)) {
      _pick(code);
      return;
    }
    // Of the region's groups, the one whose middle is nearest the tap:
    // Russia's Siberia opens East Asia, Moscow Europe.
    final at = view.toGeo(point, size);
    final groups = _level.map.groupsOf(code)
      ..sort(
        (a, b) =>
            _degreesBetween(
              _frameOf((map: _level.map, group: a)).center,
              at,
            ).compareTo(
              _degreesBetween(_frameOf((map: _level.map, group: b)).center, at),
            ),
      );
    _open((map: _level.map, group: groups.first));
  }

  /// The region a tap on [hits] means: the ring it is on, the nearest of
  /// several, as rings lie above the land; else the region it is in; else
  /// the nearest.
  static _Hit _meant(List<_Hit> hits) {
    final onRings = hits.where((hit) => hit.marked && hit.certain).toList();
    if (onRings.isNotEmpty) {
      return _nearest(onRings);
    }
    return hits.where((hit) => hit.certain).firstOrNull ?? _nearest(hits);
  }

  static _Hit _nearest(List<_Hit> hits) =>
      hits.reduce((a, b) => a.distance <= b.distance ? a : b);

  /// How far the layer shown zooms: whole, and as far as it goes.
  (double, double) _scales(Size size) {
    final least = _View.fit(_frameOf(_level), size).scale;
    return (least, least * _maxZoom);
  }

  /// [view] within [least] and [most] zoom, its middle within the layer.
  _View _clamp(_View view, double least, double most) {
    final (west, south, east, north) = _frameOf(_level);
    return _View(
      lon: view.lon.clamp(west, east),
      lat: view.lat.clamp(south, north),
      scale: view.scale.clamp(least, most),
      xScale: view.xScale,
    );
  }

  /// [view] zoomed by [factor] around [point], which stays where it is.
  void _zoomAround(_View view, Offset point, double factor) {
    final size = _size!;
    final (least, most) = _scales(size);
    final at = view.toGeo(point, size);
    setState(
      () => _view = _clamp(
        view
            .withScale((view.scale * factor).clamp(least, most))
            .placing(at, point, size),
        least,
        most,
      ),
    );
  }

  void _pinchStarted(ScaleStartDetails details) {
    _flight.stop();
    _pinchView = _view;
    _pinchFocus = details.localFocalPoint;
  }

  void _pinched(ScaleUpdateDetails details) {
    final start = _pinchView;
    final size = _size;
    if (start == null || size == null) {
      return;
    }
    final (least, most) = _scales(size);
    final at = start.toGeo(_pinchFocus!, size);
    setState(
      () => _view = _clamp(
        start
            .withScale((start.scale * details.scale).clamp(least, most))
            .placing(at, details.localFocalPoint, size),
        least,
        most,
      ),
    );
  }

  /// A mouse's wheel with Ctrl (or ⌘) held zooms around the pointer, as
  /// pinching does, and the page around doesn't scroll; without, the page
  /// scrolls and a note says how to zoom. Where nothing around scrolls
  /// ([RegionMap.wheelZooms]), the wheel alone zooms.
  void _scrolled(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || _view == null || _size == null) {
      return;
    }
    final keys = HardwareKeyboard.instance;
    if (!widget.wheelZooms && !keys.isControlPressed && !keys.isMetaPressed) {
      _noteZoomKeys();
      return;
    }
    GestureBinding.instance.pointerSignalResolver.register(event, (event) {
      _flight.stop();
      _zoomAround(
        _view!,
        event.localPosition,
        math.exp(-(event as PointerScrollEvent).scrollDelta.dy / 200),
      );
    });
  }

  void _noteZoomKeys() {
    _zoomNoteTimer?.cancel();
    _zoomNoteTimer = Timer(_zoomNoteTime, () {
      if (mounted) {
        setState(() => _zoomNote = false);
      }
    });
    if (!_zoomNote) {
      setState(() => _zoomNote = true);
    }
  }

  /// Where [point] shows on the screen now, for tests to tap it.
  @visibleForTesting
  Offset globalOffsetOf(GeoPoint point) {
    final canvas = _canvasKey.currentContext!.findRenderObject()! as RenderBox;
    return canvas.localToGlobal(_view!.toBox(_nearLon(point), _size!));
  }

  /// [point] on the turn of the earth nearest the view's middle.
  GeoPoint _nearLon(GeoPoint point) {
    final (lon, lat) = point;
    return (lon + 360.0 * ((_view!.lon - lon) / 360).round(), lat);
  }

  final _canvasKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final atlas = widget.atlas;
    final fills = {
      ?widget.selected: colors.primary,
      ?widget.wrong: colors.error,
      ?widget.right: theme.extras.success,
    };
    final world = _geometryOf(atlas.world);
    final shown = _geometryOf(_level.map);
    final country = atlas.countryOf(_level.map);
    // Around a country's map the world shows, and on any map what is
    // coloured on another: Tokyo, right, on East Asia when Seoul was picked.
    final drawn = {_level.map, atlas.world};
    final regions = [
      ...shown.regions,
      for (final code in fills.keys)
        if (atlas.mapOf(code) case final map? when !drawn.contains(map))
          ..._geometryOf(map).regions.where((shape) => shape.code == code),
    ];
    final canvas = ClipRRect(
      key: _canvasKey,
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: colors.surfaceContainerHighest,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            if (_size == null || _view == null) {
              // A new box: the layer shown whole in it.
              _flight.stop();
              _size = size;
              _view = _View.fit(_frameOf(_level), size);
            } else if (_size != size) {
              // The same box grown or shrunk (a caption below it taking a
              // line more as a region is picked): what it shows stays in
              // its middle, at the zoom it had, within what the box allows
              // (decided 2026-10-16; shown whole again, the region picked
              // jumped away).
              _flight.stop();
              _size = size;
              final (least, most) = _scales(size);
              _view = _clamp(_view!, least, most);
            }
            return Listener(
              onPointerSignal: _scrolled,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) => _tapped(details.localPosition),
                onScaleStart: _pinchStarted,
                onScaleUpdate: _pinched,
                child: Stack(
                  children: [
                    CustomPaint(
                      size: size,
                      painter: _MapPainter(
                        view: _view!,
                        land: [
                          ...world.land,
                          if (country != null) ...shown.land,
                        ],
                        context: country == null
                            ? const []
                            : [
                                for (final shape in world.regions)
                                  if (shape.code != country) shape,
                              ],
                        regions: regions,
                        landColor: colors.surface,
                        border: colors.outline,
                        markable: _markable,
                        fills: fills,
                      ),
                    ),
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 12,
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: _zoomNote ? 1 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: const _ZoomNote(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    final above = atlas.above(_level);
    final header = _Header(
      level: _level,
      chips: widget.namesCountryParts || _level.map == atlas.world,
      above: above,
      opens: [
        if (widget.countryTaps == CountryTaps.pickOrOpen &&
            _level.group != null)
          for (final MapEntry(key: country, value: map) in atlas.inside.entries)
            if (_level.group!.members.contains(country) && _pickedIn(country))
              map,
      ],
      onBack: above == null ? null : () => _open(above),
      onChoose: _choose,
      onOpen: (map) => _open((map: map, group: null)),
    );
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: constraints.hasBoundedHeight
            ? MainAxisSize.max
            : MainAxisSize.min,
        children: [
          header,
          const SizedBox(height: 8),
          if (constraints.hasBoundedHeight)
            Expanded(child: canvas)
          else
            SizedBox(
              height: math.min(
                constraints.maxWidth * 3 / 4,
                MediaQuery.sizeOf(context).height * screenShare,
              ),
              child: canvas,
            ),
        ],
      ),
    );
  }
}

/// Above the map: Back to the layer [above], if any; on a whole map a chip
/// per group, which opens it, unless without [chips]; in a group its name,
/// and a chip for each map within a country of it that one may [opens]
/// (Japan's prefectures, once Japan is picked).
class const _Header({
  required final MapLevel level,
  required final bool chips,
  required final MapLevel? above,
  required final List<GeoMap> opens,
  required final VoidCallback? onBack,
  required final ValueChanged<MapGroup> onChoose,
  required final ValueChanged<GeoMap> onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SizedBox(
      height: 40,
      child: Row(
        children: [
          if (above != null) ...[
            TextButton.icon(
              onPressed: onBack,
              icon: const Icon(LucideIcons.chevronLeft, size: 18),
              label: Text(_levelName(l10n, above!)),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: switch (level.group) {
              null when !chips => const SizedBox.shrink(),
              null => ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: level.map.groups.length,
                separatorBuilder: (context, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) => ActionChip(
                  label: Text(mapGroupName(l10n, level.map.groups[index].id)),
                  onPressed: () => onChoose(level.map.groups[index]),
                ),
              ),
              final group => CutText(
                mapGroupName(l10n, group.id),
                style: theme.textTheme.titleSmall,
                textAlign: TextAlign.end,
              ),
            },
          ),
          for (final map in opens) ...[
            const SizedBox(width: 8),
            ActionChip(
              label: Text(mapInsideName(l10n, map.id)),
              onPressed: () => onOpen(map),
            ),
          ],
        ],
      ),
    );
  }

  static String _levelName(AppLocalizations l10n, MapLevel level) =>
      switch (level.group) {
        final group? => mapGroupName(l10n, group.id),
        null => mapName(l10n, level.map.id),
      };
}

/// That scrolling with Ctrl (⌘ on a Mac) held zooms.
class const _ZoomNote() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.inverseSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            theme.platform == TargetPlatform.macOS
                ? l10n.mapZoomNoteMac
                : l10n.mapZoomNote,
            style: theme.textTheme.labelLarge?.copyWith(
              color: colors.onInverseSurface,
            ),
          ),
        ),
      ),
    );
  }
}

/// What the map shows of the earth: the point in the middle, how many
/// pixels a degree of latitude takes, and how much narrower a degree of
/// longitude is: the cosine of the latitude its group is true at, so shapes
/// keep their proportions there (equirectangular).
final class const _View({
  required final double lon,
  required final double lat,
  required final double scale,
  required final double xScale,
}) {
  /// [box] whole in [size], with a margin.
  factory fit(GeoBox box, Size size) {
    const margin = 8.0;
    final (west, south, east, north) = box;
    final xScale = math.cos((south + north) / 2 * math.pi / 180);
    return _View(
      lon: (west + east) / 2,
      lat: (south + north) / 2,
      scale: math.max(
        math.min(
          (size.width - 2 * margin) / ((east - west) * xScale),
          (size.height - 2 * margin) / (north - south),
        ),
        // A box with no room left: anything rather than nothing.
        1e-3,
      ),
      xScale: xScale,
    );
  }

  /// Between [a] and [b], zooming evenly; [b] itself at the end, as its
  /// zoom by way of logarithms isn't quite.
  factory lerp(_View a, _View b, double t) => t >= 1
      ? b
      : _View(
          lon: lerpDouble(a.lon, b.lon, t)!,
          lat: lerpDouble(a.lat, b.lat, t)!,
          scale: math.exp(lerpDouble(math.log(a.scale), math.log(b.scale), t)!),
          xScale: lerpDouble(a.xScale, b.xScale, t)!,
        );

  /// This view zoomed to [scale].
  _View withScale(double scale) =>
      _View(lon: lon, lat: lat, scale: scale, xScale: xScale);

  /// This view moved so [point] shows at [at] in [size].
  _View placing(GeoPoint point, Offset at, Size size) {
    final (pointLon, pointLat) = point;
    return _View(
      lon: pointLon - (at.dx - size.width / 2) / (xScale * scale),
      lat: pointLat + (at.dy - size.height / 2) / scale,
      scale: scale,
      xScale: xScale,
    );
  }

  Offset toBox(GeoPoint point, Size size) {
    final (pointLon, pointLat) = point;
    return Offset(
      size.width / 2 + (pointLon - lon) * xScale * scale,
      size.height / 2 + (lat - pointLat) * scale,
    );
  }

  GeoPoint toGeo(Offset offset, Size size) => (
    lon + (offset.dx - size.width / 2) / (xScale * scale),
    lat - (offset.dy - size.height / 2) / scale,
  );

  /// What [size] shows, in degrees; its longitudes may run past ±180°.
  GeoBox visible(Size size) {
    final halfWidth = size.width / 2 / (xScale * scale);
    final halfHeight = size.height / 2 / scale;
    return (
      lon - halfWidth,
      lat - halfHeight,
      lon + halfWidth,
      lat + halfHeight,
    );
  }

  /// The transform from the outlines' paths (x the longitude, y the
  /// latitude's negative) to [size].
  Float64List matrix(Size size) {
    final sx = xScale * scale;
    return Float64List.fromList([
      sx, 0, 0, 0, //
      0, scale, 0, 0,
      0, 0, 1, 0,
      size.width / 2 - lon * sx, size.height / 2 + lat * scale, 0, 1,
    ]);
  }

  @override
  bool operator ==(Object other) =>
      other is _View &&
      other.lon == lon &&
      other.lat == lat &&
      other.scale == scale &&
      other.xScale == xScale;

  @override
  int get hashCode => Object.hash(lon, lat, scale, xScale);
}

/// A region near a tap: whether it is `marked` with a ring, whether the
/// tap is `certain`ly on it (in it, or on its ring), and how far the tap
/// is from it, in pixels.
typedef _Hit = ({MapRegion region, bool marked, bool certain, double distance});

/// A map's outlines as paths, made once: each polygon in degrees (x the
/// longitude, y the latitude's negative) with its box, so a view draws and
/// hit-tests only what it shows, each piece on the turn of the earth
/// nearest the view's middle.
final class _MapGeometry(final GeoMap map) {
  late final regions = [for (final region in map.regions) _RegionShape(region)];
  late final land = [for (final polygon in map.land) _PolygonShape(polygon)];

  /// The regions a tap at [point] may mean: those it is in or on the ring
  /// of, those whose ring is within [markerReach] and those whose outline
  /// is within [slop]. Only regions in [markable] (any for null) get rings.
  List<_Hit> hitsAt(
    Offset point,
    _View view,
    Size size, {
    required Set<String>? markable,
    required double markerReach,
    required double slop,
  }) {
    final at = view.toGeo(point, size);
    final hits = <_Hit>[];
    for (final shape in regions) {
      final region = shape.region;
      final inside = region.contains(at);
      if ((markable == null || markable.contains(region.code)) &&
          shape.isTiny(view, size)) {
        final distance =
            (view.toBox(shape.markerNear(view.lon), size) - point).distance;
        if (distance <= markerReach || inside) {
          hits.add((
            region: region,
            marked: true,
            certain: inside || distance <= _MapPainter.markerRadius,
            distance: distance,
          ));
        }
      } else if (inside) {
        hits.add((region: region, marked: false, certain: true, distance: 0));
      } else if (shape.distanceTo(point, view, size, slop) case final d?) {
        hits.add((region: region, marked: false, certain: false, distance: d));
      }
    }
    return hits;
  }
}

/// A region's polygons as paths, and where it is marked when small.
final class _RegionShape(final MapRegion region) {
  String get code => region.code;

  late final polygons = [
    for (final polygon in region.polygons) _PolygonShape(polygon),
  ];

  /// Its largest area, whose size says whether it is too small to tap.
  late final _largest = polygons.reduce(
    (a, b) => a.box.width * a.box.height >= b.box.width * b.box.height ? a : b,
  );

  /// Its paths together, by which turn of the earth each piece is on.
  final _paths = <int, Path>{};

  /// Whether its largest area is narrower and shorter than a fingertip's
  /// mark in [view]: too small to tap.
  bool isTiny(_View view, Size size) =>
      math.max(
        _largest.box.width * view.xScale * view.scale,
        _largest.box.height * view.scale,
      ) <
      _MapPainter.tinySide;

  /// Where it is marked, on the turn of the earth nearest [lon].
  GeoPoint markerNear(double lon) {
    final (markerLon, markerLat) = region.marker;
    return (markerLon + 360.0 * ((lon - markerLon) / 360).round(), markerLat);
  }

  /// Its outline in [visible], each piece on the turn of the earth nearest
  /// [lon]; null when none of it shows.
  Path? pathIn(GeoBox visible, double lon) {
    final turns = [for (final polygon in polygons) polygon.turnsTo(lon)];
    if (!polygons.indexed.any((e) => e.$2.shows(visible, turns[e.$1]))) {
      return null;
    }
    return _paths[Object.hashAll(turns)] ??= () {
      final path = Path()..fillType = PathFillType.evenOdd;
      for (final (index, polygon) in polygons.indexed) {
        path.addPath(polygon.path, Offset(360.0 * turns[index], 0));
      }
      return path;
    }();
  }

  /// How far [point] is from its outline in [view], when within [limit].
  double? distanceTo(Offset point, _View view, Size size, double limit) {
    double? nearest;
    for (final polygon in polygons) {
      final shift = 360.0 * polygon.turnsTo(view.lon);
      final (west, south, east, north) = polygon.box;
      final corner = view.toBox((west + shift, north), size);
      final far = view.toBox((east + shift, south), size);
      if (!Rect.fromPoints(corner, far).inflate(limit).contains(point)) {
        continue;
      }
      for (final ring in polygon.polygon) {
        var previous = view.toBox((ring.last.$1 + shift, ring.last.$2), size);
        for (final (lon, lat) in ring) {
          final next = view.toBox((lon + shift, lat), size);
          final distance = _toSegment(point, previous, next);
          if (distance <= limit && (nearest == null || distance < nearest)) {
            nearest = distance;
          }
          previous = next;
        }
      }
    }
    return nearest;
  }

  static double _toSegment(Offset point, Offset a, Offset b) {
    final ab = b - a;
    final length = ab.distanceSquared;
    if (length == 0) {
      return (point - a).distance;
    }
    final ap = point - a;
    final t = ((ap.dx * ab.dx + ap.dy * ab.dy) / length).clamp(0.0, 1.0);
    return (point - (a + ab * t)).distance;
  }
}

/// A polygon as a path in degrees, with its box.
final class _PolygonShape(final Polygon polygon) {
  late final box = boxOf(polygon);

  late final path = () {
    final path = Path()..fillType = PathFillType.evenOdd;
    for (final ring in polygon) {
      path.addPolygon([for (final (lon, lat) in ring) Offset(lon, -lat)], true);
    }
    return path;
  }();

  /// How many turns of the earth to shift it by to draw it nearest [lon]:
  /// Samoa east of Fiji when looking at the Pacific.
  int turnsTo(double lon) => ((lon - box.center.$1) / 360).round();

  /// Whether it shows in [visible], shifted by [turns].
  bool shows(GeoBox visible, int turns) {
    final shift = 360.0 * turns;
    final (west, south, east, north) = box;
    final (left, bottom, right, top) = visible;
    return west + shift <= right &&
        east + shift >= left &&
        south <= top &&
        north >= bottom;
  }
}

class const _MapPainter({
  required final _View view,
  required final List<_PolygonShape> land,

  /// Drawn around the regions, never marked: the world around a country's
  /// map.
  required final List<_RegionShape> context,
  required final List<_RegionShape> regions,
  required final Color landColor,
  required final Color border,
  required final Set<String>? markable,
  required final Map<String, Color> fills,
}) extends CustomPainter {
  /// A region's largest area narrower and shorter than this is marked.
  static const tinySide = 12.0;

  /// The ring that marks it.
  static const markerRadius = 9.0;

  @override
  void paint(Canvas canvas, Size size) {
    final matrix = view.matrix(size);
    final visible = view.visible(size);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = border;
    final landPaint = Paint()..color = landColor;
    for (final polygon in land) {
      final turns = polygon.turnsTo(view.lon);
      if (polygon.shows(visible, turns)) {
        canvas.drawPath(
          polygon.path.shift(Offset(360.0 * turns, 0)).transform(matrix),
          landPaint,
        );
      }
    }
    for (final shape in [...context, ...regions]) {
      final path = shape.pathIn(visible, view.lon)?.transform(matrix);
      if (path != null) {
        canvas
          ..drawPath(
            path,
            fills[shape.code] == null
                ? landPaint
                : (Paint()..color = fills[shape.code]!),
          )
          ..drawPath(path, stroke);
      }
    }
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = border;
    final area = Offset.zero & size;
    for (final shape in regions) {
      final code = shape.code;
      if (markable != null && !markable!.contains(code) ||
          !shape.isTiny(view, size)) {
        continue;
      }
      final center = view.toBox(shape.markerNear(view.lon), size);
      if (!area.inflate(markerRadius).contains(center)) {
        continue;
      }
      if (fills[code] case final fill?) {
        canvas.drawCircle(center, markerRadius, Paint()..color = fill);
      }
      canvas.drawCircle(center, markerRadius, ring);
    }
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) =>
      oldDelegate.view != view ||
      !listEquals(oldDelegate.land, land) ||
      !listEquals(oldDelegate.context, context) ||
      !listEquals(oldDelegate.regions, regions) ||
      oldDelegate.landColor != landColor ||
      oldDelegate.border != border ||
      !setEquals(oldDelegate.markable, markable) ||
      !mapEquals(oldDelegate.fills, fills);
}

/// How far apart [a] and [b] are, in degrees, across the antimeridian
/// where that is shorter.
double _degreesBetween(GeoPoint a, GeoPoint b) {
  final dLon = ((a.$1 - b.$1 + 180) % 360) - 180;
  final dLat = a.$2 - b.$2;
  return math.sqrt(dLon * dLon + dLat * dLat);
}
