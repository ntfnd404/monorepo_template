import 'environment_validation_exception.dart';
import 'environment_validation_issue.dart';

/// Read-only access to raw environment values.
///
/// Readers trim whitespace before parsing. Required readers throw an
/// [EnvironmentValidationException] for missing or blank values. Optional
/// readers return `null` in those cases. Both reject malformed nonempty input.
///
/// {@category loading}
final class EnvironmentValues {
  final Map<String, String> _values;

  /// Takes a read-only snapshot of [values], independent of later map changes.
  EnvironmentValues(Map<String, String> values) : _values = Map.unmodifiable(values);

  /// Returns the trimmed, nonempty string for [key].
  String requireString(String key) {
    final value = _values[key];
    if (value == null || value.trim().isEmpty) {
      throw EnvironmentValidationException([
        EnvironmentValidationIssue(
          key: key,
          message: 'A non-empty value is required.',
        ),
      ]);
    }

    return value.trim();
  }

  /// Returns the trimmed string for [key], or `null` if missing or blank.
  String? optionalString(String key) {
    final value = _values[key];
    if (value == null || value.trim().isEmpty) return null;

    return value.trim();
  }

  /// Parses `true` or `false` for [key], ignoring case.
  bool requireBool(String key) => _parseBool(key, requireString(key));

  /// Parses [key] as [requireBool] does, returning `null` if missing or blank.
  bool? optionalBool(String key) {
    final value = optionalString(key);

    return value == null ? null : _parseBool(key, value);
  }

  bool _parseBool(String key, String value) {
    return switch (value.toLowerCase()) {
      'true' => true,
      'false' => false,
      _ => throw EnvironmentValidationException([
        EnvironmentValidationIssue(
          key: key,
          message: 'Expected true or false.',
        ),
      ]),
    };
  }

  /// Parses [key] as a URI reference, which may be relative.
  ///
  /// Check application-specific scheme and host requirements in the validator.
  Uri requireUri(String key) {
    final value = requireString(key);
    final uri = Uri.tryParse(value);
    if (uri == null) {
      throw EnvironmentValidationException([
        EnvironmentValidationIssue(
          key: key,
          message: 'Expected a valid URI.',
        ),
      ]);
    }

    return uri;
  }

  /// Parses [key] as [requireUri] does, returning `null` if missing or blank.
  Uri? optionalUri(String key) {
    final value = optionalString(key);
    if (value == null) return null;
    final uri = Uri.tryParse(value);
    if (uri == null) {
      throw EnvironmentValidationException([
        EnvironmentValidationIssue(
          key: key,
          message: 'Expected a valid URI.',
        ),
      ]);
    }

    return uri;
  }

  /// Parses [key] using [int.tryParse].
  int requireInt(String key) {
    final value = requireString(key);
    final result = int.tryParse(value);
    if (result == null) {
      throw EnvironmentValidationException([
        EnvironmentValidationIssue(
          key: key,
          message: 'Expected an integer.',
        ),
      ]);
    }

    return result;
  }

  /// Returns whether the input map contains [key], even if its value is blank.
  bool containsKey(String key) => _values.containsKey(key);
}
