import 'package:error_reporting/error_reporting.dart';
import 'package:test/test.dart';

import 'test_error_kind.dart';

void main() {
  test('writes only a support message synchronously without inspecting the error', () async {
    final messages = <String>[];
    final reporter = LocalErrorReporter(
      formatter: const AppErrorFormatter(DiagnosticDetail.supportOnly),
      write: messages.add,
    );
    final delivery = reporter.report(_SensitiveError(), _BrokenStack(), kind: TestErrorKind.invalidResponse);
    expect(messages, ['TEST-RESPONSE-001 Invalid response']);
    await delivery;
  });

  test('debug includes type and stack without the error message', () async {
    final messages = <String>[];
    final reporter = LocalErrorReporter(
      formatter: const AppErrorFormatter(DiagnosticDetail.debug),
      write: messages.add,
    );
    await reporter.report(
      StateError('sensitive details'),
      StackTrace.fromString('#0 main'),
      kind: TestErrorKind.unavailable,
    );
    expect(messages.single, contains('TEST-UNAVAILABLE-001 Unavailable type=StateError'));
    expect(messages.single, contains('#0 main'));
    expect(messages.single, isNot(contains('sensitive details')));
  });

  test('a broken debug formatter falls back to the safe label', () async {
    final messages = <String>[];
    final reporter = LocalErrorReporter(
      formatter: AppErrorFormatter(
        DiagnosticDetail.debug,
        customDebugFormatter: (_, _) => throw StateError('private'),
      ),
      write: messages.add,
    );
    await reporter.report(_SensitiveError(), null, kind: TestErrorKind.invalidConfiguration);
    expect(messages, ['TEST-CONFIG-001 Invalid configuration']);
  });

  test('a broken stack does not suppress the diagnostic', () {
    const formatter = AppErrorFormatter(DiagnosticDetail.debug);
    final text = formatter.format(_SensitiveError(), stackTrace: _BrokenStack(), kind: TestErrorKind.unexpected);
    expect(text, contains('<stack trace unavailable>'));
  });

  test('a synchronous writer failure fails the returned future', () async {
    final failure = StateError('sink broken');
    final reporter = LocalErrorReporter(
      formatter: const AppErrorFormatter(DiagnosticDetail.supportOnly),
      write: (_) => throw failure,
    );
    await expectLater(reporter.report(_SensitiveError(), null, kind: TestErrorKind.unexpected), throwsA(same(failure)));
  });
}

final class _SensitiveError extends Error {
  @override
  String toString() => throw StateError('Do not inspect errors');
}

final class _BrokenStack implements StackTrace {
  @override
  String toString() => throw StateError('Stack unavailable');
}
