import 'package:equatable/equatable.dart';

/// Which release of the app this is, as its pubspec says (`version: 1.2.3+45`).
final class const AppVersion({
  /// The release's semantic version, as `1.2.3`.
  required final String version,

  /// The build number after the `+`, which every release raises.
  required final String build,
}) with Equatable {
  @override
  List<Object?> get props => [version, build];
}
