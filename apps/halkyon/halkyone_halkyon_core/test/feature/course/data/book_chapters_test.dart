import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/course/data/book_chapters.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:test/test.dart';

// A book is a studyset, its chapters the tags its cards have (ADR 0079, D3).
void main() {
  late StudysetRepository studysets;
  late CardRepository cards;
  late TagRepository tags;
  late BookChapters chapters;

  setUp(() {
    studysets = StudysetRepository(FakeStudysetGateway());
    cards = CardRepository(FakeCardGateway());
    tags = TagRepository(FakeTagGateway());
    chapters = BookChapters(studysets, cards, tags);
  });

  tearDown(() async {
    await tags.dispose();
    await cards.dispose();
    await studysets.dispose();
  });

  Future<String> studyset(String title, {String? parentId}) => studysets.create(
    StudysetContent(title: title, description: RichContent.empty()),
    parentId: parentId,
  );

  Future<void> card(String studysetId, List<String> tagIds) async {
    final id = await cards.create(
      studysetId,
      CardContent(
        front: RichContent.plain('front'),
        back: RichContent.plain('back'),
      ),
    );
    await tags.setTagsOf(id, tagIds.toSet());
  }

  test("a book's chapters are its cards' tags, numbered in order", () async {
    final book = await studyset('Kubernetes: Up and Running');
    final ch10 = await tags.create('Ch. 10');
    final ch2 = await tags.create('Ch. 2');
    final ch1 = await tags.create('Ch. 1');
    await card(book, [ch10]);
    await card(book, [ch2, ch1]);
    await card(book, [ch2]);

    expect(
      [for (final tag in await chapters.of(book)) tag.name],
      [
        'Ch. 1',
        'Ch. 2',
        'Ch. 10',
      ],
    );
  });

  test("its topics' cards count; others' and Jellyfin's tags don't", () async {
    final book = await studyset('Go');
    final topic = await studyset('Exercises', parentId: book);
    final other = await studyset('Rust');
    final inTopic = await tags.create('Ch. 3');
    final elsewhere = await tags.create('Ch. 9');
    final show = await tags.create('A show', fromJellyfin: true);
    await card(topic, [inTopic, show]);
    await card(other, [elsewhere]);

    expect([for (final tag in await chapters.of(book)) tag.name], ['Ch. 3']);
    expect(await chapters.of(other), hasLength(1));
  });

  test('none for a book without tagged cards, or one gone', () async {
    final book = await studyset('Empty');
    await card(book, []);
    expect(await chapters.of(book), isEmpty);
    expect(await chapters.of('gone'), isEmpty);
  });

  test('chapters compare by their numbers, then as text', () {
    final names = [
      'Part II',
      'Chapter 12',
      'chapter 3',
      'Chapter 3.10',
      'Chapter 3.2',
      'Appendix',
    ]..sort(compareChapters);
    expect(names, [
      'Appendix',
      'chapter 3',
      'Chapter 3.2',
      'Chapter 3.10',
      'Chapter 12',
      'Part II',
    ]);
  });
}
