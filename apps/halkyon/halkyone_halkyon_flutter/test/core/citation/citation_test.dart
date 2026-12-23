import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';

void main() {
  /// [source] in [style] as plain text, the italic runs marked `*so*`.
  String cite(Source source, CitationStyle style) => [
    for (final run in formatCitation(source, style))
      if (run.italic) '*${run.text}*' else run.text,
  ].join();

  const pevsner = Source(
    authors: 'Jonathan Gregory Pevsner',
    year: '2020',
    title: 'Bioinformatics and Functional Genomics',
    publisher: 'Wiley-Blackwell',
  );

  const article = Source(
    authors: 'Jane Doe',
    year: '2021',
    title: 'Spacing Effects',
    container: 'Journal of Memory',
  );

  group('a full reference', () {
    test('in APA', () {
      expect(
        cite(pevsner, CitationStyle.apa),
        'Pevsner, J. G. (2020). *Bioinformatics and Functional Genomics*. '
        'Wiley-Blackwell.',
      );
    });

    test('in MLA', () {
      expect(
        cite(pevsner, CitationStyle.mla),
        'Pevsner, Jonathan Gregory. *Bioinformatics and Functional Genomics*. '
        'Wiley-Blackwell, 2020.',
      );
    });

    test('in Chicago', () {
      expect(
        cite(pevsner, CitationStyle.chicago),
        'Pevsner, Jonathan Gregory. *Bioinformatics and Functional Genomics*. '
        'Wiley-Blackwell, 2020.',
      );
    });
  });

  group('a part of something, as an article in a journal,', () {
    test('in APA', () {
      expect(
        cite(article, CitationStyle.apa),
        'Doe, J. (2021). Spacing Effects. *Journal of Memory*.',
      );
    });

    test('in MLA', () {
      expect(
        cite(article, CitationStyle.mla),
        'Doe, Jane. “Spacing Effects.” *Journal of Memory*, 2021.',
      );
    });

    test('in Chicago', () {
      expect(
        cite(article, CitationStyle.chicago),
        'Doe, Jane. “Spacing Effects.” *Journal of Memory*, 2021.',
      );
    });

    test('with a publisher too', () {
      const chapter = Source(
        authors: 'Jane Doe',
        year: '2021',
        title: 'Spacing',
        container: 'On Memory',
        publisher: 'Press',
      );
      expect(
        cite(chapter, CitationStyle.apa),
        'Doe, J. (2021). Spacing. *On Memory*. Press.',
      );
      expect(
        cite(chapter, CitationStyle.mla),
        'Doe, Jane. “Spacing.” *On Memory*, Press, 2021.',
      );
    });
  });

  group('authors', () {
    String authors(String names, CitationStyle style) =>
        cite(Source(authors: names), style);

    test('two, in each style', () {
      const two = 'Jonathan Gregory Pevsner; Alan B Smith';
      expect(
        authors(two, CitationStyle.apa),
        'Pevsner, J. G., & Smith, A. B.',
      );
      expect(
        authors(two, CitationStyle.mla),
        'Pevsner, Jonathan Gregory, and Alan B Smith.',
      );
      expect(
        authors(two, CitationStyle.chicago),
        'Pevsner, Jonathan Gregory, and Alan B Smith.',
      );
    });

    test('one per line counts as one each', () {
      expect(
        authors('Jonathan Gregory Pevsner\nAlan B Smith', CitationStyle.apa),
        'Pevsner, J. G., & Smith, A. B.',
      );
    });

    test('three or more: MLA says et al., Chicago lists up to six', () {
      const three = 'A B Cee; D E Eff; G H Igh';
      expect(authors(three, CitationStyle.mla), 'Cee, A B, et al.');
      expect(
        authors(three, CitationStyle.chicago),
        'Cee, A B, D E Eff, and G H Igh.',
      );
      expect(
        authors(three, CitationStyle.apa),
        'Cee, A. B., Eff, D. E., & Igh, G. H.',
      );
      final six = [for (var i = 0; i < 6; i++) 'Ann Author$i'].join('; ');
      expect(authors(six, CitationStyle.chicago), endsWith('and Ann Author5.'));
      // Its 18th edition (2024): from seven on, the first three and et al.
      final seven = [for (var i = 0; i < 7; i++) 'Ann Author$i'].join('; ');
      expect(
        authors(seven, CitationStyle.chicago),
        'Author0, Ann, Ann Author1, Ann Author2, et al.',
      );
    });

    test('APA lists up to twenty, then the first nineteen and the last', () {
      final many = [for (var i = 0; i < 22; i++) 'Ann Author$i'].join('; ');
      final cited = authors(many, CitationStyle.apa);

      expect(cited, startsWith('Author0, A., Author1, A.,'));
      expect(cited, contains('Author18, A., … Author21, A.'));
      expect(cited, isNot(contains('Author19,')));
    });

    test('particles stay with the family name, suffixes after it', () {
      expect(
        authors('Martin Luther King, Jr.', CitationStyle.apa),
        'King, M. L., Jr.',
        reason: 'a comma before the suffix is no inverted name',
      );
      expect(
        authors('Ludwig van Beethoven', CitationStyle.apa),
        'van Beethoven, L.',
      );
      expect(
        authors('Martin Luther King Jr.', CitationStyle.apa),
        'King, M. L., Jr.',
      );
      expect(
        authors('Martin Luther King Jr.', CitationStyle.mla),
        'King, Martin Luther, Jr.',
      );
    });

    test('a hyphenated given name keeps its hyphen in initials', () {
      expect(authors('Jean-Paul Sartre', CitationStyle.apa), 'Sartre, J.-P.');
    });

    test('names already inverted are read as such', () {
      expect(
        authors('Pevsner, Jonathan Gregory', CitationStyle.apa),
        'Pevsner, J. G.',
      );
    });

    test('a single word is a name of its own, as an organisation', () {
      expect(authors('UNESCO', CitationStyle.apa), 'UNESCO.');
      expect(authors('Aristotle', CitationStyle.mla), 'Aristotle.');
    });

    test('names written as already cited stay as written', () {
      expect(
        authors('Doe, J., & Smith, A.', CitationStyle.apa),
        'Doe, J., & Smith, A.',
      );
      expect(
        authors('Doe, J., & Smith, A.', CitationStyle.chicago),
        'Doe, J., & Smith, A.',
        reason: 'no second period',
      );
    });
  });

  test('a book of three authors, as the settings show it, in each style', () {
    const book = Source(
      authors: 'Peter C. Brown\nHenry L. Roediger III\nMark A. McDaniel',
      year: '2014',
      title: 'Make It Stick',
      publisher: 'Belknap Press',
    );

    expect(
      cite(book, CitationStyle.apa),
      'Brown, P. C., Roediger, H. L., III, & McDaniel, M. A. (2014). '
      '*Make It Stick*. Belknap Press.',
    );
    expect(
      cite(book, CitationStyle.mla),
      'Brown, Peter C., et al. *Make It Stick*. Belknap Press, 2014.',
    );
    expect(
      cite(book, CitationStyle.chicago),
      'Brown, Peter C., Henry L. Roediger III, and Mark A. McDaniel. '
      '*Make It Stick*. Belknap Press, 2014.',
    );
  });

  group('missing parts', () {
    test('APA without a year says n.d.', () {
      expect(
        cite(
          const Source(authors: 'Jane Doe', title: 'A Work'),
          CitationStyle.apa,
        ),
        'Doe, J. (n.d.). *A Work*.',
      );
    });

    test('APA without authors puts the title first', () {
      expect(
        cite(
          const Source(title: 'A Work', year: '2020', publisher: 'Press'),
          CitationStyle.apa,
        ),
        '*A Work*. (2020). Press.',
      );
    });

    test('Chicago without a year says n.d., MLA leaves it out', () {
      const undated = Source(authors: 'Jane Doe', title: 'A Work');
      expect(cite(undated, CitationStyle.chicago), 'Doe, Jane. *A Work*. n.d.');
      expect(cite(undated, CitationStyle.mla), 'Doe, Jane. *A Work*.');
    });

    test('Chicago without a title or a container', () {
      expect(
        cite(
          const Source(authors: 'Jane Doe', year: '1999'),
          CitationStyle.chicago,
        ),
        'Doe, Jane. 1999.',
      );
    });

    test('MLA without a year ends with the container', () {
      expect(
        cite(
          const Source(
            authors: 'Jane Doe',
            title: 'An Essay',
            container: 'A Journal',
          ),
          CitationStyle.mla,
        ),
        'Doe, Jane. “An Essay.” *A Journal*.',
      );
    });

    test('a title ending in a question mark takes no period', () {
      expect(
        cite(
          const Source(authors: 'Jane Doe', year: '2001', title: 'Why Learn?'),
          CitationStyle.apa,
        ),
        'Doe, J. (2001). *Why Learn?*',
      );
      expect(
        cite(
          const Source(authors: 'Jane Doe', year: '2001', title: 'Why Learn?'),
          CitationStyle.mla,
        ),
        'Doe, Jane. *Why Learn?* 2001.',
      );
    });

    test('nothing to cite is no citation', () {
      expect(formatCitation(const Source(), CitationStyle.apa), isEmpty);
    });
  });

  group('a source', () {
    test('survives JSON, leaving out what it has not got', () {
      const source = Source(
        authors: 'Jane Doe',
        title: 'A Work',
        container: 'A Series',
        publisher: 'Press',
        isbn: '978-3-16-148410-0',
        url: 'https://example.org',
      );

      expect(source.toJson(), {
        'authors': 'Jane Doe',
        'title': 'A Work',
        'container': 'A Series',
        'publisher': 'Press',
        'isbn': '978-3-16-148410-0',
        'url': 'https://example.org',
      });
      expect(Source.fromJson(source.toJson()), source);
    });

    test('reads a number as its text, and refuses anything else', () {
      expect(
        Source.fromJson({'title': 'A Work', 'year': 2020, 'raw': 'Doe 2020'}),
        const Source(title: 'A Work', year: '2020', raw: 'Doe 2020'),
      );
      expect(() => Source.fromJson('A Work'), throwsFormatException);
      expect(
        () => Source.fromJson({'title': true}),
        throwsFormatException,
      );
    });

    test('with nothing in it is empty', () {
      expect(const Source().isEmpty, isTrue);
      expect(const Source(raw: 'Doe 2020').isEmpty, isFalse);
      expect(const Source(title: '  ').trimmed().isEmpty, isTrue);
    });
  });

  group('kinds of source', () {
    const video = Source(
      kind: SourceKind.video,
      authors: 'Tofugu',
      year: '2020',
      title: 'Learn hiragana',
      url: 'https://youtu.be/dQw4w9WgXcQ',
    );

    test('a video is cited as one, a part of YouTube', () {
      expect(
        cite(video, CitationStyle.apa),
        'Tofugu. (2020). Learn hiragana [Video]. *YouTube*.',
      );
      expect(
        cite(video, CitationStyle.mla),
        'Tofugu. “Learn hiragana.” *YouTube*, 2020.',
      );
    });

    test('a website is cited as a page of it', () {
      expect(
        cite(
          const Source(
            kind: SourceKind.website,
            title: 'Hiragana',
            container: 'Wikipedia',
            url: 'https://en.wikipedia.org/wiki/Hiragana',
          ),
          CitationStyle.apa,
        ),
        'Hiragana. (n.d.). *Wikipedia*.',
      );
    });

    test('keeps its kind in JSON, a work leaving it out, and reads a kind '
        "it doesn't know as a work", () {
      expect(video.toJson()['kind'], 'video');
      expect(Source.fromJson(video.toJson()), video);
      expect(
        const Source(title: 'A book').toJson().keys,
        isNot(contains('kind')),
      );
      expect(
        Source.fromJson({'kind': 'podcast', 'title': 'Episode 1'}).kind,
        SourceKind.work,
      );
    });
  });
}
