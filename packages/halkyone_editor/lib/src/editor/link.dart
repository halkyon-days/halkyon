import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:halkyone_editor/l10n/halkyone_editor_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

// Links: text marked with the address it leads to (the editor's `href`),
// opened when tapped where the text is shown. Given from the format bar's
// link button or with Ctrl+K (⌘K on a Mac), in place of the editor's own
// link menu, which shows in English only.

/// Ctrl+K (⌘K): gives the selection a link, or writes linked text at the
/// caret ([editLink]), asking in [context].
CommandShortcutEvent linkShortcut(BuildContext context) => CommandShortcutEvent(
  key: 'link',
  getDescription: () => HalkyonEditorLocalizations.of(context).formatLink,
  command: 'ctrl+k',
  macOSCommand: 'cmd+k',
  handler: (editorState) {
    if (editorState.selection == null) {
      return KeyEventResult.ignored;
    }
    unawaited(editLink(context, editorState));
    return KeyEventResult.handled;
  },
);

/// Whether all of the selection of [editorState] leads somewhere.
bool hasLink(EditorState editorState) =>
    editorState.selection != null &&
    editorState.getDeltaAttributeValueInSelection<String>(
          AppFlowyRichTextKeys.href,
        ) !=
        null;

/// Gives the text selected in [editorState] a link, asked for starting from
/// the one it has; an empty address takes it away. At a caret, asks for the
/// text as well, and writes it there linked.
Future<void> editLink(BuildContext context, EditorState editorState) async {
  final selection = editorState.selection;
  if (selection == null) {
    return;
  }
  final current = selection.isCollapsed
      ? null
      : editorState.getDeltaAttributeValueInSelection<String>(
          AppFlowyRichTextKeys.href,
        );
  final link = await showDialog<({String text, String address})>(
    context: context,
    builder: (context) => _LinkDialog(
      address: current ?? '',
      asksText: selection.isCollapsed,
    ),
  );
  editorState.selection = selection;
  if (link == null) {
    return;
  }
  final address = linkAddress(link.address);
  if (!selection.isCollapsed) {
    await editorState.formatDelta(selection, {
      AppFlowyRichTextKeys.href: address,
    });
    return;
  }
  final node = editorState.getNodeAtPath(selection.end.path);
  final text = link.text.trim();
  if (node?.delta == null || address == null || text.isEmpty) {
    return;
  }
  final transaction = editorState.transaction
    ..insertText(
      node!,
      selection.end.offset,
      text,
      attributes: {AppFlowyRichTextKeys.href: address},
    )
    ..afterSelection = Selection.collapsed(
      Position(path: node.path, offset: selection.end.offset + text.length),
    );
  await editorState.apply(transaction);
}

/// The address [typed] leads to: as typed where it names its scheme
/// (`https:`, `mailto:`…), else on the web (`https://`); null for none.
String? linkAddress(String typed) {
  final address = typed.trim();
  if (address.isEmpty) {
    return null;
  }
  final hasScheme = RegExp('^[a-zA-Z][a-zA-Z0-9+.-]*:').hasMatch(address);
  return hasScheme ? address : 'https://$address';
}

/// Asks for a link's address, and with [asksText] for the text it is on.
class const _LinkDialog({
  required final String address,
  required final bool asksText,
}) extends StatefulWidget {
  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState() extends State<_LinkDialog> {
  late final _text = TextEditingController();
  // Marked as required while empty, as it is typed.
  late final _address = TextEditingController(text: widget.address)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _text.dispose();
    _address.dispose();
    super.dispose();
  }

  void _save() =>
      Navigator.of(context).pop((text: _text.text, address: _address.text));

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonEditorLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.linkTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.asksText) ...[
            TextField(
              controller: _text,
              autofocus: true,
              maxLength: TextLimits.phrase,
              buildCounter: nearLimitCounter,
              decoration: InputDecoration(
                labelText: l10n.linkText,
                border: const OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _address,
            autofocus: !widget.asksText,
            maxLength: TextLimits.address,
            buildCounter: nearLimitCounter,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: requiredDecoration(
              context,
              InputDecoration(
                labelText: l10n.linkAddress,
                hintText: l10n.linkAddressHint,
                border: const OutlineInputBorder(),
              ),
              missing: _address.text.trim().isEmpty,
            ),
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      actions: [
        if (widget.address.isNotEmpty)
          TextButton(
            onPressed: () => Navigator.of(context).pop((text: '', address: '')),
            child: Text(l10n.linkRemove),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.linkSave)),
      ],
    );
  }
}
