import 'package:halkyone_ui/src/widget/brand_wordmark.dart';
import 'package:halkyone_ui/src/widget/icon_image.dart';
import 'package:material_ui/material_ui.dart';

/// What shows while an app opens (its instance, the session, the person's
/// data): Halkyon's kingfisher in the app's colours ([emblem]; ADR 0031,
/// D11, where the launcher shows the app's icon), and beneath it the
/// [BrandWordmark] with its [product] word, then a quiet line of progress;
/// read out as the app's [name].
class const LaunchScreen({
  /// The kingfisher in the app's colours, square, on transparency, shown as
  /// it is (`tool/app_icons.py` draws it).
  required final ImageProvider emblem,

  /// The app's own word, below "Halkyon", or its whole name ([alone]).
  required final String product,

  /// The app's name, as screen readers hear the screen.
  required final String name,

  /// Whether [product] stands alone ([BrandWordmark.alone]).
  final bool alone = false,
  super.key,
}) extends StatelessWidget {
  /// How large the kingfisher shows.
  static const emblemSize = 160.0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Semantics(
        label: name,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Image(
                image: iconImage(emblem, emblemSize),
                width: emblemSize,
                height: emblemSize,
              ),
            ),
            const SizedBox(height: 24),
            BrandWordmark(product: product, alone: alone),
            const SizedBox(height: 32),
            const SizedBox(width: 120, child: LinearProgressIndicator()),
          ],
        ),
      ),
    ),
  );
}
