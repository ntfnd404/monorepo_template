import 'package:error_reporting_api/error_reporting_api.dart';

/// Discards failures while preserving the strict asynchronous reporter API.
final class const NoopErrorReporter() implements ErrorReporter {
  /// Explicitly opts into discarding all routed failures.
  this;

  @override
  Future<void> report(
    Object error,
    StackTrace? stackTrace, {
    required ErrorReportKind kind,
  }) => Future<void>.value();
}
