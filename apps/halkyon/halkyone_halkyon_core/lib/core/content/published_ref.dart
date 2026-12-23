import 'package:equatable/equatable.dart';

/// Where an item of a copy came from (ADR 0005, rule 4): the published
/// studyset ([publication], its public id), the item there (its card's,
/// note's, step's, path's, PDF's or studyset's id in the release), and the
/// release whose content the item last took ([version]). A later release
/// is taken from that one on, so what the learner changed since stays. An
/// item the author withdrew in [version] stays the learner's, [withdrawn].
final class const PublishedRef({
  required final String publication,
  required final String item,
  required final int version,
  final bool withdrawn = false,
}) with Equatable {
  /// This origin as of release [version], whose content the item took.
  PublishedRef taking(int version) =>
      PublishedRef(publication: publication, item: item, version: version);

  /// This origin with the item withdrawn in release [version].
  PublishedRef withdrawnIn(int version) => PublishedRef(
    publication: publication,
    item: item,
    version: version,
    withdrawn: true,
  );

  @override
  List<Object?> get props => [publication, item, version, withdrawn];
}

/// [ref] as content payloads store it: `{"publication", "item", "version"}`,
/// and `"withdrawn": true` for an item the author withdrew.
Map<String, Object?> publishedRefToJson(PublishedRef ref) => {
  'publication': ref.publication,
  'item': ref.item,
  'version': ref.version,
  if (ref.withdrawn) 'withdrawn': true,
};

/// The origin [json] names, as [publishedRefToJson] wrote it; null for null.
/// Throws a [FormatException] for anything else.
PublishedRef? publishedRefFromJson(Object? json) => switch (json) {
  null => null,
  {
    'publication': final String publication,
    'item': final String item,
    'version': final int version,
  }
      when version > 0 =>
    PublishedRef(
      publication: publication,
      item: item,
      version: version,
      withdrawn: json['withdrawn'] == true,
    ),
  _ => throw const FormatException('A malformed published origin.'),
};
