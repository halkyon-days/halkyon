import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/widget/profile_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/widget/weight_card.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// *Your body* atop Profile (ADR 0030, D60): the figures that matter most
/// for training (weight, resting and maximal heart rate) as far as the
/// person gave them, else what the screen is for; tapped, the screen.
/// Read again whenever the profile changes, here or on another device;
/// nothing where this device can't open it.
class const BodyCard({super.key}) extends StatefulWidget {
  @override
  State<BodyCard> createState() => _BodyCardState();
}

class _BodyCardState() extends State<BodyCard> {
  /// What was read; null while reading, or where it doesn't open here.
  ProfileContent? _profile;
  StreamSubscription<void>? _changes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_changes == null) {
      final profile = PersonScope.of<TaygetePerson>(context).profile;
      _changes = profile.changes.listen((_) => unawaited(_read()));
      unawaited(_read());
    }
  }

  Future<void> _read() async {
    final profile = await PersonScope.of<TaygetePerson>(context).profile.read();
    if (mounted) {
      setState(() => _profile = profile);
    }
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    if (profile == null) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final figures = [
      if (profile.weightKg case final kg?)
        weightText(
          l10n,
          locale,
          kg,
          weightUnitOf(context, profile.weightUnit),
        ),
      if (profile.restingHeartRate case final bpm?) l10n.bodyResting(bpm),
      if (profile.maxHeartRate case final bpm?) l10n.bodyMax(bpm),
    ];
    return SectionCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(LucideIcons.personStanding),
        title: Text(l10n.profileTitle),
        subtitle: Text(
          figures.isEmpty ? l10n.profileHint : figures.join(' · '),
        ),
        trailing: const Icon(LucideIcons.chevronRight),
        onTap: () => openProfileScreen(context),
      ),
    );
  }
}
