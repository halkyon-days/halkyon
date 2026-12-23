import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What a handle is, opened by a tap on the person's own in the Profile's
/// header (the developer's, 2 Dec 2026, as Moshidon's "What's in a
/// handle?"): [handle] whole (`@ada@halkyon.li`) in a dashed
/// box, what its name and its instance each say, and Got it. Halkyon isn't
/// federated, so the instance is where the account lives, for every app on
/// it, rather than a place in a wider web.
Future<void> showHandleSheet(BuildContext context, String handle) =>
    showAdaptiveSheet(
      context,
      builder: (context) => _HandleSheet(handle: handle),
    );

class const _HandleSheet({required final String handle})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return SheetScaffold(
      title: l10n.handleSheetTitle,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomPaint(
            painter: _DashedOutline(color: colors.outlineVariant),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(_DashedOutline.radius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.handleSheetYours,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(handle, style: theme.textTheme.titleMedium),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _Part(
            icon: LucideIcons.atSign,
            title: l10n.handleSheetUsername,
            text: l10n.handleSheetUsernameText,
          ),
          const SizedBox(height: 16),
          _Part(
            icon: LucideIcons.server,
            title: l10n.handleSheetInstance,
            text: l10n.handleSheetInstanceText,
          ),
          const SizedBox(height: 20),
          Text(l10n.handleSheetClosing, style: theme.textTheme.bodyMedium),
        ],
      ),
      footer: FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(l10n.handleSheetGotIt),
      ),
    );
  }
}

/// One part of a handle: its [icon], [title] and what it says.
class const _Part({
  required final IconData icon,
  required final String title,
  required final String text,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 16, 0),
          child: Icon(icon, color: theme.colorScheme.primary),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A dashed rounded outline around what it paints behind, as Moshidon draws
/// the handle's box.
final class const _DashedOutline({required final Color color})
    extends CustomPainter {
  static const radius = 12.0;
  static const _dash = 6.0;
  static const _gap = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.75),
          const Radius.circular(radius),
        ),
      );
    for (final metric in outline.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += _dash + _gap) {
        canvas.drawPath(metric.extractPath(at, at + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline oldDelegate) => oldDelegate.color != color;
}

/// The person's picture at [url] over the whole window, on black, grown
/// out of the avatar it was tapped on (a [Hero] tagged [tag]), as
/// Moshidon's: pinched or wheeled larger, closed by back or a tap.
Future<void> showProfilePicture(
  BuildContext context, {
  required String url,
  required Object tag,
}) => Navigator.of(context, rootNavigator: true).push(
  PageRouteBuilder<void>(
    opaque: false,
    barrierColor: Colors.black,
    pageBuilder: (context, _, _) => _PictureScreen(url: url, tag: tag),
    transitionsBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  ),
);

class const _PictureScreen({
  required final String url,
  required final Object tag,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    extendBodyBehindAppBar: true,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      leading: const BackButton(),
    ),
    body: GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: InteractiveViewer(
        maxScale: 5,
        child: Center(
          child: Hero(
            tag: tag,
            child: Image.network(
              url,
              fit: BoxFit.contain,
              semanticLabel: HalkyonAppLocalizations.of(
                context,
              ).profilePictureShown,
              errorBuilder: (context, _, _) => const Icon(
                LucideIcons.user,
                size: 96,
                color: Colors.white54,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
