import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_search.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';

/// Search (ADR 0033, D2): the tasks every word typed is found in, open
/// ones first and the nearest date first, on the device alone, as the
/// instance reads no task (D5).
void main() {
  OpenTask task(
    String id,
    String title, {
    String description = '',
    List<String> labels = const [],
    Day? day,
    bool done = false,
  }) => (
    id: id,
    content: TaskContent(
      title: title,
      projectId: 'p',
      description: noteOf(description),
      labelIds: labels,
      date: day == null ? null : TaskDate(day),
      completedAt: done ? DateTime(2026, 11, 2) : null,
    ),
  );

  final tasks = [
    task('milk', 'Buy oat milk', labels: ['errand']),
    task('call', 'Call Anna', description: 'About the Café opening'),
    task('done', 'Buy bread', done: true),
    task('later', 'Buy stamps', day: const Day(2026, 11, 20)),
    task('soon', 'Buy flowers', day: const Day(2026, 11, 3)),
  ];
  const labels = {'errand': 'Errands'};

  List<String> found(String query) => [
    for (final task in searchTasks(tasks, query, labelNames: labels)) task.id,
  ];

  test('finds every word in the title, the description or a label, in any '
      'case and with or without accents', () {
    expect(found('anna cafe'), ['call']);
    expect(found('CAFÉ'), ['call']);
    expect(found('errands'), ['milk']);
    expect(found('oat errand'), ['milk']);
    expect(found('oat anna'), isEmpty);
  });

  test('puts the open ones first, the nearest date first, the undated after '
      'them, the done ones last', () {
    expect(found('buy'), ['soon', 'later', 'milk', 'done']);
  });

  test('finds nothing for nothing typed', () {
    expect(found(''), isEmpty);
    expect(found('   '), isEmpty);
  });

  test('folds what is typed as it folds what is searched', () {
    expect(folded('Ärger über Öl, Straße'), 'arger uber ol, strasse');
  });
}
