import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A tab's screen (ADR 0030, D60): its [title] in a transparent app bar over
/// Taygete's wash from the top ([TopGradient], in the carrot the app's
/// [ScreenColor] gives), as Learn's tabs wash in cobalt.
class const TabScreen({
  /// The tab's name, in the app bar.
  required final String title,

  /// The tab's content.
  required final Widget body,

  /// The app bar's actions.
  final List<Widget> actions = const [],

  /// Below the title: a tab row.
  final PreferredSizeWidget? bottom,

  /// The screen's button, above the navigation bar.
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
        bottom: bottom,
      ),
      body: body,
      // On a phone the button stands over the fade above the navigation
      // bar, which the screen paints beneath it, the content running on
      // beneath both (the developer's review, 9 Nov 2026).
      extendBody: true,
      floatingActionButtonLocation: FrameFade.buttonLocation(context),
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: const FrameFade(),
    ),
  );
}
