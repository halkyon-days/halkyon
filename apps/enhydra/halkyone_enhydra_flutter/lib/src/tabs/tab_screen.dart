import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A tab's screen (ADR 0038, D3): its [title] in a transparent app bar over
/// Enhydra's wash from the top ([TopGradient], in the fern the app's
/// [ScreenColor] gives), as Learn's tabs wash in cobalt.
class const TabScreen({
  /// The tab's name, in the app bar.
  required final String title,

  /// The tab's content.
  required final Widget body,

  /// The app bar's actions.
  final List<Widget> actions = const [],

  /// The tab's button (the Journal's *+*), above the navigation bar, as
  /// Taygete's.
  final Widget? floatingActionButton,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TopGradient(
    background: Theme.of(context).colorScheme.surface,
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        systemOverlayStyle: TopGradient.overlayStyle(context),
        title: Text(title),
        actions: [...actions, const SizedBox(width: 4)],
      ),
      body: body,
      // On a phone the button stands over the fade above the navigation
      // bar, which the screen paints beneath it, the cards running on
      // beneath both (the developer's review, 9 Nov 2026).
      extendBody: true,
      floatingActionButtonLocation: FrameFade.buttonLocation(context),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: const FrameFade(),
    ),
  );
}

/// A tab's cards, one under the other, as wide as readable text, with
/// room at the end for the navigation bar and its fade at the foot.
class const CardColumn({
  required final List<Widget> children,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          12,
          8,
          12,
          12 + FlushNavigationBar.coverOf(context),
        ),
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const SizedBox(height: 12),
            child,
          ],
        ],
      ),
    ),
  );
}

/// A card's heading.
class const CardHeading(final String text, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}
