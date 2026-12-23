import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/bloc/dictionary_updates_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_updates.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_language_scope.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
// Material's Card widget would clash with the domain's Card.
import 'package:material_ui/material_ui.dart' hide Card;

/// Says how many of [cards] are behind their dictionary (the source
/// corrected their entries since), with a way to take the corrections into
/// all of them; nothing while none are, or the instance can't be asked.
/// Once taken, says how many took them, and how many have a change of the
/// person's there too, to settle in the editor. A line below it.
class const DictionaryCorrections({required final List<Card> cards, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => DictionaryUpdatesBloc(
      DictionaryUpdates(
        Dependencies.of(context).dictionaries,
        PersonDependencies.of(context).cards,
      ),
    ),
    child: _Corrections(cards: cards),
  );
}

class const _Corrections({required final List<Card> cards})
    extends StatefulWidget {
  @override
  State<_Corrections> createState() => _CorrectionsState();
}

class _CorrectionsState() extends State<_Corrections> {
  void _check() => context.read<DictionaryUpdatesBloc>().add(
    DictionaryUpdatesEventChecked(
      widget.cards,
      StudysetLanguageScope.of(context),
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _check();
  }

  @override
  void didUpdateWidget(_Corrections oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.cards, oldWidget.cards)) {
      _check();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocConsumer<DictionaryUpdatesBloc, DictionaryUpdatesState>(
      listenWhen: (before, now) => now.outcome != null || now.failed,
      listener: (context, state) {
        final message = switch (state.outcome) {
          (:final taken, :final toSettle) => [
            l10n.dictionaryUpdatesTaken(taken),
            if (toSettle > 0) l10n.dictionaryUpdatesToSettle(toSettle),
          ].join(' '),
          null => l10n.dictionaryUpdatesFailed,
        };
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      },
      builder: (context, state) => state.behind.isEmpty
          ? const SizedBox.shrink()
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // While the corrections go in, a dash runs where the line
                // is (the developer's, 27 Nov 2026, as Proton Mail's).
                if (state.taking)
                  const LoadingDash()
                else
                  const Divider(height: 1),
                ColoredBox(
                  color: theme.colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.bookCheck,
                          size: 20,
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.dictionaryUpdatesBehind(state.behind.length),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSecondaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: state.taking
                              ? null
                              : () => context.read<DictionaryUpdatesBloc>().add(
                                  const DictionaryUpdatesEventTaken(),
                                ),
                          child: Text(l10n.dictionaryUpdatesTake),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
