import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/geo_map.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_language_scope.dart';
import 'package:material_ui/material_ui.dart';

/// [region]'s name in the app's language, else in English.
String regionName(BuildContext context, MapRegion region) =>
    region.nameIn(Localizations.localeOf(context).languageCode) ?? region.name;

/// [region]'s name beside [regionName]: in [map]'s own language (Japanese
/// for Japan's prefectures), else in the studyset's, the language of its
/// cards' fronts, so one learning Japanese sees キプロス beside Cyprus; null
/// where that is the app's language or names it alike.
String? regionOtherName(BuildContext context, GeoMap map, MapRegion region) {
  final language = map.language ?? StudysetLanguageScope.of(context).front;
  if (language == null ||
      language == Localizations.localeOf(context).languageCode) {
    return null;
  }
  final name = region.nameIn(language);
  return name == regionName(context, region) ? null : name;
}
