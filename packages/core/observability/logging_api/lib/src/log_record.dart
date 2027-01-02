import 'dart:collection';

import 'log_level.dart';

/// A single operational event and its immutable scalar context.
final class LogRecord {
  /// Creates a record with a UTC timestamp and a snapshot of scalar context.
  ///
  /// Callers must exclude sensitive values from messages and context.
  ///
  /// Unsupported values are ignored without conversion. A context map that
  /// throws when checked for emptiness or traversed is treated as absent.
  LogRecord({
    required this.message,
    required this.level,
    required DateTime timestamp,
    Map<String, Object?>? context,
    this.stackTrace,
  }) : timestamp = timestamp.toUtc(),
       context = _snapshot(context);

  /// The message supplied by the caller.
  final String message;

  /// The event severity.
  final LogLevel level;

  /// The UTC time the event occurred.
  final DateTime timestamp;

  /// A snapshot of scalar metadata, if present.
  final Map<String, Object?>? context;

  /// The original optional stack for permitted local debugging.
  final StackTrace? stackTrace;

  static Map<String, Object?>? _snapshot(Map<String, Object?>? context) {
    try {
      if (context == null || context.isEmpty) return null;

      final values = <String, Object?>{};
      context.forEach((key, value) {
        if (value == null || value is String || value is bool || value is int || value is double) {
          values[key] = value;
        }
      });

      return values.isEmpty ? null : UnmodifiableMapView(values);
    } on Object {
      return null;
    }
  }
}
