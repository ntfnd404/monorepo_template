import 'error_report_kind.dart';

/// Reports one application failure with its original optional stack trace.
abstract interface class ErrorReporter {
  /// Processes [error] and its original [stackTrace] under the supplied [kind].
  ///
  /// The returned future describes this reporter's work.
  Future<void> report(
    Object error,
    StackTrace? stackTrace, {
    required ErrorReportKind kind,
  });
}
