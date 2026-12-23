import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_text_import.dart';

void main() {
  test('one card per line, split at its first separator, so a back may '
      'hold one too', () {
    expect(parseCardLines('hola\thello\nadiós\tgood\tbye', CardSeparator.tab), [
      (front: 'hola', back: 'hello'),
      (front: 'adiós', back: 'good\tbye'),
    ]);
  });

  test('leaves out blank lines, lines without a separator and lines with '
      'an empty side, such as a header without a back', () {
    expect(
      parseCardLines(
        'Spanish vocab\n\nhola;hello\n;nothing in front\nnothing behind;\n',
        CardSeparator.semicolon,
      ),
      [(front: 'hola', back: 'hello')],
    );
  });

  test('trims both sides, and reads Windows line endings', () {
    expect(
      parseCardLines(' hola , hello \r\nsí,yes\r\n', CardSeparator.comma),
      [
        (front: 'hola', back: 'hello'),
        (front: 'sí', back: 'yes'),
      ],
    );
  });

  test('reads quoted fields as spreadsheets write them: separators inside, '
      'a doubled quote for one', () {
    expect(
      parseCardLines(
        '"hello, ""friend""",hola amigo\nthank you,"gracias, señor"',
        CardSeparator.comma,
      ),
      [
        (front: 'hello, "friend"', back: 'hola amigo'),
        (front: 'thank you', back: 'gracias, señor'),
      ],
    );
  });

  test('leaves out a line whose quoted front never closes', () {
    expect(parseCardLines('"hello,hola', CardSeparator.comma), isEmpty);
  });

  test('ignores the byte order mark spreadsheets put before UTF-8 text', () {
    expect(parseCardLines('﻿hola,hello', CardSeparator.comma), [
      (front: 'hola', back: 'hello'),
    ]);
  });

  test('a file says its separator by its name: commas for .csv, tabs for '
      'the rest', () {
    expect(CardSeparator.forFile('words.CSV'), CardSeparator.comma);
    expect(CardSeparator.forFile('words.tsv'), CardSeparator.tab);
    expect(CardSeparator.forFile('words.txt'), CardSeparator.tab);
  });

  test('a quoted field may run over several lines, and a back over '
      'several fields keeps none of their quotes', () {
    expect(
      parseCardLines(
        '"word","line one\nline two"\n"a","b","c"\nnext,one',
        CardSeparator.comma,
      ),
      [
        (front: 'word', back: 'line one\nline two'),
        (front: 'a', back: 'b,c'),
        (front: 'next', back: 'one'),
      ],
    );
  });

  test('a quote that never closes spoils only its own line', () {
    expect(
      parseCardLines('"hello,hola\nsí,yes', CardSeparator.comma),
      [(front: 'sí', back: 'yes')],
    );
  });

  test('the separator is guessed from what the lines hold: semicolons as '
      'German spreadsheets write them, whatever the name', () {
    expect(
      guessSeparator(
        'Wort;Bedeutung, mit Komma\nHaus;house',
        fileName: 'w.csv',
      ),
      CardSeparator.semicolon,
    );
    expect(
      guessSeparator('hola\thello, hi\nsí\tyes', fileName: 'w.csv'),
      CardSeparator.tab,
    );
    expect(
      guessSeparator('nothing here', fileName: 'w.csv'),
      CardSeparator.comma,
    );
  });

  test('a file is read in whichever encoding it was saved: UTF-8, UTF-16 '
      'with its mark, or Windows-1252', () {
    expect(decodeCardText(utf8.encode('Straße;street')), 'Straße;street');
    expect(
      decodeCardText([0xFF, 0xFE, 0x68, 0, 0x3B, 0, 0x42, 0x30]),
      'h;あ',
    );
    // "Café – €" as Windows-1252.
    expect(
      decodeCardText([0x43, 0x61, 0x66, 0xE9, 0x20, 0x96, 0x20, 0x80]),
      'Café – €',
    );
  });
}
