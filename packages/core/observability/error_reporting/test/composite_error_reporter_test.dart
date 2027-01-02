import 'package:error_reporting/error_reporting.dart';
import 'package:error_reporting_api/error_reporting_api.dart';
import 'package:test/test.dart';

import 'test_error_kind.dart';

final class _RecordingReporter implements ErrorReporter {
  _RecordingReporter({this.errorToThrow});

  final Error? errorToThrow;
  final reports = <(Object, StackTrace?, ErrorReportKind)>[];

  @override
  Future<void> report(
    Object error,
    StackTrace? stackTrace, {
    required ErrorReportKind kind,
  }) async {
    reports.add((error, stackTrace, kind));
    final failure = errorToThrow;
    if (failure != null) {
      throw failure;
    }
  }
}

void main() {
  group('CompositeErrorReporter', () {
    test('forwards the original error, optional stack and caller category to every reporter', () async {
      final first = _RecordingReporter();
      final second = _RecordingReporter();
      final composite = CompositeErrorReporter([first, second]);
      final error = Exception('boom');
      final stack = StackTrace.current;

      await composite.report(error, stack, kind: TestErrorKind.unavailable);
      await composite.report(error, null, kind: TestErrorKind.invalidResponse);

      for (final reporter in [first, second]) {
        expect(reporter.reports, [
          (error, stack, TestErrorKind.unavailable),
          (error, null, TestErrorKind.invalidResponse),
        ]);
      }
    });

    test('continues reporting to remaining reporters when one fails', () async {
      final failing = _RecordingReporter(errorToThrow: StateError('first failed'));
      final healthy = _RecordingReporter();
      final composite = CompositeErrorReporter([failing, healthy]);

      await expectLater(
        composite.report(
          Exception('boom'),
          null,
          kind: TestErrorKind.invalidResponse,
        ),
        throwsA(isA<StateError>()),
      );

      expect(healthy.reports.single.$3, TestErrorKind.invalidResponse);
    });

    test('invokes all reporters and rethrows first error when multiple fail', () async {
      final firstFailing = _RecordingReporter(errorToThrow: StateError('one'));
      final secondFailing = _RecordingReporter(errorToThrow: ArgumentError('two'));
      final composite = CompositeErrorReporter([firstFailing, secondFailing]);

      await expectLater(
        composite.report(
          Exception('boom'),
          null,
          kind: TestErrorKind.unexpected,
        ),
        throwsA(isA<StateError>()),
      );

      expect(firstFailing.reports.single.$3, TestErrorKind.unexpected);
      expect(secondFailing.reports.single.$3, TestErrorKind.unexpected);
    });
  });
}
