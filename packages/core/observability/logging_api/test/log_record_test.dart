import 'dart:collection';

import 'package:logging_api/logging_api.dart';
import 'package:test/test.dart';

void main() {
  test('snapshots scalar fields and preserves the original stack and instant', () {
    final context = <String, Object?>{
      'count': 1,
      'enabled': true,
      'name': 'chat',
      'ratio': 0.5,
      'empty': null,
      'unsupported': _Unprintable(),
      'nested': [1],
    };
    final stack = StackTrace.current;
    final time = DateTime(2026, 12, 30, 12);
    final record = LogRecord(
      message: 'event',
      level: LogLevel.info,
      timestamp: time,
      context: context,
      stackTrace: stack,
    );
    context['count'] = 2;

    expect(record.context, {'count': 1, 'enabled': true, 'name': 'chat', 'ratio': 0.5, 'empty': null});
    expect(() => record.context!['changed'] = 1, throwsUnsupportedError);
    expect(record.stackTrace, same(stack));
    expect(record.timestamp, time.toUtc());
    expect(record.timestamp.isUtc, isTrue);
  });

  test('drops unreadable context while retaining the message', () {
    final record = LogRecord(
      message: 'event',
      level: LogLevel.info,
      timestamp: DateTime.utc(2026),
      context: _Unreadable(),
    );
    expect(record.context, isNull);
    expect(record.message, 'event');
  });

  test('discards a partial snapshot when a later entry cannot be read', () {
    final context = <String, Object>{'first': 1, 'second': 'invalid'}.cast<String, int>();
    final record = LogRecord(message: 'event', level: LogLevel.info, timestamp: DateTime.utc(2026), context: context);
    expect(record.context, isNull);
  });

  test('treats empty and fully filtered contexts as absent', () {
    for (final context in [
      <String, Object?>{},
      {'unsupported': _Unprintable()},
    ]) {
      final record = LogRecord(message: 'event', level: LogLevel.info, timestamp: DateTime.utc(2026), context: context);
      expect(record.context, isNull);
    }
  });

  test('skips traversal for an empty context', () {
    final context = _EmptyContext();

    final record = LogRecord(message: 'event', level: LogLevel.info, timestamp: DateTime.utc(2026), context: context);

    expect(record.context, isNull);
    expect(context.wasTraversed, isFalse);
  });

  test('convenience methods delegate to an independent implementation', () {
    final logger = _Logger()
      ..log('default')
      ..debug('debug')
      ..info('info', {'key': 'value'})
      ..warning('warning');
    expect(logger.levels, [LogLevel.info, LogLevel.debug, LogLevel.info, LogLevel.warning]);
    expect(logger.infoContext, {'key': 'value'});
  });
}

final class _Logger extends LoggerBase {
  final levels = <LogLevel>[];
  Map<String, Object?>? infoContext;

  @override
  void log(String message, {LogLevel level = LogLevel.info, Map<String, Object?>? context, StackTrace? stackTrace}) {
    levels.add(level);
    if (context != null) infoContext = context;
  }
}

final class _Unprintable {
  @override
  String toString() => throw StateError('Unexpected conversion');
}

final class _EmptyContext extends MapView<String, Object?> {
  _EmptyContext() : super(const {});

  bool wasTraversed = false;

  @override
  void forEach(void Function(String, Object?) action) {
    wasTraversed = true;
    super.forEach(action);
  }
}

final class _Unreadable extends MapBase<String, Object?> {
  @override
  Object? operator [](Object? key) => throw UnsupportedError('read');
  @override
  void operator []=(String key, Object? value) => throw UnsupportedError('write');
  @override
  void clear() => throw UnsupportedError('clear');
  @override
  Iterable<String> get keys => throw UnsupportedError('keys');
  @override
  Object? remove(Object? key) => throw UnsupportedError('remove');
}
