# Application logging API

Use `LoggerBase` as a constructor dependency in application code and feature
implementations. The composition root supplies the logger. This contract
grants write access only. Destinations and observers belong to the owner
that explicitly connects them. An implementation
can extend `LoggerBase` and implement `log` to inherit `debug`, `info` and
`warning`.

```dart
import 'package:logging_api/logging_api.dart';

final class Synchronization {
  const Synchronization(this.logger);

  final LoggerBase logger;

  void completed(int elapsedMs) =>
      logger.info('Synchronization completed.', {'elapsedMs': elapsedMs});

  void recovered(StackTrace stackTrace) => logger.log(
    'Synchronization failed. Using cached data.',
    level: LogLevel.warning,
    stackTrace: stackTrace,
  );
}
```

The optional stack is intended for controlled local debugging. Send an error
report through the application's reporting boundary when the failure needs
classification or delivery to a selected provider. Use stable descriptions and
omit tokens, request payloads, and personal data from messages and context.

`LogAppender` observes accepted `LogRecord` values synchronously.
See [logging contracts](doc/contracts.md) for delivery guarantees.
The [support journal](../../../../docs/logging.md#accepted-architecture) will
build approved events from logs and failures before retention. Persistence
and snapshot access belong to that workflow.
