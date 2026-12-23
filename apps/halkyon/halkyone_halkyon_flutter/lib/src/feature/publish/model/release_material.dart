import 'package:equatable/equatable.dart';

/// The kinds of material a person confirms before it is published (ADR
/// 0044, D8), in the order listed; cards and learning paths always go.
enum MaterialKind() {
  note,
  pdf,

  /// A file other than a PDF (Markdown).
  file,

  /// A web source, published as its title and address alone (Halkyon's ADR
  /// 0047, D8).
  web,
}

/// A note, PDF or other file of the studyset or one inside it, [title] as
/// the library shows it, in the studyset [studysetId].
final class const MaterialItem({
  required final String id,
  required final MaterialKind kind,
  required final String title,
  required final String studysetId,
}) with Equatable {
  @override
  List<Object?> get props => [id, kind, title, studysetId];
}

/// Which of [items] go with the release: those [ticked] (ADR 0044, D9).
final class const MaterialChoice({
  required final List<MaterialItem> items,
  required final Set<String> ticked,
}) with Equatable {
  /// Nothing ticked at first but what the latest release held already,
  /// [released]: what is out stays out unless the person takes it back.
  factory initial(List<MaterialItem> items, Set<String> released) =>
      MaterialChoice(
        items: items,
        ticked: {
          for (final item in items)
            if (released.contains(item.id)) item.id,
        },
      );

  /// The items of [kind], in the order listed.
  List<MaterialItem> of(MaterialKind kind) => [
    for (final item in items)
      if (item.kind == kind) item,
  ];

  /// Whether every item of [kind] is ticked: true for all, false for none,
  /// null for some.
  bool? allOf(MaterialKind kind) {
    final ofKind = of(kind);
    final count = ofKind.where((item) => ticked.contains(item.id)).length;
    return count == ofKind.length
        ? true
        : count == 0
        ? false
        : null;
  }

  /// This choice with every item of [kind] ticked, or none of them.
  MaterialChoice withKind(MaterialKind kind, {required bool ticked}) {
    final ids = {for (final item in of(kind)) item.id};
    return _with(
      ticked ? {...this.ticked, ...ids} : this.ticked.difference(ids),
    );
  }

  /// This choice with [id] ticked if it wasn't, and not if it was.
  MaterialChoice toggled(String id) => _with(
    ticked.contains(id) ? ticked.difference({id}) : {...ticked, id},
  );

  /// Every item ticked but [id], of every kind.
  MaterialChoice allBut(String id) => _with({
    for (final item in items)
      if (item.id != id) item.id,
  });

  /// Only [id] ticked, of every kind.
  MaterialChoice onlyThis(String id) => _with({id});

  /// The items that stay out of the release.
  List<String> get leftOut => [
    for (final item in items)
      if (!ticked.contains(item.id)) item.id,
  ];

  MaterialChoice _with(Set<String> ticked) =>
      MaterialChoice(items: items, ticked: ticked);

  @override
  List<Object?> get props => [items, ticked];
}
