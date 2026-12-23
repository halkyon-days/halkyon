import 'package:equatable/equatable.dart';

/// The messages this package speaks, raised when an ask is added or changes
/// what it means.
const messagesVersion = 1;

/// How a learner found a scenario they solved; *Again* is for seeing the way
/// ([AskWay]).
enum SolvedRating() {
  /// Solved, with effort.
  hard,

  /// Solved.
  good,

  /// Solved at once.
  easy,
}

/// Why Halkyon doesn't do what was asked.
enum LinkRefusal() {
  /// An ask it doesn't know, or can't read: a newer extension's.
  unknown,

  /// What the ask names isn't there any more.
  gone,

  /// It failed; asking again may work.
  failed,
}

/// What the extension asks of Halkyon.
sealed class const PracticeAsk() with Equatable {
  /// The ask [json] holds; null for one this version doesn't know or can't
  /// read.
  static PracticeAsk? of(Map<String, Object?> json) => switch (json) {
    {'ask': 'hello', 'editor': final String editor} => AskHello(editor),
    {'ask': 'today'} => const AskToday(),
    {
      'ask': 'next',
      'studyset': final String studysetId,
      'done': final List<Object?> done,
    } =>
      AskNext(
        studysetId,
        done: {...done.whereType<String>()},
        environmentId: switch (json['environment']) {
          final String id => id,
          _ => null,
        },
      ),
    {
      'ask': 'way',
      'scenario': final String scenarioId,
      'at': final int at,
      'duration': final int duration,
    }
        when duration >= 0 =>
      AskWay(
        scenarioId,
        at: _time(at),
        took: Duration(milliseconds: duration),
      ),
    {
      'ask': 'rate',
      'scenario': final String scenarioId,
      'rating': final String rating,
      'at': final int at,
      'duration': final int duration,
    }
        when duration >= 0 &&
            SolvedRating.values.any((r) => r.name == rating) =>
      AskRate(
        scenarioId,
        SolvedRating.values.byName(rating),
        at: _time(at),
        took: Duration(milliseconds: duration),
      ),
    {
      'ask': 'undo',
      'scenario': final String scenarioId,
      'at': final int at,
    } =>
      AskUndo(scenarioId, at: _time(at)),
    {'ask': 'environments'} => const AskEnvironments(),
    _ => null,
  };

  /// This as it is sent.
  Map<String, Object?> toJson();

  static DateTime _time(int at) =>
      DateTime.fromMillisecondsSinceEpoch(at, isUtc: true);
}

/// Whether Halkyon is there, and what it speaks; [editor] is the name the
/// pairing shows in Halkyon (VSCodium). Answered by a [HelloAnswer].
final class const AskHello(final String editor) extends PracticeAsk {
  @override
  Map<String, Object?> toJson() => {'ask': 'hello', 'editor': editor};

  @override
  List<Object?> get props => [editor];
}

/// The studysets with practice left today. Answered by a [TodayAnswer].
final class const AskToday() extends PracticeAsk {
  @override
  Map<String, Object?> toJson() => {'ask': 'today'};

  @override
  List<Object?> get props => const [];
}

/// The next scenario of today's practice over [studysetId] and its topics,
/// without those [done] in the session, one in [environmentId] first, whose
/// VM runs already. Answered by a [NextAnswer].
final class const AskNext(
  final String studysetId, {
  final Set<String> done = const {},
  final String? environmentId,
}) extends PracticeAsk {
  @override
  Map<String, Object?> toJson() => {
    'ask': 'next',
    'studyset': studysetId,
    'done': [...done],
    'environment': ?environmentId,
  };

  @override
  List<Object?> get props => [studysetId, done, environmentId];
}

/// The way to solve [scenarioId], which rates it *Again* [at] that moment,
/// after it [took] that long; asked twice with the same [at], once. Answered
/// by a [WayAnswer].
final class const AskWay(
  final String scenarioId, {
  required final DateTime at,
  required final Duration took,
}) extends PracticeAsk {
  @override
  Map<String, Object?> toJson() => {
    'ask': 'way',
    'scenario': scenarioId,
    'at': at.millisecondsSinceEpoch,
    'duration': took.inMilliseconds,
  };

  @override
  List<Object?> get props => [scenarioId, at, took];
}

/// Rates [scenarioId], solved, [at] that moment after it [took] that long;
/// asked twice with the same [at], once. Answered by a [DoneAnswer].
final class const AskRate(
  final String scenarioId,
  final SolvedRating rating, {
  required final DateTime at,
  required final Duration took,
}) extends PracticeAsk {
  @override
  Map<String, Object?> toJson() => {
    'ask': 'rate',
    'scenario': scenarioId,
    'rating': rating.name,
    'at': at.millisecondsSinceEpoch,
    'duration': took.inMilliseconds,
  };

  @override
  List<Object?> get props => [scenarioId, rating, at, took];
}

/// Takes back the rating of [scenarioId] made [at] that moment. Answered by
/// a [DoneAnswer].
final class const AskUndo(
  final String scenarioId, {
  required final DateTime at,
}) extends PracticeAsk {
  @override
  Map<String, Object?> toJson() => {
    'ask': 'undo',
    'scenario': scenarioId,
    'at': at.millisecondsSinceEpoch,
  };

  @override
  List<Object?> get props => [scenarioId, at];
}

/// Every environment there is, so that VMs of those gone can be removed.
/// Answered by an [EnvironmentsAnswer].
final class const AskEnvironments() extends PracticeAsk {
  @override
  Map<String, Object?> toJson() => {'ask': 'environments'};

  @override
  List<Object?> get props => const [];
}

/// What Halkyon answers. Each ask has an answer of its own, read by its
/// `of`, which gives null for what isn't one; a [RefusedAnswer] may come in
/// place of any.
sealed class const PracticeAnswer() with Equatable {
  /// This as it is sent.
  Map<String, Object?> toJson();
}

/// Why Halkyon doesn't do it.
final class const RefusedAnswer(final LinkRefusal reason)
    extends PracticeAnswer {
  /// The refusal [json] holds; null where it is an answer.
  static RefusedAnswer? of(Map<String, Object?> json) =>
      switch (json['refused']) {
        final String reason => RefusedAnswer(
          LinkRefusal.values.asNameMap()[reason] ?? LinkRefusal.failed,
        ),
        _ => null,
      };

  @override
  Map<String, Object?> toJson() => {'refused': reason.name};

  @override
  List<Object?> get props => [reason];
}

/// It is done: a rating kept or taken back.
final class const DoneAnswer() extends PracticeAnswer {
  static DoneAnswer? of(Map<String, Object?> json) =>
      json['done'] == true ? const DoneAnswer() : null;

  @override
  Map<String, Object?> toJson() => {'done': true};

  @override
  List<Object?> get props => const [];
}

/// Halkyon's [app] version, and the [messages] it speaks.
final class const HelloAnswer({
  required final String app,
  required final int messages,
}) extends PracticeAnswer {
  static HelloAnswer? of(Map<String, Object?> json) => switch (json) {
    {'app': final String app, 'messages': final int messages} => HelloAnswer(
      app: app,
      messages: messages,
    ),
    _ => null,
  };

  @override
  Map<String, Object?> toJson() => {'app': app, 'messages': messages};

  @override
  List<Object?> get props => [app, messages];
}

/// A studyset with [count] scenarios left today.
final class const StudysetToday({
  required final String id,
  required final String title,
  required final int count,
}) with Equatable {
  @override
  List<Object?> get props => [id, title, count];
}

/// The studysets with practice left today, in the Library's order.
final class const TodayAnswer(final List<StudysetToday> studysets)
    extends PracticeAnswer {
  static TodayAnswer? of(Map<String, Object?> json) =>
      switch (json['studysets']) {
        final List<Object?> studysets => TodayAnswer([
          for (final studyset in studysets)
            if (studyset case {
              'id': final String id,
              'title': final String title,
              'count': final int count,
            })
              StudysetToday(id: id, title: title, count: count),
        ]),
        _ => null,
      };

  @override
  Map<String, Object?> toJson() => {
    'studysets': [
      for (final studyset in studysets)
        {
          'id': studyset.id,
          'title': studyset.title,
          'count': studyset.count,
        },
    ],
  };

  @override
  List<Object?> get props => [studysets];
}

/// The VM a scenario runs in, as its author describes it.
final class const LinkEnvironment({
  required final String id,
  required final String title,
  required final String release,
  required final int cpus,
  required final int memoryMb,
  required final int diskGb,
  required final String cloudInit,

  /// Whether each scenario starts in the VM as it was launched.
  final bool freshVm = false,
}) with Equatable {
  static LinkEnvironment? of(Object? json) => switch (json) {
    {
      'id': final String id,
      'title': final String title,
      'release': final String release,
      'cpus': final int cpus,
      'memoryMb': final int memoryMb,
      'diskGb': final int diskGb,
      'cloudInit': final String cloudInit,
    } =>
      LinkEnvironment(
        id: id,
        title: title,
        release: release,
        cpus: cpus,
        memoryMb: memoryMb,
        diskGb: diskGb,
        cloudInit: cloudInit,
        freshVm: json['freshVm'] == true,
      ),
    _ => null,
  };

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'release': release,
    'cpus': cpus,
    'memoryMb': memoryMb,
    'diskGb': diskGb,
    'cloudInit': cloudInit,
    'freshVm': freshVm,
  };

  @override
  List<Object?> get props => [
    id,
    title,
    release,
    cpus,
    memoryMb,
    diskGb,
    cloudInit,
    freshVm,
  ];
}

/// A scenario to practise; its texts are Markdown. Its solution is never
/// here: [hasWay] says whether there is one to ask for ([AskWay]).
final class const LinkScenario({
  required final String id,
  required final String title,
  required final String task,
  required final String setup,
  required final String check,
  required final List<String> hints,
  required final bool hasWay,
  required final LinkEnvironment environment,
}) with Equatable {
  static LinkScenario? of(Object? json) => switch (json) {
    {
      'id': final String id,
      'title': final String title,
      'task': final String task,
      'setup': final String setup,
      'check': final String check,
      'hints': final List<Object?> hints,
      'hasWay': final bool hasWay,
      'environment': final Object environment,
    } =>
      switch (LinkEnvironment.of(environment)) {
        final environment? => LinkScenario(
          id: id,
          title: title,
          task: task,
          setup: setup,
          check: check,
          hints: [...hints.whereType<String>()],
          hasWay: hasWay,
          environment: environment,
        ),
        null => null,
      },
    _ => null,
  };

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'task': task,
    'setup': setup,
    'check': check,
    'hints': hints,
    'hasWay': hasWay,
    'environment': environment.toJson(),
  };

  @override
  List<Object?> get props => [
    id,
    title,
    task,
    setup,
    check,
    hints,
    hasWay,
    environment,
  ];
}

/// The next [scenario], and how many are [left] with it; none once today's
/// practice is done.
final class const NextAnswer({
  required final LinkScenario? scenario,
  required final int left,
}) extends PracticeAnswer {
  static NextAnswer? of(Map<String, Object?> json) => switch (json) {
    {'left': 0} => const NextAnswer(scenario: null, left: 0),
    {'left': final int left, 'scenario': final Object scenario} =>
      switch (LinkScenario.of(scenario)) {
        final scenario? => NextAnswer(scenario: scenario, left: left),
        null => null,
      },
    _ => null,
  };

  @override
  Map<String, Object?> toJson() => {
    'left': left,
    'scenario': ?scenario?.toJson(),
  };

  @override
  List<Object?> get props => [scenario, left];
}

/// The way to solve a scenario, as Markdown; null where its author wrote
/// none.
final class const WayAnswer(final String? way) extends PracticeAnswer {
  static WayAnswer? of(Map<String, Object?> json) => switch (json) {
    {'way': final String? way} => WayAnswer(way),
    _ => null,
  };

  @override
  Map<String, Object?> toJson() => {'way': way};

  @override
  List<Object?> get props => [way];
}

/// The environments there are, by id, each with its title.
final class const EnvironmentsAnswer(final Map<String, String> titles)
    extends PracticeAnswer {
  static EnvironmentsAnswer? of(Map<String, Object?> json) =>
      switch (json['environments']) {
        final Map<String, Object?> environments => EnvironmentsAnswer({
          for (final MapEntry(:key, :value) in environments.entries)
            if (value is String) key: value,
        }),
        _ => null,
      };

  @override
  Map<String, Object?> toJson() => {'environments': titles};

  @override
  List<Object?> get props => [titles];
}
