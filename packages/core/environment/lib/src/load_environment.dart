import 'environment_validation_exception.dart';
import 'environment_validation_issue.dart';
import 'environment_values.dart';

/// Supplies raw values for one environment load.
///
/// {@category loading}
typedef EnvironmentSource = EnvironmentValues Function();

/// Converts raw values into the application's configuration type.
///
/// {@category loading}
typedef EnvironmentParser<T extends Object> = T Function(EnvironmentValues values);

/// Reports semantic constraints violated by a parsed configuration.
///
/// Returns an empty iterable when the configuration is valid.
///
/// {@category validation}
typedef EnvironmentValidator<T extends Object> = Iterable<EnvironmentValidationIssue> Function(T environment);

/// Reads [source] on every call and returns the configuration produced by [parser].
///
/// Runs [validator] only after parsing succeeds. Throws a single
/// [EnvironmentValidationException] containing all reported issues in order.
/// Exceptions thrown by callbacks or while iterating the issues propagate unchanged.
///
/// {@category loading}
T loadEnvironment<T extends Object>({
  required EnvironmentSource source,
  required EnvironmentParser<T> parser,
  required EnvironmentValidator<T> validator,
}) {
  final environment = parser(source());
  final issues = validator(environment).toList(growable: false);
  if (issues.isNotEmpty) {
    throw EnvironmentValidationException(issues);
  }

  return environment;
}
