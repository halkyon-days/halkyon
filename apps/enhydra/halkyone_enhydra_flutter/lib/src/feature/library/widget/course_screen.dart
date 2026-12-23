import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/bloc/library_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/widget/library_widgets.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A library course's page in Explore (ADR 0038, D16): what it is, how many
/// of its lessons are done, and its lessons in order, each ticked once done
/// and opening its item as a lesson of the course.
class const CourseScreen({required final String courseId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<LibraryCubit>().state;
    final course = state.catalogue.courseById(courseId);
    return TopGradient(
      background: theme.colorScheme.surface,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          title: Text(course?.title ?? ''),
        ),
        body: course == null
            ? Center(child: Text(l10n.libraryGone))
            : Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: readableContentMaxWidth,
                  ),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      16,
                      16,
                      16 + FlushNavigationBar.coverOf(context),
                    ),
                    children: [
                      Text(
                        [
                          categoryName(
                            context,
                            state.catalogue,
                            course.category,
                          ),
                          l10n.libraryLessonsDone(
                            state.doneOf(course),
                            course.lessons.length,
                          ),
                        ].join(' · '),
                        style: theme.textTheme.labelLarge,
                      ),
                      if (course.description case final description?) ...[
                        const SizedBox(height: 12),
                        Text(description, style: theme.textTheme.bodyLarge),
                      ],
                      const SizedBox(height: 16),
                      SectionCard(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          children: [
                            for (final lesson in course.lessons)
                              if (state.catalogue.itemById(lesson.item)
                                  case final item?)
                                LibraryItemTile(
                                  item,
                                  courseId: course.id,
                                  title: lesson.title,
                                  done: state.lessonsDone.contains((
                                    course: course.id,
                                    item: item.id,
                                  )),
                                ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
