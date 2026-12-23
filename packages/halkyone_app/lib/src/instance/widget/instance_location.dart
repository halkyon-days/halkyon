import 'dart:async';

import 'package:flag/flag.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/instance/instance_locations.dart';
import 'package:halkyone_app/src/instance/instance_scope.dart';
import 'package:halkyone_app/src/instance/widget/instance_location_words.dart';
import 'package:material_ui/material_ui.dart';

/// Where [instance] says it keeps people's data, asked of it as this is
/// first built: [builder] gets the place whose flag to show (where the data
/// is, for [InstanceFlag]) and the words ([instanceLocationWords], the
/// countries and subdivisions named in the app's language) once it
/// answers, nulls until then and where it says nothing.
class const InstanceLocationBuilder({
  required final Instance instance,
  required final Widget Function(
    BuildContext context,
    String? flag,
    String? words,
  )
  builder,
  super.key,
}) extends StatefulWidget {
  @override
  State<InstanceLocationBuilder> createState() =>
      _InstanceLocationBuilderState();
}

class _InstanceLocationBuilderState() extends State<InstanceLocationBuilder> {
  InstanceLocations? _locations;
  var _names = const <String, String>{};

  /// The language the names were asked in.
  String? _language;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (language != _language) {
      _language = language;
      unawaited(_ask(InstanceScope.maybeOf(context)!, language));
    }
  }

  Future<void> _ask(InstanceScope scope, String language) async {
    final locations = await scope.checker.locationsOf(widget.instance);
    if (locations == null) {
      return;
    }
    final names = <String, String>{};
    for (final place in {locations.data, locations.backups}.nonNulls) {
      if (place == InstanceLocations.noBackups ||
          place == InstanceLocations.europeanUnion) {
        continue;
      }
      final country = InstanceLocations.countryOf(place);
      if (await scope.countryNames.nameOf(country, language) case final name?) {
        names[country] = name;
      }
      if (InstanceLocations.isSubdivision(place)) {
        if (await scope.subdivisionNames.nameOf(place, language)
            case final name?) {
          names[place] = name;
        }
      }
    }
    if (mounted && language == _language) {
      setState(() {
        _locations = locations;
        _names = names;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final locations = _locations;
    return widget.builder(
      context,
      locations?.data,
      locations == null
          ? null
          : instanceLocationWords(
              HalkyonAppLocalizations.of(context),
              locations,
              _names,
            ),
    );
  }
}

/// The flag of [place] ([flagCodeOf]: `EU`, a country, or a subdivision,
/// by its own flag or its country's) in a white ring, [size] across;
/// nothing for a place without a flag. Screen readers hear the place in
/// the words beside it instead.
class const InstanceFlag(
  final String place, {
  final double size = 26,
  super.key,
}) extends StatelessWidget {
  /// How wide the white ring is.
  static const ring = 2.0;

  @override
  Widget build(BuildContext context) {
    final code = flagCodeOf(place);
    if (code == null) {
      return const SizedBox.shrink();
    }
    const inner = 2 * ring;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(ring),
        decoration: const BoxDecoration(
          // White in both themes, as the tiles are.
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Flag.fromString(
          code,
          flagSize: FlagSize.size_1x1,
          width: size - inner,
          height: size - inner,
          borderRadius: (size - inner) / 2,
        ),
      ),
    );
  }
}

/// The flag package's code of the most specific flag [place] has (`EU`, a
/// country's code or a subdivision's, ISO 3166-2): a subdivision's own
/// where there is one (the package draws a few: Scotland's `gb_sct`,
/// Catalonia's `es_ct`), else its country's, the European Union's for
/// `EU`; null where there is none.
String? flagCodeOf(String place) {
  final own = place.toLowerCase().replaceAll('-', '_');
  if (Flag.flagsCode.contains(own)) {
    return own;
  }
  final country = InstanceLocations.countryOf(place).toLowerCase();
  return Flag.flagsCode.contains(country) ? country : null;
}
