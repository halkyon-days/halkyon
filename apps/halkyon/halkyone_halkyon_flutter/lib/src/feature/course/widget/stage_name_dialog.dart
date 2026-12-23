import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a stage's name (ADR 0079, A4), [current] at first, adding a
/// stage where [adding]; completes with the name, blank for none (the stage
/// then shown by its number), or with null when the person cancels.
Future<String?> askStageName(
  BuildContext context, {
  String? current,
  bool adding = false,
}) => showDialog<String>(
  context: context,
  builder: (context) => _StageNameDialog(current: current, adding: adding),
);

class const _StageNameDialog({
  required final String? current,
  required final bool adding,
}) extends StatefulWidget {
  @override
  State<_StageNameDialog> createState() => _StageNameDialogState();
}

class _StageNameDialogState() extends State<_StageNameDialog> {
  late final _name = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void save() => Navigator.of(context).pop(_name.text.trim());
    return AlertDialog(
      title: Text(
        widget.adding ? l10n.courseNewStage : l10n.courseStageRename,
      ),
      content: SizedBox(
        width: 400,
        child: TextField(
          controller: _name,
          autofocus: true,
          maxLength: TextLimits.secondary,
          buildCounter: nearLimitCounter,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l10n.courseStageName,
            hintText: l10n.courseStageNameHint,
          ),
          onSubmitted: (_) => save(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: save,
          child: Text(
            widget.adding ? l10n.courseStageAdd : l10n.courseSheetSave,
          ),
        ),
      ],
    );
  }
}
