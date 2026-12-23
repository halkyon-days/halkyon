import 'package:go_router/go_router.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// A route of a tab's pane: its page a [StackedPage], so that beside the
/// rail or the sidebar it settles as a card over the page beneath, which
/// peeks out above it (as Vaia's, the developer's, 18 and 19 Dec 2026). The
/// page's name, arguments and restoration as go_router's own.
class PaneRoute({
  required super.path,
  required GoRouterWidgetBuilder build,
  super.name,
  super.redirect,
  super.routes,
}) extends GoRoute {
  this
    : super(
        pageBuilder: (context, state) => StackedPage<void>(
          key: state.pageKey,
          name: state.name ?? state.path,
          arguments: <String, String>{
            ...state.pathParameters,
            ...state.uri.queryParameters,
          },
          restorationId: state.pageKey.value,
          child: build(context, state),
        ),
      );
}
