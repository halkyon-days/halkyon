import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/app/halkyon_frame.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// What shows while the app opens: the instance, the session, the
/// person's data (decided 2026-10-11). halkyone_ui's [LaunchScreen] with
/// the kingfisher in its own colours (ADR 0031, D12), "Halkyon" alone in
/// cobalt (Halkyon Days' ADR 0045, D18), read out as the app's name.
class const AppLaunchScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LaunchScreen(
      emblem: halkyonKingfisher,
      product: l10n.launchProduct,
      name: l10n.appTitle,
      alone: true,
    );
  }
}
