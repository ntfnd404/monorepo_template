/// A configuration problem associated with a setting.
///
/// The string representation includes [key] and [message] verbatim.
/// Keep raw configuration values out of both fields.
///
/// {@category validation}
final class const EnvironmentValidationIssue({
  /// The name of the setting that failed validation.
  required final String key,

  /// The expected format or constraint, without the input value.
  required final String message,
}) {
  /// Associates a diagnostic message with a configuration key.
  this;

  @override
  String toString() => '$key: $message';
}
