import 'package:material_ui/material_ui.dart';

/// The status colours Material's colour scheme has no role for, for
/// feedback: success, warning and info (error is in the scheme). An app's
/// own colours (a study app's ratings, say) are an extension of its own,
/// passed to `appTheme` beside these.
final class const ThemeExtras({
  required final Color success,
  required final Color onSuccess,
  required final Color warning,
  required final Color onWarning,
  required final Color info,
  required final Color onInfo,
}) extends ThemeExtension<ThemeExtras> {
  /// On light surfaces.
  static const light = ThemeExtras(
    success: Color(0xFF1EA885),
    onSuccess: Color(0xFFFFFFFF),
    warning: Color(0xFFFF9900),
    onWarning: Color(0xFF000000),
    info: Color(0xFF239ECE),
    onInfo: Color(0xFFFFFFFF),
  );

  /// On dark surfaces: a little brighter, for contrast.
  static const dark = ThemeExtras(
    success: Color(0xFF35B191),
    onSuccess: Color(0xFFFFFFFF),
    warning: Color(0xFFFFA31A),
    onWarning: Color(0xFF000000),
    info: Color(0xFF39A8D3),
    onInfo: Color(0xFFFFFFFF),
  );

  @override
  ThemeExtras copyWith({
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? onWarning,
    Color? info,
    Color? onInfo,
  }) => ThemeExtras(
    success: success ?? this.success,
    onSuccess: onSuccess ?? this.onSuccess,
    warning: warning ?? this.warning,
    onWarning: onWarning ?? this.onWarning,
    info: info ?? this.info,
    onInfo: onInfo ?? this.onInfo,
  );

  @override
  ThemeExtras lerp(ThemeExtras? other, double t) {
    if (other == null) {
      return this;
    }
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return ThemeExtras(
      success: mix(success, other.success),
      onSuccess: mix(onSuccess, other.onSuccess),
      warning: mix(warning, other.warning),
      onWarning: mix(onWarning, other.onWarning),
      info: mix(info, other.info),
      onInfo: mix(onInfo, other.onInfo),
    );
  }
}

/// `Theme.of(context).extras`.
extension ThemeExtrasOf on ThemeData {
  /// This theme's [ThemeExtras]; every theme from `appTheme` has them.
  ThemeExtras get extras => extension<ThemeExtras>()!;
}
