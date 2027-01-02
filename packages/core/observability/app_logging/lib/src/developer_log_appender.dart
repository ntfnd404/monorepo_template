import 'dart:developer' as developer;

import 'package:logging_api/logging_api.dart';

/// Writes operational events to the Dart developer log.
final class DeveloperLogAppender implements LogAppender {
  /// Creates a destination with a category and optional message formatter.
  const DeveloperLogAppender({
    this.name = 'Application',
    this.formatMessage,
  });

  /// The category reported to Dart tooling.
  final String name;

  /// An optional formatter for the message and context.
  final String Function(LogRecord record)? formatMessage;

  @override
  void append(LogRecord record) {
    final level = switch (record.level) {
      LogLevel.debug => 500,
      LogLevel.info => 800,
      LogLevel.warning => 900,
    };
    final context = record.context;
    final suffix = context == null ? '' : ' $context';

    developer.log(
      formatMessage?.call(record) ?? '[${record.level.name.toUpperCase()}] ${record.message}$suffix',
      name: name,
      level: level,
      time: record.timestamp,
      stackTrace: record.stackTrace,
    );
  }
}
