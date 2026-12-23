import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/atlas.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/widget/map_of.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/widget/region_map.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/widget/region_names.dart';
import 'package:material_ui/material_ui.dart';

/// Picks a region on the maps in the whole window, over what opened it, as
/// a studyset's description is written: the map fills what the window
/// leaves, so nothing around it scrolls and the wheel alone zooms. Opens on
/// the region [initial], else around the regions [around]; completes with
/// the code of the region picked once saved, or with null when left
/// without saving.
Future<String?> pickRegion(
  BuildContext context, {
  required String? initial,
  Set<String> around = const {},
}) => Navigator.of(context).push<String>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (context) => _RegionPicker(initial: initial, around: around),
  ),
);

class const _RegionPicker({
  required final String? initial,
  required final Set<String> around,
}) extends StatefulWidget {
  @override
  State<_RegionPicker> createState() => _RegionPickerState();
}

class _RegionPickerState() extends State<_RegionPicker> {
  late var _picked = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.mapPickTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: FilledButton(
              onPressed: _picked == null
                  ? null
                  : () => Navigator.of(context).pop(_picked),
              child: Text(l10n.commonSave),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: MapOf(
            builder: (context, atlas) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.mapPickRegion,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: RegionMap(
                    atlas: atlas,
                    selected: _picked,
                    around: widget.around,
                    wheelZooms: true,
                    onRegionTapped: (code) => setState(() => _picked = code),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  pickedRegionName(context, atlas, _picked) ??
                      l10n.mapNonePicked,
                  style: theme.textTheme.titleSmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The region [code] by its name, with its other name after a dot where
/// it has one (Tokyo · 東京都); null for none.
String? pickedRegionName(BuildContext context, Atlas atlas, String? code) =>
    switch (atlas.region(code)) {
      final region? => switch (regionOtherName(
        context,
        atlas.mapOf(code)!,
        region,
      )) {
        final other? => '${regionName(context, region)} · $other',
        null => regionName(context, region),
      },
      null => null,
    };
