import 'dart:collection';

import 'package:app_logging/app_logging.dart';
import 'package:logging_api/logging_api.dart';
import 'package:test/test.dart';

void main() {
  test('info still delivers the message and subsequent events when context access fails', () {
    final capture = _Capture();
    AppLogger(appenders: [capture])
      ..info('first', _UnreadableContext())
      ..info('second', {'count': 2});

    expect(capture.records.map((record) => record.message), ['first', 'second']);
    expect(capture.records.first.context, isNull);
    expect(capture.records.last.context, {'count': 2});
  });

  test('enforces inclusive thresholds and each destination can further filter', () {
    for (final threshold in LogLevel.values) {
      final all = _Capture();
      final warnings = _Capture(minimum: LogLevel.warning);
      final logger = AppLogger(minLevel: threshold, appenders: [all, warnings]);
      for (final level in LogLevel.values) {
        logger.log(level.name, level: level);
      }
      expect(all.records.map((record) => record.level), LogLevel.values.skip(threshold.index));
      expect(warnings.records.single.level, LogLevel.warning);
    }
  });

  test('dispatches one record, uses identity and defers attachment changes', () {
    final first = _Capture();
    final last = _Capture();
    final next = _Capture();
    final logger = AppLogger();
    final modifier = _Callback((_) {
      logger
        ..detach(last)
        ..attach(next)
        ..info('recursive');
      throw StateError('destination failed');
    });
    expect(logger.attach(first), isTrue);
    expect(logger.attach(first), isFalse);
    logger
      ..attach(modifier)
      ..attach(last)
      ..info('first')
      ..info('second');
    expect(first.records.map((r) => r.message), ['first', 'second']);
    expect(last.records.single, same(first.records.first));
    expect(next.records.single, same(first.records.last));
  });

  test('synchronously delivers to distinct identities even when equality matches', () {
    final received = <String>[];
    final first = _EqualSink(() => received.add('first'));
    final second = _EqualSink(() => received.add('second'));
    final logger = AppLogger(appenders: [first, first, second])..info('now');
    expect(received, ['first', 'second']);
    expect(logger.detach(first), isTrue);
    expect(logger.detach(first), isFalse);
    logger.info('later');
    expect(received, ['first', 'second', 'second']);
  });

  test('discards messages while no appenders are attached and resumes on reattachment', () {
    final logger = AppLogger();
    final LoggerBase consumer = logger;
    final destination = _Capture();

    consumer.info('before');
    expect(logger.attach(destination), isTrue);
    consumer.info('first');
    expect(logger.detach(destination), isTrue);
    consumer.info('paused');
    expect(logger.attach(destination), isTrue);
    consumer.info('second');

    expect(destination.records.map((record) => record.message), ['first', 'second']);
  });

  test('only supplies explicit traces when enabled', () {
    final stack = StackTrace.current;
    final disabled = _Capture();
    final enabled = _Capture();
    AppLogger(appenders: [disabled]).log('hidden', stackTrace: stack);
    AppLogger(appenders: [enabled], includeStackTraces: true).log('visible', stackTrace: stack);
    expect(disabled.records.single.stackTrace, isNull);
    expect(enabled.records.single.stackTrace, same(stack));
  });

  test('formats developer output using the prepared record', () {
    LogRecord? formatted;
    AppLogger(
      appenders: [
        DeveloperLogAppender(
          name: 'Test',
          formatMessage: (record) {
            formatted = record;

            return record.message;
          },
        ),
      ],
    ).info('developer event', {'value': 1});
    expect(formatted?.message, 'developer event');
    expect(formatted?.context, {'value': 1});
  });
}

final class _UnreadableContext extends MapView<String, Object?> {
  _UnreadableContext() : super(const {});

  @override
  bool get isEmpty => throw StateError('unavailable');

  @override
  void forEach(void Function(String, Object?) action) => throw StateError('unavailable');
}

final class _Capture implements LogAppender {
  _Capture({this.minimum = LogLevel.debug});
  final LogLevel minimum;
  final records = <LogRecord>[];

  @override
  void append(LogRecord record) {
    if (record.level.index >= minimum.index) records.add(record);
  }
}

final class _Callback implements LogAppender {
  _Callback(this.callback);
  final void Function(LogRecord) callback;

  @override
  void append(LogRecord record) => callback(record);
}

final class _EqualSink implements LogAppender {
  _EqualSink(this.callback);

  final void Function() callback;

  @override
  void append(LogRecord record) => callback();

  @override
  bool operator ==(Object other) => other is _EqualSink;

  @override
  int get hashCode => 1;
}
