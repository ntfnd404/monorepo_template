# error_reporting

Pure Dart formatters and reporters for handling application failures
independently of operational logging. Applications choose the destination and
the level of local detail. Import `error_reporting_api` for the reporter
and failure classification contracts.

```dart
import 'package:error_reporting/error_reporting.dart';
import 'package:error_reporting_api/error_reporting_api.dart';

Future<void> example(Object error, StackTrace stack, ErrorReportKind kind) async {
  final messages = <String>[];
  final reporter = LocalErrorReporter(
    formatter: const AppErrorFormatter(DiagnosticDetail.supportOnly),
    write: messages.add,
  );
  await reporter.report(error, stack, kind: kind);
  assert(messages.single == '${kind.code} ${kind.label}');
}
```

- `LocalErrorReporter` calls a synchronous writer once. A writer failure
  completes the report with an error. Choose a trusted destination for
  diagnostics. A shared logger can forward the output to every appender.
- `AppErrorFormatter` uses stable labels and codes. Debug detail may include
  types and stack traces. Gate it by build mode and application policy.
  Custom formatters must avoid secrets. A throwing formatter falls back to
  the support label.
- `CompositeErrorReporter` starts each configured reporter and waits for
  all of them before rethrowing the first failure in registration order.
  A stalled transport can keep its future pending. Each adapter owns its
  delivery limits.
- `NoopErrorReporter` explicitly discards reports.

The caller owns error interception and passes the original error, optional
stack trace and category to the selected reporter.
