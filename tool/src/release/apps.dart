/// The apps `tool/release.dart` releases, by their ids.
library;

import '../../../apps/enhydra/release.dart';
import '../../../apps/halkyon/release.dart';
import '../../../apps/myrmex/release.dart';
import '../../../apps/taygete/release.dart';
import 'app_release.dart';

/// Every app with a release configuration, by the id the tool takes. A new
/// app's configuration lives beside it (`apps/<id>/release.dart`) and is
/// added here.
final releasedApps = <String, AppRelease>{
  halkyonRelease.id: halkyonRelease,
  taygeteRelease.id: taygeteRelease,
  myrmexRelease.id: myrmexRelease,
  enhydraRelease.id: enhydraRelease,
};
