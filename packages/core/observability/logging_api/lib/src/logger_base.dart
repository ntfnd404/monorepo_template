import 'package:meta/meta.dart';

import 'log_level.dart';

/// Records best-effort operational events.
///
/// Subclasses implement [log] and inherit [debug], [info], and [warning].
/// Each convenience method forwards the message and context to [log] with
/// its corresponding severity.
abstract class LoggerBase {
  /// Initializes the base of a concrete logger.
  const LoggerBase();

  /// Records a message at the supplied severity.
  ///
  /// Implementations leave [context] unchanged and contain their own output
  /// failures. Supply only data suitable for diagnostics. [stackTrace] is
  /// intended for permitted local debugging. Delivery is best effort.
  void log(
    String message, {
    LogLevel level = LogLevel.info,
    Map<String, Object?>? context,
    StackTrace? stackTrace,
  });

  /// Records diagnostic detail.
  @nonVirtual
  void debug(String message, [Map<String, Object?>? context]) => log(message, level: LogLevel.debug, context: context);

  /// Records a normal operational event.
  @nonVirtual
  void info(String message, [Map<String, Object?>? context]) => log(message, level: LogLevel.info, context: context);

  /// Records a condition that deserves attention.
  @nonVirtual
  void warning(String message, [Map<String, Object?>? context]) =>
      log(message, level: LogLevel.warning, context: context);
}
