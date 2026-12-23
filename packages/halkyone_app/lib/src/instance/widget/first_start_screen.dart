import 'dart:async';

import 'package:flutter/services.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_frame.dart';
import 'package:halkyone_app/src/instance/instance_scope.dart';
import 'package:halkyone_app/src/instance/widget/instance_location.dart';
import 'package:halkyone_app/src/instance/widget/instance_step.dart';
import 'package:halkyone_app/src/instance/widget/instance_tile.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The first screen of a new install: which instance to keep the person's
/// data on. Nothing is made anywhere until they choose; then the start
/// screen asks how to start there. Under the [BrandWordmark] on a cobalt wash, two
/// [InstanceTile]s: the build's instance, chosen in one tap, with where it
/// says it keeps people's data once it answers (a flag, and the tagline),
/// and another, which unfolds the address to type.
class const FirstStartScreen({super.key}) extends StatefulWidget {
  @override
  State<FirstStartScreen> createState() => _FirstStartScreenState();
}

class _FirstStartScreenState() extends State<FirstStartScreen> {
  /// Whether the address of another instance is asked for.
  var _another = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = HalkyonAppLocalizations.of(context);
    final scope = InstanceScope.maybeOf(context)!;
    final frame = AppFrameScope.of(context);
    final builtIn = scope.choice.builtIn;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TopGradient.overlayStyle(context),
      child: TopGradient(
        // The app's own colour (ADR 0045, D18).
        color: AppPrimary.of(context).deep,
        background: theme.colorScheme.surface,
        extent: 320,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        label: l10n.instanceWelcome(frame.name(context)),
                        child: BrandWordmark(
                          product: frame.product(context),
                          alone: frame.productAlone,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        frame.firstStartSubtitle(context),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 32),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: InstanceLocationBuilder(
                              instance: builtIn,
                              builder: (context, flag, words) => InstanceTile(
                                icon: Image(
                                  image: iconImage(
                                    frame.icon,
                                    InstanceTile.iconSize,
                                  ),
                                  width: InstanceTile.iconSize,
                                  height: InstanceTile.iconSize,
                                ),
                                label: builtIn.name,
                                tagline: words ?? l10n.instanceBuiltInTagline,
                                badge: flag == null ? null : InstanceFlag(flag),
                                onTap: () =>
                                    unawaited(scope.choice.use(builtIn)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: InstanceTile(
                              icon: const _BrandIcon(LucideIcons.globe),
                              label: l10n.instanceAnother,
                              tagline: l10n.instanceAnotherTagline,
                              expanded: _another,
                              onTap: () => setState(() => _another = !_another),
                            ),
                          ),
                        ],
                      ),
                      AnimatedSize(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : InstanceTile.duration,
                        curve: Curves.easeOut,
                        alignment: Alignment.topCenter,
                        child: _another
                            ? Padding(
                                padding: const EdgeInsets.only(top: 32),
                                child: InstanceStep(
                                  builtIn: builtIn,
                                  checker: scope.checker,
                                  access: scope.access,
                                  offerBuiltIn: false,
                                  autofocus: true,
                                  onChosen: scope.choice.use,
                                ),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [icon] in the kingfisher's blues, as the icon has them: cobalt into sky
/// blue. Its orange turns muddy in thin strokes, after either.
class const _BrandIcon(final IconData icon) extends StatelessWidget {
  static const _colors = [Color(0xFF3C57E5), Color(0xFF179FD9)];

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.srcIn,
    shaderCallback: (bounds) => const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: _colors,
    ).createShader(bounds),
    child: Icon(icon, size: 44, color: Colors.white),
  );
}
