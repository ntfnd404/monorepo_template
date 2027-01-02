# Application logging

The composition root creates one `AppLogger` and passes it to consumers
as `LoggerBase` from `logging_api`.

```dart
import 'package:app_logging/app_logging.dart';
import 'package:logging_api/logging_api.dart';

final logger = AppLogger(appenders: const [DeveloperLogAppender()]);
final LoggerBase featureLogger = logger;

void recordCompletion() => featureLogger.info('Application started.');
```

`AppLogger()` starts with output disabled. Attach a destination to start
delivery and detach the last one to stop it. Messages sent while output is
disabled are discarded. `DeveloperLogAppender` supports a category and a
message formatter.

A logger accepts messages at or above its threshold, which defaults to
`LogLevel.info`. Destinations can apply a higher threshold. Each accepted
message goes to the currently attached destinations in order. Attaching the
same instance again has no effect. Detaching stops future dispatch and leaves
resource ownership with the caller.

See [appenders and delivery](doc/appenders.md) for a custom destination,
error isolation and resource ownership. The [production policy](../../../../docs/logging.md#production-policy)
describes planned independent thresholds for the console and support journal.
