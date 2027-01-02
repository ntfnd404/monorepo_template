import 'package:error_reporting_api/error_reporting_api.dart';

import 'app_error_formatter.dart';

/// Formats one local diagnostic and writes it synchronously.
///
/// Pass a trusted local destination such as Flutter's `debugPrint` or a
/// console-only logger's warning method. Debug output may contain stacks.
/// Use a separate [ErrorReporter] for an asynchronous transport.
final class LocalErrorReporter implements ErrorReporter {
  /// Sends formatted messages to [write]. Writer failures fail the report.
  const LocalErrorReporter({
    required this._formatter,
    required this._write,
  });

  final AppErrorFormatter _formatter;
  final void Function(String message) _write;

  @override
  Future<void> report(
    Object error,
    StackTrace? stackTrace, {
    required ErrorReportKind kind,
  }) => Future.sync(() {
    _write(_formatter.format(error, kind: kind, stackTrace: stackTrace));
  });
}
