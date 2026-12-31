import 'environment_validation_issue.dart';

/// Indicates that environment values could not be parsed or validated.
///
/// The string representation reports only the number of [issues].
///
/// {@category validation}
final class EnvironmentValidationException implements Exception {
  /// Captures [issues] and throws [ArgumentError] if the collection is empty.
  EnvironmentValidationException(
    Iterable<EnvironmentValidationIssue> issues,
  ) : issues = List.unmodifiable(issues) {
    if (this.issues.isEmpty) {
      throw ArgumentError.value(issues, 'issues', 'Must not be empty.');
    }
  }

  /// The problems in reporting order, exposed as an unmodifiable list.
  final List<EnvironmentValidationIssue> issues;

  @override
  String toString() => 'EnvironmentValidationException(${issues.length} issue(s))';
}
