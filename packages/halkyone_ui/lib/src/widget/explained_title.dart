import 'package:halkyone_ui/src/widget/help_button.dart';
import 'package:material_ui/material_ui.dart';

/// A section's or a setting's [title] with its [HelpButton] right beside
/// it, opening [help] under the title (decided 3 Nov 2026: what explains
/// is one tap away). In [style] where given, the surrounding text's
/// otherwise, as a [ListTile]'s title; a long title wraps, the question
/// mark kept beside its end.
class const ExplainedTitle(
  final String title, {
  required final String help,
  final TextStyle? style,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Flexible(child: Text(title, style: style)),
      HelpButton(help, title: title),
    ],
  );
}
