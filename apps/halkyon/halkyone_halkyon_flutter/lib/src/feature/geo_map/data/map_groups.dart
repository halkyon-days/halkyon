import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/geo_map.dart';

// The parts a map is picked from first, so a region too small to hit on
// the whole map (Liechtenstein, Tokyo) is picked where it is large enough.

/// Japan's eight traditional regions, Okinawa apart from Kyūshū: on the
/// whole map it is a few specks far from the rest, and alone it is picked
/// at once. Each frames its prefectures' outlines, except where far islands
/// would shrink the rest: Kantō without the Ogasawara Islands, Kyūshū
/// without the Amami Islands.
const japanGroups = [
  MapGroup(id: 'hokkaido', members: {'JP-01'}),
  MapGroup(
    id: 'tohoku',
    members: {'JP-02', 'JP-03', 'JP-04', 'JP-05', 'JP-06', 'JP-07'},
  ),
  MapGroup(
    id: 'kanto',
    members: {'JP-08', 'JP-09', 'JP-10', 'JP-11', 'JP-12', 'JP-13', 'JP-14'},
    frame: (138.3, 34.6, 141.0, 37.2),
  ),
  MapGroup(
    id: 'chubu',
    members: {
      'JP-15', 'JP-16', 'JP-17', 'JP-18', 'JP-19', //
      'JP-20', 'JP-21', 'JP-22', 'JP-23',
    },
  ),
  MapGroup(
    id: 'kansai',
    members: {'JP-24', 'JP-25', 'JP-26', 'JP-27', 'JP-28', 'JP-29', 'JP-30'},
  ),
  MapGroup(
    id: 'chugoku',
    members: {'JP-31', 'JP-32', 'JP-33', 'JP-34', 'JP-35'},
  ),
  MapGroup(id: 'shikoku', members: {'JP-36', 'JP-37', 'JP-38', 'JP-39'}),
  MapGroup(
    id: 'kyushu',
    members: {'JP-40', 'JP-41', 'JP-42', 'JP-43', 'JP-44', 'JP-45', 'JP-46'},
    frame: (128.5, 30.9, 132.2, 34.8),
  ),
  MapGroup(id: 'okinawa', members: {'JP-47'}),
];

/// The world's continents, Asia and the Americas split where one frame
/// would leave their small countries too small. A country lying in two (as
/// Cyprus, Türkiye and Russia) is in both. Antarctica and the French and
/// Australian islands near it are in none: picked at once on the whole map.
/// Oceania's frame runs past 180° to hold the Pacific in one piece.
const worldGroups = [
  MapGroup(
    id: 'europe',
    frame: (-25, 34, 45, 71.5),
    members: {
      'AD', 'AL', 'AM', 'AT', 'AX', 'AZ', 'BA', 'BE', 'BG', 'BY', //
      'CH', 'CY', 'CZ', 'DE', 'DK', 'EE', 'ES', 'FI', 'FO', 'FR',
      'GB', 'GE', 'GG', 'GI', 'GR', 'HR', 'HU', 'IE', 'IM', 'IS',
      'IT', 'JE', 'LI', 'LT', 'LU', 'LV', 'MC', 'MD', 'ME', 'MK',
      'MT', 'NL', 'NO', 'PL', 'PT', 'RO', 'RS', 'RU', 'SE', 'SI',
      'SK', 'SM', 'TR', 'UA', 'VA', 'XK',
    },
  ),
  MapGroup(
    id: 'africa',
    frame: (-26, -36, 64, 38),
    members: {
      'AO', 'BF', 'BI', 'BJ', 'BW', 'CD', 'CF', 'CG', 'CI', 'CM', //
      'CV', 'DJ', 'DZ', 'EG', 'EH', 'ER', 'ET', 'GA', 'GH', 'GM',
      'GN', 'GQ', 'GW', 'KE', 'KM', 'LR', 'LS', 'LY', 'MA', 'MG',
      'ML', 'MR', 'MU', 'MW', 'MZ', 'NA', 'NE', 'NG', 'RW', 'SC',
      'SD', 'SH', 'SL', 'SN', 'SO', 'SS', 'ST', 'SZ', 'TD', 'TG',
      'TN', 'TZ', 'UG', 'ZA', 'ZM', 'ZW',
    },
  ),
  MapGroup(
    id: 'westAsia',
    frame: (25, 12, 63.5, 43.5),
    members: {
      'AE', 'AM', 'AZ', 'BH', 'CY', 'GE', 'IL', 'IQ', 'IR', 'JO', //
      'KW', 'LB', 'OM', 'PS', 'QA', 'SA', 'SY', 'TR', 'YE',
    },
  ),
  MapGroup(
    id: 'southAsia',
    frame: (46, -8, 98, 56),
    members: {
      'AF', 'BD', 'BT', 'IN', 'IO', 'IR', 'KG', 'KZ', 'LK', 'MV', //
      'NP', 'PK', 'TJ', 'TM', 'UZ',
    },
  ),
  MapGroup(
    id: 'eastAsia',
    frame: (73, 18, 148, 58),
    members: {'CN', 'HK', 'JP', 'KP', 'KR', 'MN', 'MO', 'RU', 'TW'},
  ),
  MapGroup(
    id: 'southeastAsia',
    frame: (92, -11.5, 141.5, 29),
    members: {
      'BN', 'ID', 'KH', 'LA', 'MM', 'MY', 'PH', 'SG', 'TH', 'TL', 'VN', //
    },
  ),
  MapGroup(
    id: 'northAmerica',
    frame: (-170, 14, -50, 84),
    members: {'BM', 'CA', 'GL', 'MX', 'PM', 'US'},
  ),
  MapGroup(
    id: 'centralAmerica',
    frame: (-92.5, 7, -59, 27.5),
    members: {
      'AG', 'AI', 'AW', 'BB', 'BL', 'BS', 'BZ', 'CR', 'CU', 'CW', //
      'DM', 'DO', 'GD', 'GT', 'HN', 'HT', 'JM', 'KN', 'KY', 'LC',
      'MF', 'MS', 'MX', 'NI', 'PA', 'PR', 'SV', 'SX', 'TC', 'TT',
      'VC', 'VG', 'VI',
    },
  ),
  MapGroup(
    id: 'southAmerica',
    frame: (-92, -56, -26, 13.5),
    members: {
      'AR', 'BO', 'BR', 'CL', 'CO', 'EC', 'FK', 'GS', 'GY', 'PE', //
      'PY', 'SR', 'UY', 'VE',
    },
  ),
  MapGroup(
    id: 'oceania',
    frame: (110, -50, 235, 30),
    members: {
      'AS', 'AU', 'CK', 'FJ', 'FM', 'GU', 'KI', 'MH', 'MP', 'NC', //
      'NF', 'NR', 'NU', 'NZ', 'PF', 'PG', 'PN', 'PW', 'SB', 'TO',
      'TV', 'UM', 'VU', 'WF', 'WS',
    },
  ),
];

/// The world's regions in no group, picked at once on the whole map.
const worldUngrouped = {'AQ', 'HM', 'TF'};

/// The name of the group [id] in the app's language.
String mapGroupName(AppLocalizations l10n, String id) => switch (id) {
  'hokkaido' => l10n.mapGroupHokkaido,
  'tohoku' => l10n.mapGroupTohoku,
  'kanto' => l10n.mapGroupKanto,
  'chubu' => l10n.mapGroupChubu,
  'kansai' => l10n.mapGroupKansai,
  'chugoku' => l10n.mapGroupChugoku,
  'shikoku' => l10n.mapGroupShikoku,
  'kyushu' => l10n.mapGroupKyushu,
  'okinawa' => l10n.mapGroupOkinawa,
  'europe' => l10n.mapGroupEurope,
  'africa' => l10n.mapGroupAfrica,
  'westAsia' => l10n.mapGroupWestAsia,
  'southAsia' => l10n.mapGroupSouthAsia,
  'eastAsia' => l10n.mapGroupEastAsia,
  'southeastAsia' => l10n.mapGroupSoutheastAsia,
  'northAmerica' => l10n.mapGroupNorthAmerica,
  'centralAmerica' => l10n.mapGroupCentralAmerica,
  'southAmerica' => l10n.mapGroupSouthAmerica,
  'oceania' => l10n.mapGroupOceania,
  _ => id,
};

/// The name of the map [id] as a whole, in the app's language: what one
/// goes back to from a group.
String mapName(AppLocalizations l10n, String id) => switch (id) {
  'japan' => l10n.mapNameJapan,
  'world' => l10n.mapNameWorld,
  _ => id,
};

/// What the map [id] within a country holds, in the app's language: the
/// chip opening it from the country's group.
String mapInsideName(AppLocalizations l10n, String id) => switch (id) {
  'japan' => l10n.mapPrefectures,
  _ => mapName(l10n, id),
};
