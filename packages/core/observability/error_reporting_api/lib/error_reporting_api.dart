/// Pure Dart contracts for reporting application failures.
///
/// [ErrorReporter] receives the original failure and optional stack trace.
/// [ErrorReportKind] supplies stable identifiers, codes, and labels.
library;

export 'src/error_report_kind.dart' show ErrorReportKind;
export 'src/error_reporter.dart' show ErrorReporter;
