import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:material_ui/material_ui.dart';

/// Shows what Halkyon is under which licences, where the source of
/// what this instance runs is, and whose work its dictionaries and the data
/// the app comes with are, as their licences ask; halkyone_app's About
/// ([showAppAbout]) with Learn's own parts, whose "View licenses" lists
/// every package's notice, which the BSD and MIT packages require in a
/// distributed app, the fonts' and KanjiVG's.
void showAbout(BuildContext context) => showAppAbout(
  context,
  legalese: AppLocalizations.of(context).aboutLegalese,
  children: const [_Dictionaries(), _AppData()],
);

/// Whose work the data the app comes with is: KanjiVG's strokes, whose
/// licence asks for its name and a link to it.
class const _AppData() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppLocalizations.of(context).aboutAppData),
          const SizedBox(height: 8),
          Text(
            'KanjiVG: Ulrich Apel, CC-BY-SA-3.0',
            style: theme.textTheme.bodySmall,
          ),
          SelectableText(
            'https://kanjivg.tagaini.net',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Whose work the instance's dictionaries are, each credit with its
/// licence and where it is described; nothing without dictionaries, or
/// without the instance.
class const _Dictionaries() extends StatefulWidget {
  @override
  State<_Dictionaries> createState() => _DictionariesState();
}

class _DictionariesState() extends State<_Dictionaries> {
  late final Future<List<Dictionary>> _dictionaries = _read();

  Future<List<Dictionary>> _read() async {
    try {
      return await Dependencies.of(context).dictionaries.dictionaries();
    } on Object {
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Dictionary>>(
    future: _dictionaries,
    builder: (context, snapshot) {
      final credits = {
        for (final dictionary in snapshot.data ?? const <Dictionary>[])
          ...dictionary.credits,
      };
      if (credits.isEmpty) {
        return const SizedBox.shrink();
      }
      final theme = Theme.of(context);
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppLocalizations.of(context).aboutDictionaries),
            for (final credit in credits) ...[
              const SizedBox(height: 8),
              Text(
                '${credit.name}: ${credit.by}, ${credit.license}',
                style: theme.textTheme.bodySmall,
              ),
              SelectableText(credit.url, style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      );
    },
  );
}
