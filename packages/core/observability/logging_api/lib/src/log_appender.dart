import 'log_record.dart';

/// Receives prepared operational events from a logger.
abstract interface class LogAppender {
  /// Accepts an event and optionally applies destination-specific filtering.
  ///
  /// Keeps synchronous work short. Implementations bound their pending work,
  /// handle asynchronous failures and avoid logging back into the same sink.
  /// The caller retains responsibility for the destination's lifecycle.
  void append(LogRecord record);
}
