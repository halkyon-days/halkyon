import 'package:equatable/equatable.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';

/// What a learning path says about itself: its title, a secondary title (a
/// translation, say) and a description.
final class const LearningPathContent({
  /// The title; never blank once saved.
  required final String title,

  /// A secondary title, e.g. the title in the language learned; null without.
  final String? secondaryTitle,

  /// What the path is about, as rich text.
  required final RichContent description,

  /// Where it came from, in a copy of a published studyset; null for a path
  /// of the person's own.
  final PublishedRef? published,
}) with Equatable {
  /// A path called [title], with nothing else yet.
  factory titled(String title) =>
      LearningPathContent(title: title, description: RichContent.empty());

  /// This content with [secondaryTitle] as its secondary title.
  LearningPathContent withSecondaryTitle(String? secondaryTitle) =>
      LearningPathContent(
        title: title,
        secondaryTitle: secondaryTitle,
        description: description,
        published: published,
      );

  /// This content as it is stored: titles without surrounding spaces, a
  /// blank secondary title none.
  LearningPathContent get normalized {
    final secondary = secondaryTitle?.trim();
    return LearningPathContent(
      title: title.trim(),
      secondaryTitle: secondary == null || secondary.isEmpty ? null : secondary,
      description: description,
      published: published,
    );
  }

  @override
  List<Object?> get props => [title, secondaryTitle, description, published];
}

/// A learning path: one lesson of a studyset, an ordered sequence of steps.
final class const LearningPath({
  /// A UUID v7, made on the device that created it.
  required final String id,

  /// The studyset it belongs to.
  required final String studysetId,

  /// Where it stands among the studyset's paths: a fractional index.
  required final String position,

  /// What it says about itself.
  required final LearningPathContent content,
}) with Equatable {
  @override
  List<Object?> get props => [id, studysetId, position, content];
}
