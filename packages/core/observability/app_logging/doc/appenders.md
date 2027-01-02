# Appenders and delivery

The composition root creates a single `AppLogger` and lends it to features as
`LoggerBase`. The app chooses the severity threshold and which destinations
may receive explicit stacks. Every attached destination must be trusted with
the records it receives. To replace the entire logger, extend `LoggerBase`
and adapt the application's composition code to the new implementation.

## Dispatch

The logger filters by severity before constructing a record. With no
destinations it discards calls. Each accepted call captures one UTC record
and visits a snapshot in attachment order. Each object identity is unique,
even when two appenders compare equal. Changes to the set take effect on the
next call. A throwing destination cannot interrupt the rest of the snapshot.
Nested synchronous calls are dropped. Avoid asynchronous feedback into the
same logger as well.

An appender can apply a stricter threshold. Keep synchronous work short.
An asynchronous destination owns its queue, overflow policy and error handling.
Completion of a logging call only confirms that synchronous dispatch finished.

## Attaching a destination

```dart
import 'package:app_logging/app_logging.dart';
import 'package:logging_api/logging_api.dart';

final class WarningAppender implements LogAppender {
  const WarningAppender(this.receive);

  final void Function(LogRecord record) receive;

  @override
  void append(LogRecord record) {
    if (record.level == LogLevel.warning) receive(record);
  }
}

void recordWarning(AppLogger logger, void Function(LogRecord) receive) {
  final warnings = WarningAppender(receive);
  logger.attach(warnings);
  try {
    logger.warning('Using cached data.');
  } finally {
    logger.detach(warnings);
  }
}
```

The owner stops intake and detaches the destination before draining its
queue. A dispatch already in progress can still call the detached destination.
Wait for active work even if a write fails. The logger never closes borrowed
objects. Only the resource owner may close a shared database.

A future live inspector can receive a separate filtered stream from a dedicated
appender. Define access, cancellation, buffering and replay before exposing
such a stream. Features only need the write contract. Use feature contracts
for application behavior.
