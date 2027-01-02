import 'dart:async';

import 'package:error_reporting_api/error_reporting_api.dart';

/// Reports failures to all configured [ErrorReporter]s concurrently.
final class CompositeErrorReporter implements ErrorReporter {
  /// Takes a snapshot of [reporters] in dispatch order.
  CompositeErrorReporter(
    Iterable<ErrorReporter> reporters,
  ) : _reporters = List<ErrorReporter>.unmodifiable(reporters);

  final List<ErrorReporter> _reporters;

  @override
  Future<void> report(
    Object error,
    StackTrace? stackTrace, {
    required ErrorReportKind kind,
  }) async {
    if (_reporters.isEmpty) {
      return;
    }

    final failures = await Future.wait(
      _reporters.map(
        (reporter) => _reportSafely(reporter, error, stackTrace, kind: kind),
      ),
    );

    final firstFailure = failures.whereType<AsyncError>().firstOrNull;
    if (firstFailure != null) {
      Error.throwWithStackTrace(firstFailure.error, firstFailure.stackTrace);
    }
  }

  Future<AsyncError?> _reportSafely(
    ErrorReporter reporter,
    Object error,
    StackTrace? stackTrace, {
    required ErrorReportKind kind,
  }) async {
    try {
      await reporter.report(error, stackTrace, kind: kind);

      return null;
    } on Object catch (e, st) {
      return AsyncError(e, st);
    }
  }
}
