import 'package:flutter_math_fork/flutter_math.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// [formula], in LaTeX, set as KaTeX sets it: on a line of its own when
/// [display], wider ones then scrolling sideways, else at the size of the
/// text around it. One it can't read shows as its source, in the error
/// colour, so nothing written goes missing.
///
/// The one place the typesetter (`flutter_math_fork`) is used, so another can
/// take its place: the package has seen no release since mid-2025.
class const MathView({
  required final String formula,
  final bool display = true,

  /// The size of the text around it, for a formula within a line.
  final double? fontSize,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final math = Math.tex(
      katexCompatible(formula),
      mathStyle: display ? MathStyle.display : MathStyle.text,
      textStyle: TextStyle(color: colors.onSurface, fontSize: fontSize),
      onErrorFallback: (error) => Text(
        formula,
        style: TextStyle(
          fontFamily: appMonoFontFamily,
          fontSize: fontSize,
          color: colors.error,
        ),
      ),
    );
    if (!display) {
      return math;
    }
    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: math,
      ),
    );
  }
}

/// [latex] as KaTeX reads it: the numbered environments of LaTeX's amsmath
/// (`align`, `gather`, `alignat`, with or without a star) become their
/// aligned forms, an `equation` wrapper goes, and so do labels, tags and
/// comments, which only mean something in a whole document. Formulas copied
/// from papers and imported lessons are written that way.
String katexCompatible(String latex) => latex
    .replaceAll(RegExp(r'[ \t]*(?<!\\)%[^\n]*'), '')
    .replaceAll(RegExp(r'\\(label|tag)\{[^}]*\}'), '')
    .replaceAll(RegExp(r'\\no(number|tag)\b'), '')
    .replaceAllMapped(
      RegExp(r'\\(begin|end)\{(align|gather|alignat|equation)\*?\}'),
      (match) => switch (match[2]) {
        'align' => '\\${match[1]}{aligned}',
        'gather' => '\\${match[1]}{gathered}',
        'alignat' => '\\${match[1]}{alignedat}',
        _ => '',
      },
    );
