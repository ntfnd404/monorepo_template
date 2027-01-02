# error_reporting_api

Pure Dart contracts for reporting a failure with its original error,
optional stack trace, and a caller-owned classification. Reporters can use
the supplied identifiers, codes, and labels to format or route reports.

```dart
import 'package:error_reporting_api/error_reporting_api.dart';

Future<void> reportFailure(
  ErrorReporter reporter,
  Object error,
  StackTrace? stackTrace,
  ErrorReportKind kind,
) => reporter.report(error, stackTrace, kind: kind);
```
