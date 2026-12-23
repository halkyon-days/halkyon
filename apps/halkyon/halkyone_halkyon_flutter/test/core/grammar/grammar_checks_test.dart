import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_checks.dart';

import '../../support/fake_grammar_gateway.dart';

void main() {
  test('checks nothing before the instance said which languages it '
      'checks, nor where it checks none', () async {
    final none = GrammarChecks(FakeGrammarGateway(), () async => null);
    expect(none.checks('de'), isFalse);
    expect(none.languages.value, isNull, reason: 'not asked yet');

    await none.look();

    expect(none.languages.value, isEmpty);
    expect(none.checks('de'), isFalse);
    expect(none.checks(null), isFalse, reason: 'recognised: none either');
  });

  test('checks a language by its own subtag, any region or script, and '
      'recognised text where it checks any', () async {
    final checks = GrammarChecks(
      FakeGrammarGateway(),
      () async => ['de', 'en'],
    );
    await checks.look();

    expect(checks.checks('de'), isTrue);
    expect(checks.checks('de-AT'), isTrue);
    expect(checks.checks('en_GB'), isTrue);
    expect(checks.checks('ko'), isFalse);
    expect(checks.checks(null), isTrue);
    expect(checks.checks(' '), isTrue);
  });

  test('asks once, and again after a failure', () async {
    var asked = 0;
    final checks = GrammarChecks(FakeGrammarGateway(), () async {
      asked++;
      if (asked == 1) {
        throw StateError('offline');
      }
      return ['de'];
    });

    await checks.look();
    expect(checks.languages.value, isNull);
    await checks.look();
    await checks.look();

    expect(asked, 2);
    expect(checks.languages.value, {'de'});
  });
}
