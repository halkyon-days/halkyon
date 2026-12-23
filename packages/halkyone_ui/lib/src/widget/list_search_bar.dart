import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:halkyone_ui/src/widget/text_limits.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The search of a list, every list's the same (ADR 0061): Material 3's
/// search bar, rounded and filled, without its shadow. A text field rather
/// than Flutter's `SearchBar`, which takes neither a limit to what is typed
/// nor a counter near it.
class const ListSearchBar({
  required final String hintText,
  final TextEditingController? controller,
  final FocusNode? focusNode,
  final ValueChanged<String>? onChanged,
  final ValueChanged<String>? onSubmitted,
  final bool autofocus = false,

  /// How much may be typed: another limit where what is typed may become
  /// something else, as a new tag's name.
  final int maxLength = TextLimits.search,

  /// Lower, as it stands in an app bar (`SearchAppBar`).
  final bool compact = false,

  /// Closes the search, emptied: given, the × does that, shown while
  /// nothing is typed too, rather than only clearing.
  final VoidCallback? onClose,
  super.key,
}) extends StatefulWidget {
  /// How high it is.
  static const height = 56.0;

  /// How high it is in an app bar ([compact]).
  static const compactHeight = 48.0;

  @override
  State<ListSearchBar> createState() => _ListSearchBarState();
}

class _ListSearchBarState() extends State<ListSearchBar> {
  TextEditingController? _own;

  TextEditingController get _controller =>
      widget.controller ?? (_own ??= TextEditingController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = HalkyonUiLocalizations.of(context);
    final height = widget.compact
        ? ListSearchBar.compactHeight
        : ListSearchBar.height;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(height / 2)),
      borderSide: BorderSide.none,
    );
    final onClose = widget.onClose;
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: TextField(
          controller: _controller,
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          maxLength: widget.maxLength,
          buildCounter: nearLimitCounter,
          textInputAction: TextInputAction.search,
          style: theme.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: widget.hintText,
            // One line, cut short where it doesn't fit.
            hintMaxLines: 1,
            hintStyle: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            filled: true,
            // As high on the desktop, whose compact density would draw it
            // lower than the room it takes.
            visualDensity: VisualDensity.standard,
            fillColor: theme.colorScheme.surfaceContainerHigh,
            border: border,
            enabledBorder: border,
            // The field in focus is outlined, as the keyboard needs to see.
            focusedBorder: border.copyWith(
              borderSide: BorderSide(
                color: theme.colorScheme.primary,
                width: 2,
              ),
            ),
            contentPadding: EdgeInsets.symmetric(
              vertical: widget.compact ? 12 : 16,
            ),
            // Compact, the magnifier stands where an app bar's search
            // button has it, the field growing out of that.
            prefixIcon: Padding(
              padding: EdgeInsetsDirectional.only(
                start: widget.compact ? 12 : 16,
                end: 12,
              ),
              child: const Icon(LucideIcons.search),
            ),
            suffixIcon: switch ((_controller.text.isEmpty, onClose)) {
              (true, null) => null,
              (_, final onClose?) => Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: IconButton(
                  tooltip: l10n.closeSearch,
                  icon: const Icon(LucideIcons.x),
                  onPressed: onClose,
                ),
              ),
              (false, null) => Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: IconButton(
                  tooltip: l10n.clearSearch,
                  icon: const Icon(LucideIcons.x),
                  onPressed: _clear,
                ),
              ),
            },
          ),
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
        ),
      ),
    );
  }
}
