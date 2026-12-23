import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/assistant/bloc/assistant_use_cubit.dart';
import 'package:halkyone_app/src/assistant/model/assistant_offer.dart';
import 'package:halkyone_app/src/assistant/widget/assistant_words.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// One UTC month's use of assistants, as [AssistantUseCubit] above reads
/// it (Halkyon's ADR 0021, D3 and D41): the months the instance
/// keeps to choose from, then a row per assistant, or per person and
/// assistant where [byPerson] (the operator's), with its requests, tokens
/// and cost; never what was asked.
class const AssistantUseView({
  /// The assistants' names by their IDs; an ID stands for one not named.
  required final Map<String, String> names,

  /// The currency of the cost (ISO 4217).
  required final String currency,

  /// Whether each row is a person's, named by handle.
  final bool byPerson = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final state = context.watch<AssistantUseCubit>().state;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<DateTime>(
            showSelectedIcon: false,
            segments: [
              for (final month in state.months)
                ButtonSegment(
                  value: month,
                  // The UTC month's own fields, as it is counted.
                  label: Text(DateFormat.yMMM(locale).format(month)),
                ),
            ],
            selected: {state.month},
            onSelectionChanged: (months) =>
                context.read<AssistantUseCubit>().show(months.single),
          ),
        ),
        const SizedBox(height: 8),
        if (state.loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: AppLoadingIndicator()),
          )
        else if (state.failed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.assistantProblemFailed),
            trailing: TextButton(
              onPressed: () => context.read<AssistantUseCubit>().show(),
              child: Text(l10n.tryAgain),
            ),
          )
        else if (state.use.isEmpty)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.assistantUseNone),
          )
        else
          for (final use in _sorted(state.use))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                byPerson
                    ? switch (use.handle) {
                        final handle? => '@$handle',
                        null => l10n.operatorNoHandle,
                      }
                    : _nameOf(use),
              ),
              subtitle: Text(
                [
                  if (byPerson) _nameOf(use),
                  l10n.assistantRequests(use.requests),
                  assistantAmountText(
                    context,
                    use.tokens,
                    AssistantLimitUnit.tokens,
                    currency: currency,
                  ),
                  if (use.costMicros > 0)
                    assistantAmountText(
                      context,
                      use.costMicros,
                      AssistantLimitUnit.money,
                      currency: currency,
                    ),
                ].join(' · '),
              ),
            ),
        const SizedBox(height: 8),
        Text(l10n.assistantUseKept, style: muted),
      ],
    );
  }

  String _nameOf(AssistantUse use) => names[use.assistant] ?? use.assistant;

  /// By person, then by assistant's name.
  List<AssistantUse> _sorted(List<AssistantUse> use) => [...use]
    ..sort(
      (a, b) => switch ((a.handle ?? '').compareTo(b.handle ?? '')) {
        0 => _nameOf(a).compareTo(_nameOf(b)),
        final order => order,
      },
    );
}
