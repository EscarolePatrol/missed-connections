import 'package:flutter_test/flutter_test.dart';

import 'package:missed_connections/core/utils/hash_utils.dart';
import 'package:missed_connections/core/utils/validators.dart';
import 'package:missed_connections/core/utils/word_filter.dart';

void main() {
  group('HashUtils', () {
    test('normalizeAnswer trims and lowercases', () {
      expect(HashUtils.normalizeAnswer('  Hello World  '), 'hello world');
    });

    test('normalizeAnswer removes leading articles', () {
      expect(HashUtils.normalizeAnswer('The red scarf'), 'red scarf');
      expect(HashUtils.normalizeAnswer('A blue hat'), 'blue hat');
      expect(HashUtils.normalizeAnswer('An orange coat'), 'orange coat');
    });

    test('normalizeAnswer collapses whitespace', () {
      expect(
          HashUtils.normalizeAnswer('red   and   blue'), 'red and blue');
    });

    test('hashAnswer produces consistent SHA-256', () {
      final hash1 = HashUtils.hashAnswer('red scarf');
      final hash2 = HashUtils.hashAnswer('  Red Scarf  ');
      expect(hash1, hash2);
      expect(hash1.length, 64); // SHA-256 hex length
    });
  });

  group('Validators', () {
    test('email rejects empty', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email(null), isNotNull);
    });

    test('email rejects invalid', () {
      expect(Validators.email('notanemail'), isNotNull);
      expect(Validators.email('a@'), isNotNull);
    });

    test('email accepts valid', () {
      expect(Validators.email('test@example.com'), isNull);
    });

    test('password rejects short', () {
      expect(Validators.password('1234567'), isNotNull);
    });

    test('password accepts 8+ chars', () {
      expect(Validators.password('12345678'), isNull);
    });

    test('description rejects over 200 chars', () {
      expect(Validators.description('a' * 201), isNotNull);
    });

    test('description accepts within limit', () {
      expect(Validators.description('A short description'), isNull);
    });
  });

  group('WordFilter', () {
    test('allows clean text', () {
      expect(WordFilter.containsBannedContent('this is great'), false);
      expect(WordFilter.containsBannedContent('I saw you at the coffee shop'), false);
      expect(WordFilter.containsBannedContent('You had a red scarf'), false);
    });

    test('detects profanity', () {
      expect(WordFilter.containsBannedContent('this is fuck'), true);
      expect(WordFilter.containsBannedContent('what the shit'), true);
      expect(WordFilter.containsBannedContent('you bastard'), true);
    });

    test('detects slurs', () {
      expect(WordFilter.containsBannedContent('you nigger'), true);
      expect(WordFilter.containsBannedContent('stupid faggot'), true);
      expect(WordFilter.containsBannedContent('retarded idea'), true);
    });

    test('detects sexual content', () {
      expect(WordFilter.containsBannedContent('send nudes'), true);
      expect(WordFilter.containsBannedContent('check my onlyfans'), true);
      expect(WordFilter.containsBannedContent('booty call'), true);
    });

    test('detects threats and self-harm', () {
      expect(WordFilter.containsBannedContent('kill yourself'), true);
      expect(WordFilter.containsBannedContent('kys'), true);
      expect(WordFilter.containsBannedContent('go commit suicide'), true);
    });

    test('detects spam patterns', () {
      expect(WordFilter.containsBannedContent('venmo me'), true);
      expect(WordFilter.containsBannedContent('click this link'), true);
      expect(WordFilter.containsBannedContent('follow my page'), true);
    });

    test('detects leetspeak evasions', () {
      expect(WordFilter.containsBannedContent('sh1t'), true);
      expect(WordFilter.containsBannedContent('n1gger'), true);
      expect(WordFilter.containsBannedContent('f4ggot'), true);
    });

    test('censors banned words', () {
      expect(
        WordFilter.censorText('this is fuck'),
        'this is ****',
      );
    });

    test('is case insensitive', () {
      expect(WordFilter.containsBannedContent('FUCK'), true);
      expect(WordFilter.containsBannedContent('Nigger'), true);
    });
  });
}
