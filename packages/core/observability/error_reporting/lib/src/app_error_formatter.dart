import 'package:error_reporting_api/error_reporting_api.dart';

/// Optional hook to extract safe debug details for domain-specific aggregate
/// exceptions without coupling `error_reporting` to external packages.
typedef DebugFailureFormatter = String? Function(
  Object error,
  StackTrace? stackTrace,
);

/// Local diagnostic detail policies supported by [AppErrorFormatter].
enum DiagnosticDetail {
  /// Includes runtime type and guarded stack details for local debugging.
  debug,

  /// Includes only a stable support code and static English label.
  supportOnly,
}

/// Formats an untrusted failure without evaluating its message.
final class const AppErrorFormatter(
  /// The maximum permitted local detail.
  final DiagnosticDetail detail, {

  /// Optional domain details evaluated only in debug mode.
  final DebugFailureFormatter? customDebugFormatter,
}) {
  /// Creates a formatter with an explicit diagnostic policy.
  this;

  /// Selects debug details only when [isDebugBuild] is true.
  factory AppErrorFormatter.forBuild({
    required bool isDebugBuild,
    DebugFailureFormatter? customDebugFormatter,
  }) => AppErrorFormatter(
    isDebugBuild ? DiagnosticDetail.debug : DiagnosticDetail.supportOnly,
    customDebugFormatter: customDebugFormatter,
  );

  /// Produces a local diagnostic description for [error].
  ///
  /// Never invokes [Object.toString] on the failure itself.
  String format(
    Object error, {
    required ErrorReportKind kind,
    StackTrace? stackTrace,
  }) {
    final supportDescription = '${kind.code} ${kind.label}';
    if (detail == DiagnosticDetail.supportOnly) {
      return supportDescription;
    }

    try {
      final customDetails = customDebugFormatter?.call(error, stackTrace);
      if (customDetails != null) {
        return '$supportDescription $customDetails';
      }
    } on Object {
      return supportDescription;
    }

    final typeDescription = '$supportDescription type=${error.runtimeType}';
    if (stackTrace == null) {
      return typeDescription;
    }

    return '$typeDescription\n${_formatStackTrace(stackTrace)}';
  }
}

String _formatStackTrace(StackTrace stackTrace) {
  try {
    return stackTrace.toString();
  } on Object {
    return '<stack trace unavailable>';
  }
}
