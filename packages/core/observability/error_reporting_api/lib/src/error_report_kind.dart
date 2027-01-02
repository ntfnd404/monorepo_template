/// Stable, safe classification supplied by the code that reports a failure.
///
/// Use static values for all three fields. Keep exception text and user data
/// out of identifiers, codes, and labels.
abstract interface class ErrorReportKind {
  /// Machine-readable identifier for the category.
  String get value;

  /// Diagnostic code suitable for support.
  String get code;

  /// Short human-readable description of the category.
  String get label;
}
