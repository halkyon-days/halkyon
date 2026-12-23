import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:halkyone_ui/src/widget/app_loading_indicator.dart';
import 'package:material_ui/material_ui.dart';

/// Builds a screen for the item a route's [id] names, found in a live list of
/// items: a spinner until the first list arrives, and a "no longer exists"
/// screen while the list has no such item (deleted, perhaps on another
/// device), with [wayBack] below it if given.
///
/// A screen that closes as its item goes, having deleted it, keeps showing
/// the item on its way out.
class const FoundById<T extends Object>({
  /// The id from the route.
  required final String id,

  /// The live list to look in; subscribed to once.
  required final Stream<List<T>> Function() items,

  /// An item's id.
  required final String Function(T item) idOf,

  /// The screen for the item found, given the whole list too.
  required final Widget Function(T item, List<T> items) builder,

  /// What the "no longer exists" screen's button says, and where it leads.
  final ({String label, VoidCallback onPressed})? wayBack,
  super.key,
}) extends StatefulWidget {
  @override
  State<FoundById<T>> createState() => _FoundByIdState<T>();
}

class _FoundByIdState<T extends Object>() extends State<FoundById<T>> {
  late final Stream<List<T>> _items = widget.items();

  /// The item as last found, and the list it was in.
  T? _found;
  List<T> _foundIn = const [];

  @override
  Widget build(BuildContext context) => StreamBuilder<List<T>>(
    stream: _items,
    builder: (context, snapshot) {
      final items = snapshot.data;
      if (items == null) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: AppLoadingIndicator()),
        );
      }
      for (final item in items) {
        if (widget.idOf(item) == widget.id) {
          _found = item;
          _foundIn = items;
          return widget.builder(item, items);
        }
      }
      // A route stops being active as soon as it is popped, while its
      // closing transition still shows it.
      final found = _found;
      if (found != null && !(ModalRoute.of(context)?.isActive ?? true)) {
        return widget.builder(found, _foundIn);
      }
      return _Gone(wayBack: widget.wayBack);
    },
  );
}

class const _Gone({
  required final ({String label, VoidCallback onPressed})? wayBack,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonUiLocalizations.of(context);
    final way = wayBack;
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.gone, textAlign: TextAlign.center),
              if (way != null) ...[
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: way.onPressed,
                  child: Text(way.label),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
