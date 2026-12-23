import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The longest a comment may be, as the instance takes it.
const maxCommentLength = 600;

/// Asks for a comment, from [initial] when editing one: plain text, a
/// short remark. Returns it once posted; null when left.
Future<String?> writeDiscussionComment(
  BuildContext context, {
  String initial = '',
}) => showAdaptiveSheet<String>(
  context,
  builder: (context) => _CommentSheet(initial: initial),
);

class const _CommentSheet({required final String initial})
    extends StatefulWidget {
  @override
  State<_CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState() extends State<_CommentSheet> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _post() => Navigator.of(context).pop(_text.text.trim());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ready = _text.text.trim().isNotEmpty;
    return SheetScaffold(
      title: l10n.discussionComment,
      body: TextField(
        controller: _text,
        autofocus: true,
        minLines: 2,
        maxLines: 6,
        maxLength: maxCommentLength,
        buildCounter: nearLimitCounter,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          hintText: l10n.discussionCommentHint,
        ),
      ),
      footer: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: FilledButton(
          onPressed: ready ? _post : null,
          child: Text(l10n.discussionPost),
        ),
      ),
    );
  }
}
