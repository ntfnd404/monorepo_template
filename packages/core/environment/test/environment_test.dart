import 'package:environment/environment.dart';
import 'package:test/test.dart';

void main() {
  group('EnvironmentValues', () {
    test('trims required strings', () {
      final values = EnvironmentValues({'KEY': ' value '});
      expect(values.requireString('KEY'), 'value');
    });

    test('rejects missing and empty required strings', () {
      for (final values in [
        EnvironmentValues({}),
        EnvironmentValues({'KEY': '  '}),
      ]) {
        expect(
          () => values.requireString('KEY'),
          throwsA(isA<EnvironmentValidationException>()),
        );
      }
    });

    test('parses booleans strictly', () {
      expect(EnvironmentValues({'FLAG': 'true'}).requireBool('FLAG'), isTrue);
      expect(EnvironmentValues({'FLAG': 'false'}).requireBool('FLAG'), isFalse);
      expect(
        () => EnvironmentValues({'FLAG': 'yes'}).requireBool('FLAG'),
        throwsA(isA<EnvironmentValidationException>()),
      );
    });

    test('distinguishes missing keys from blank entries even when both read as null', () {
      final values = EnvironmentValues({'EMPTY': '', 'BLANK': '  '});
      expect(values.containsKey('MISSING'), isFalse);
      expect(values.containsKey('EMPTY'), isTrue);
      expect(values.containsKey('BLANK'), isTrue);
      for (final key in ['MISSING', 'EMPTY', 'BLANK']) {
        expect(values.optionalString(key), isNull);
        expect(values.optionalBool(key), isNull);
        expect(values.optionalUri(key), isNull);
      }
    });

    test('trims surrounding whitespace and reads booleans case-insensitively', () {
      final values = EnvironmentValues({'A': ' TRUE ', 'B': ' False ', 'COUNT': ' -2 '});
      expect(values.optionalString('B'), 'False');
      expect(values.requireBool('A'), isTrue);
      expect(values.optionalBool('A'), isTrue);
      expect(values.optionalBool('B'), isFalse);
      expect(values.requireInt('COUNT'), -2);
    });

    test('accepts relative URI references and leaves URL policy to the application', () {
      final values = EnvironmentValues({'PATH': ' /items?limit=10 '});
      final expected = Uri.parse('/items?limit=10');
      expect(values.requireUri('PATH'), expected);
      expect(values.optionalUri('PATH'), expected);
    });

    test('takes a snapshot of the input map', () {
      final raw = {'PORT': '8080', 'ENDPOINT': 'https://example.com'};
      final values = EnvironmentValues(raw);
      raw.clear();
      expect(values.requireInt('PORT'), 8080);
      expect(values.requireUri('ENDPOINT').host, 'example.com');
    });

    test('invalid input is omitted from errors and issue messages', () {
      const raw = 'http://[sensitive';
      final values = EnvironmentValues({'KEY': raw});
      final safeError = throwsA(
        isA<EnvironmentValidationException>()
            .having((error) => error.toString(), 'summary', isNot(contains(raw)))
            .having((error) => error.issues.single.key, 'key', 'KEY')
            .having((error) => error.issues.single.message, 'message', isNot(contains(raw))),
      );
      expect(() => values.requireUri('KEY'), safeError);
      expect(() => values.optionalUri('KEY'), safeError);
      expect(() => values.requireInt('KEY'), safeError);
      expect(() => values.requireBool('KEY'), safeError);
      expect(() => values.optionalBool('KEY'), safeError);
    });
  });

  group('loadEnvironment', () {
    test('reads, parses and validates fresh values on each call', () {
      final calls = <String>[];
      var port = 8000;
      int load() => loadEnvironment<int>(
        source: () {
          calls.add('source');

          return EnvironmentValues({'PORT': port.toString()});
        },
        parser: (values) {
          calls.add('parser');

          return values.requireInt('PORT');
        },
        validator: (value) {
          calls.add('validator');
          expect(value, port);

          return const [];
        },
      );
      expect(load(), 8000);
      port = 8001;
      expect(load(), 8001);
      expect(calls, ['source', 'parser', 'validator', 'source', 'parser', 'validator']);
    });

    test('propagates source and parser failures without running later steps', () {
      final failure = StateError('failed');
      expect(
        () => loadEnvironment<String>(
          source: () => throw failure,
          parser: (_) => fail('Unexpected parser call'),
          validator: (_) => fail('Unexpected validator call'),
        ),
        throwsA(same(failure)),
      );
      expect(
        () => loadEnvironment<String>(
          source: () => EnvironmentValues({}),
          parser: (_) => throw failure,
          validator: (_) => fail('Unexpected validator call'),
        ),
        throwsA(same(failure)),
      );
    });

    test('aggregates semantic validation issues in order', () {
      const issues = [
        EnvironmentValidationIssue(key: 'A', message: 'Invalid.'),
        EnvironmentValidationIssue(key: 'B', message: 'Invalid.'),
      ];
      expect(
        () => loadEnvironment<String>(
          source: () => EnvironmentValues({'VALUE': 'bad'}),
          parser: (values) => values.requireString('VALUE'),
          validator: (_) => issues,
        ),
        throwsA(isA<EnvironmentValidationException>().having((error) => error.issues, 'issues', issues)),
      );
    });

    test('propagates a validator failure even after a lazy issue was yielded', () {
      final failure = StateError('Validator failed');
      Iterable<EnvironmentValidationIssue> validate(String value) sync* {
        yield const EnvironmentValidationIssue(key: 'A', message: 'Invalid.');
        throw failure;
      }

      expect(
        () => loadEnvironment<String>(
          source: () => EnvironmentValues({'A': 'bad'}),
          parser: (values) => values.requireString('A'),
          validator: validate,
        ),
        throwsA(same(failure)),
      );
    });
  });

  group('EnvironmentValidationException', () {
    const issue = EnvironmentValidationIssue(key: 'PORT', message: 'Expected an integer.');

    test('requires at least one issue', () {
      expect(() => EnvironmentValidationException([]), throwsArgumentError);
    });

    test('preserves a read-only snapshot of the reported issues', () {
      final original = [issue];
      final error = EnvironmentValidationException(original);
      original.clear();
      expect(error.issues, [issue]);
      expect(error.issues.clear, throwsUnsupportedError);
    });

    test('keeps individual diagnostics out of the exception summary', () {
      final error = EnvironmentValidationException([issue]);
      expect(issue.toString(), 'PORT: Expected an integer.');
      expect(error.toString(), isNot(contains(issue.key)));
      expect(error.toString(), isNot(contains(issue.message)));
    });
  });
}
