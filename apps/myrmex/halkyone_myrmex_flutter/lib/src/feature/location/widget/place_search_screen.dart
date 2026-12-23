import 'dart:async';

import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/location_reminder_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/data/place_search_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The key of the search's text field.
const locationSearchKey = ValueKey('location-search');

/// What the search ended on: the place chosen, among all it found for what
/// was typed.
typedef PlaceSearched = ({
  TaskLocation picked,
  List<TaskLocation> found,
  String query,
});

/// [metres] as a list says it, in [locale]'s digits: `850 m`, `1.2 km`,
/// `178 km`.
String distanceText(double metres, String locale) => switch (metres) {
  < 1000 => '${metres.round()} m',
  < 10000 => '${NumberFormat('0.0', locale).format(metres / 1000)} km',
  _ => '${NumberFormat('#,##0', locale).format(metres / 1000)} km',
};

/// The search of the location picker (ADR 0033, D32), a screen of its own as
/// Threema's, the keyboard leaving a map no room: [query] to start with,
/// [recents] until something is typed, each place with what it is, where it
/// lies, telling two EDEKAs apart, and how far it is from [from].
class const PlaceSearchScreen({
  required final PlaceSearchGateway places,
  final LatLon? near,
  final LatLon? from,
  final List<TaskLocation> recents = const [],
  final String? query,
  super.key,
}) extends StatefulWidget {
  @override
  State<PlaceSearchScreen> createState() => _PlaceSearchScreenState();
}

class _PlaceSearchScreenState() extends State<PlaceSearchScreen> {
  late final _text = TextEditingController(text: widget.query);
  Timer? _typing;

  /// Answers to anything but the latest search are dropped.
  var _asked = 0;
  var _searching = false;
  var _failed = false;
  List<TaskLocation>? _results;

  @override
  void initState() {
    super.initState();
    if (widget.query?.trim().isNotEmpty ?? false) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(_find(widget.query!)),
      );
    }
  }

  @override
  void dispose() {
    _typing?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _typed(String text) {
    _typing?.cancel();
    if (text.trim().isEmpty) {
      _asked++;
      setState(() {
        _results = null;
        _searching = false;
        _failed = false;
      });
      return;
    }
    _typing = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(_find(text)),
    );
  }

  Future<void> _find(String text) async {
    final asked = ++_asked;
    final language = Localizations.localeOf(context).languageCode;
    setState(() {
      _searching = true;
      _failed = false;
    });
    try {
      final found = await widget.places.search(
        text.trim(),
        near: widget.near,
        language: language,
      );
      if (mounted && asked == _asked) {
        setState(() {
          _results = found;
          _searching = false;
        });
      }
    } on Object {
      if (mounted && asked == _asked) {
        setState(() {
          _searching = false;
          _failed = true;
        });
      }
    }
  }

  String? _distance(TaskLocation place, String locale) => switch (widget.from) {
    (:final lat, :final lon) => distanceText(
      const Distance().as(
        LengthUnit.Meter,
        LatLng(lat, lon),
        LatLng(place.lat, place.lon),
      ),
      locale,
    ),
    null => null,
  };

  Widget _row(BuildContext context, TaskLocation place) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final kind = switch (place.kind) {
      final kind? => l10n.locationKind(kind),
      null => '',
    };
    final about = [
      kind,
      place.address,
    ].where((part) => part.isNotEmpty).join(' · ');
    final distance = _distance(place, locale);
    return ListTile(
      leading: const Icon(LucideIcons.mapPin),
      title: Text(place.name),
      subtitle: about.isEmpty ? null : Text(about),
      trailing: distance == null ? null : Text(distance),
      onTap: () => Navigator.of(context).pop<PlaceSearched>((
        picked: place,
        found: _results ?? const [],
        query: _text.text.trim(),
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final results = _results;
    final places = results ?? widget.recents;
    final message = switch ((_failed, results)) {
      (true, _) => l10n.locationSearchFailed,
      (_, []) when !_searching => l10n.locationNoResults,
      _ => null,
    };
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        titleSpacing: 0,
        title: TextField(
          key: locationSearchKey,
          controller: _text,
          autofocus: true,
          textInputAction: TextInputAction.search,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: l10n.locationSearchHint,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
          onChanged: _typed,
          onSubmitted: (text) {
            _typing?.cancel();
            unawaited(_find(text));
          },
        ),
        bottom: _searching
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          if (message != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                message,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
          if (results == null && places.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                l10n.locationRecent,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          for (final place in places) _row(context, place),
        ],
      ),
    );
  }
}
