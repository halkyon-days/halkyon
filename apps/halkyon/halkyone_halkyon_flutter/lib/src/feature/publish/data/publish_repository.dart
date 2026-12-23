import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/publish_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/published_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';

/// Publishing the person's studysets (ADR 0005, rule 3). The instance
/// builds each release from what it holds of the person's synced data, so
/// a release has what the device last synced; publishing lives on the
/// instance, not in the synced data, so it needs the instance to be
/// reachable. Which studysets are out on Explore the device remembers in
/// [_store], for the library to show offline too.
class PublishRepository(
  final PublishGateway _gateway,
  final PublishedStore _store, {

  /// The names of the tags the items of the studyset with the id given,
  /// and everything inside it, carry, by their ids, as this device reads
  /// them: the instance can't read them (ADR 0019, D2), so a release's tags
  /// are named with them, and no other tag's name is sent (the reading of
  /// 22 Oct); none without.
  final Future<Map<String, String>> Function(String studysetId)? _tagNames,
}) {
  final _changes = StreamController<Set<String>>.broadcast();

  /// The studysets out on Explore as last known; null until read.
  Set<String>? _published;

  /// The studysets out on Explore, by id: as last known at once, then every
  /// change, whether asked of the instance ([refreshPublished]) or made
  /// here.
  Stream<Set<String>> watchPublished() => Stream.multi((listener) async {
    final subscription = _changes.stream.listen(listener.add);
    listener
      ..onCancel = subscription.cancel
      ..add(await _known());
  });

  /// Asks the instance which of the person's studysets are out on Explore.
  Future<void> refreshPublished() async {
    await _remember(await _gateway.published());
  }

  /// The studyset [studysetId] as published; null while it never was.
  Future<Publication?> publication(String studysetId) async {
    final publication = await _gateway.publication(studysetId);
    await _rememberOne(
      studysetId,
      out: publication != null && !publication.withdrawn,
    );
    return publication;
  }

  /// The names of the tags a release of [studysetId] would send, by their
  /// ids, for the person to see before it goes (the short reading of 22
  /// Oct); none without names to give. Throws as publishing would where
  /// something in it is private.
  Future<Map<String, String>> tagNamesOf(String studysetId) async =>
      await _tagNames?.call(studysetId) ?? const {};

  /// The notes, PDFs and other files the latest release of the studyset
  /// [studysetId] holds, by id, which the next one's confirmation ticks
  /// from the start; none while it was never published.
  Future<Set<String>> releasedMaterial(String studysetId) =>
      _gateway.releasedMaterial(studysetId);

  /// Publishes the studyset [studysetId] as its next release without the
  /// notes, PDFs and other files in [leftOut], [notes] saying what changed; at the first, under the name [slug]. Explore
  /// shows [description] as its description, when given. Throws
  /// [PublishRefused] when the instance refuses, or here with
  /// [PublishProblem.tagNamesChanged] when the names of the tags it would
  /// send aren't [tagNamesShown], what the person saw ([tagNamesOf]; null
  /// where nothing was shown): the sync before publishing may have merged
  /// a link to another tag in, whose name nobody saw going (the final
  /// reading of 22 Oct).
  Future<Publication> publish(
    String studysetId, {
    required String slug,
    required String notes,
    required Map<String, String>? tagNamesShown,
    List<String> leftOut = const [],
    RichContent? description,
    List<String> releaseTags = const [],
  }) async {
    final names = await _tagNames?.call(studysetId);
    if (names != null && !mapEquals(names, tagNamesShown ?? const {})) {
      throw PublishRefused(PublishProblem.tagNamesChanged);
    }
    final publication = await _gateway.publish(
      studysetId,
      slug: slug.trim(),
      notes: notes.trim(),
      leftOut: leftOut,
      description: description,
      tagNames: names,
      releaseTags: releaseTags,
    );
    await _rememberOne(studysetId, out: true);
    return publication;
  }

  /// Gives release [version] of the published studyset [studysetId]
  /// exactly [tags], its author's names for it, each leaving whichever
  /// release carried it (the developer's, 27 Nov 2026). Throws
  /// [PublishRefused] when the instance refuses.
  Future<Publication> tagRelease(
    String studysetId,
    int version,
    List<String> tags,
  ) => _gateway.tagRelease(studysetId, version, tags);

  /// Takes the published studyset [studysetId] off Explore: nobody can add
  /// it any more, and copies get no updates; publishing it again brings it
  /// back.
  Future<Publication> withdraw(String studysetId) async {
    final publication = await _gateway.withdraw(studysetId);
    await _rememberOne(studysetId, out: false);
    return publication;
  }

  Future<void> dispose() => _changes.close();

  /// The studysets out on Explore as last known, read from [_store] the
  /// first time.
  Future<Set<String>> _known() async {
    if (_published case final published?) {
      return published;
    }
    final read = await _store.read();
    // Unless something changed while reading.
    return _published ??= read;
  }

  Future<void> _rememberOne(String studysetId, {required bool out}) async {
    final published = {...await _known()};
    if (out) {
      published.add(studysetId);
    } else {
      published.remove(studysetId);
    }
    await _remember(published);
  }

  Future<void> _remember(Set<String> published) async {
    if (setEquals(published, _published)) {
      return;
    }
    _published = published;
    // A publish may finish after the person signed out.
    if (!_changes.isClosed) {
      _changes.add(published);
    }
    await _store.write(published);
  }
}
