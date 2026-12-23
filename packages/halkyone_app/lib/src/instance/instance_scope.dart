import 'package:halkyone_app/src/instance/country_names.dart';
import 'package:halkyone_app/src/instance/instance_access.dart';
import 'package:halkyone_app/src/instance/instance_checker.dart';
import 'package:halkyone_app/src/instance/instance_choice.dart';
import 'package:halkyone_app/src/instance/subdivision_names.dart';
import 'package:material_ui/material_ui.dart';

/// Hands the instances the device keeps accounts on ([InstanceChoice]) to
/// the app, which rebuilds where it depends on them when they change.
class const InstanceScope({
  required super.notifier,

  /// Checks an address before the app moves there.
  required final InstanceChecker checker,

  /// Asks for an address's access as it is chosen (Halkyon's ADR 0047,
  /// D12); every one is reached unless given.
  final InstanceAccess access = const OpenInstanceAccess(),

  /// Names the countries instances keep their data in: Unicode CLDR's,
  /// which come with the package, unless a test gives others.
  final CountryNames countryNames = const AssetCountryNames(),

  /// Names the subdivisions (states, regions) they keep it in: Unicode
  /// CLDR's, which come with the package, unless a test gives others.
  final SubdivisionNames subdivisionNames = const AssetSubdivisionNames(),
  required super.child,
  super.key,
}) extends InheritedNotifier<InstanceChoice> {
  /// The scope above [context]; null where there is none, as in a test of a
  /// single screen.
  static InstanceScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<InstanceScope>();

  /// The instances.
  InstanceChoice get choice => notifier!;
}
