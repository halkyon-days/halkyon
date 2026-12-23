import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/home_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/bloc/todays_practice_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/todays_practice.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/widget/start_practising.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Home's Today's practice (ADR 0082, D6): each top-level studyset with
/// practice left today, with how many scenarios, starting it on a tap.
/// Without any it shows nothing and leaves no gap, keeping the one below it
/// itself; while Home is arranged ([placeholder]) it shows its name and
/// when it appears instead, as the reading deadlines do.
class const TodaysPracticeCard({final bool placeholder = false, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      final person = PersonDependencies.of(context);
      return TodaysPracticeCubit(
        TodaysPractice(person.practice, person.studysets, person.reviews),
      )..start();
    },
    child:
        BlocBuilder<
          TodaysPracticeCubit,
          List<({Studyset studyset, int count})>?
        >(
          builder: (context, studysets) {
            final l10n = AppLocalizations.of(context);
            if (placeholder) {
              return Card(
                child: ListTile(
                  leading: const Icon(LucideIcons.terminal),
                  title: Text(l10n.homeWidgetPractice),
                  subtitle: Text(l10n.practiceHomePlaceholder),
                ),
              );
            }
            if (studysets == null || studysets.isEmpty) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: HomeCard(
                title: l10n.homeWidgetPractice,
                icon: LucideIcons.terminal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (:studyset, :count) in studysets)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: CutText(studyset.content.title, maxLines: 1),
                        subtitle: Text(l10n.practiceScenarioCount(count)),
                        trailing: const Icon(LucideIcons.play),
                        onTap: () => unawaited(
                          practiseStudyset(context, studyset.id),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
  );
}
