/// Privacy-safe failure formatting and built-in reporter implementations.
///
/// [AppErrorFormatter] controls whether reports include debug details.
/// [LocalErrorReporter] writes locally, [CompositeErrorReporter] dispatches
/// to multiple reporters, and [NoopErrorReporter] discards reports.
///
/// Import `package:error_reporting_api/error_reporting_api.dart` for the
/// reporter and failure classification contracts.
library;

export 'src/app_error_formatter.dart' show DebugFailureFormatter, DiagnosticDetail, AppErrorFormatter;
export 'src/composite_error_reporter.dart' show CompositeErrorReporter;
export 'src/local_error_reporter.dart' show LocalErrorReporter;
export 'src/noop_error_reporter.dart' show NoopErrorReporter;
