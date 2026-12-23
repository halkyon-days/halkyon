import 'package:equatable/equatable.dart';

/// What a dream may be marked as (ADR 0038, D14), each optional: their
/// names are kept in its payload, so never renamed once released.
enum DreamMark() {
  /// The dreamer knew they dreamt.
  lucid,

  /// A frightening one.
  nightmare,

  /// One dreamt before.
  recurring,
}

/// How the person felt on waking (D14): their names are kept in a dream's
/// payload, so never renamed once released.
enum WakingMood() {
  glad,
  calm,
  puzzled,
  sad,
  uneasy,
}

/// The best clarity a dream can be given; the least is 1.
const maxClarity = 5;

/// A dream the person wrote down (ADR 0038, D14): the [night] it belongs
/// to, as the date of the morning after it (midnight UTC, as every day the
/// app counts), its [title] (empty where none) and [text], its [marks], how
/// clearly it was remembered (1 to [maxClarity], or none), the mood on
/// waking, free [labels] (people, places, themes) and when it was first
/// written (UTC). All of it sealed: the instance sees only that it exists.
final class const Dream({
  required final DateTime night,
  final String title = '',
  required final String text,
  final Set<DreamMark> marks = const {},
  final int? clarity,
  final WakingMood? mood,
  final List<String> labels = const [],
  required final DateTime writtenAt,
}) with Equatable {
  /// Whether it carries [mark].
  bool has(DreamMark mark) => marks.contains(mark);

  Dream copyWith({
    DateTime? night,
    String? title,
    String? text,
    Set<DreamMark>? marks,
    int? Function()? clarity,
    WakingMood? Function()? mood,
    List<String>? labels,
  }) => Dream(
    night: night ?? this.night,
    title: title ?? this.title,
    text: text ?? this.text,
    marks: marks ?? this.marks,
    clarity: clarity != null ? clarity() : this.clarity,
    mood: mood != null ? mood() : this.mood,
    labels: labels ?? this.labels,
    writtenAt: writtenAt,
  );

  @override
  List<Object?> get props => [
    night,
    title,
    text,
    marks,
    clarity,
    mood,
    labels,
    writtenAt,
  ];
}

/// A dream as kept: its row's ID and what it holds.
typedef StoredDream = ({String id, Dream dream});
