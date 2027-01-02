import 'dart:collection';

import 'package:logging_api/logging_api.dart';

/// Dispatches one record synchronously to a snapshot of the destinations.
///
/// Destinations run in registration order. A synchronous exception from one
/// destination leaves the others active. Nested synchronous calls are dropped.
/// Returning from [log] does not confirm that an asynchronous write succeeded.
///
/// {@category Appenders}
final class AppLogger extends LoggerBase {
  /// Creates a logger with a fixed severity threshold and optional destinations.
  ///
  /// With no [appenders], messages are discarded until [attach] adds a
  /// destination. Detaching the last destination disables output again.
  AppLogger({
    this.minLevel = LogLevel.info,
    this.includeStackTraces = false,
    Iterable<LogAppender> appenders = const [],
  }) : _appenders = LinkedHashSet<LogAppender>.identity()..addAll(appenders);

  /// The minimum severity accepted by this logger.
  final LogLevel minLevel;

  /// Whether explicitly supplied stacks are available to trusted appenders.
  final bool includeStackTraces;

  final Set<LogAppender> _appenders;
  bool _dispatching = false;

  /// Attaches a borrowed destination and returns whether it was newly added.
  bool attach(LogAppender appender) => _appenders.add(appender);

  /// Detaches a destination and returns whether it was registered.
  ///
  /// An in-progress dispatch uses its existing snapshot. The owner remains
  /// responsible for flushing and closing any resources.
  bool detach(LogAppender appender) => _appenders.remove(appender);

  @override
  void log(
    String message, {
    LogLevel level = LogLevel.info,
    Map<String, Object?>? context,
    StackTrace? stackTrace,
  }) {
    if (_dispatching || level.index < minLevel.index || _appenders.isEmpty) return;
    _dispatching = true;
    try {
      final destinations = _appenders.toList(growable: false);
      final record = LogRecord(
        message: message,
        level: level,
        timestamp: DateTime.now(),
        context: context,
        stackTrace: includeStackTraces ? stackTrace : null,
      );
      for (final appender in destinations) {
        try {
          appender.append(record);
        } on Object {
          // A destination failure cannot interrupt delivery to its peers.
        }
      }
    } finally {
      _dispatching = false;
    }
  }
}
