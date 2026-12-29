import 'package:app_logging/app_logging.dart';
import 'package:environment/environment.dart';

import 'app_environment_keys.dart';
import 'models/app_environment.dart';
import 'models/launch_profile.dart';

/// Converts [values] into an [AppEnvironment] for semantic validation.
///
/// A missing or blank log level or flavor becomes `null`. Throws an
/// [EnvironmentValidationException] on the first missing required value
/// or malformed setting.
AppEnvironment parseAppEnvironment(EnvironmentValues values) {
  final profile = LaunchProfile.tryParse(
    values.requireString(AppEnvironmentKeys.appProfile),
  );
  if (profile == null) {
    throw EnvironmentValidationException([
      const EnvironmentValidationIssue(
        key: AppEnvironmentKeys.appProfile,
        message: 'Expected dev, staging or prod.',
      ),
    ]);
  }

  final logLevel = _parseLogLevel(values.optionalString(AppEnvironmentKeys.logLevel));

  return AppEnvironment(
    profile: profile,
    apiUrl: values.requireUri(AppEnvironmentKeys.apiUrl),
    enableDiagnostics: values.requireBool(AppEnvironmentKeys.enableDiagnostics),
    enableErrorReporting: values.requireBool(AppEnvironmentKeys.enableErrorReporting),
    logLevel: logLevel,
    flavor: values.optionalString(AppEnvironmentKeys.flutterAppFlavor),
  );
}

LogLevel? _parseLogLevel(String? value) {
  if (value == null) return null;

  for (final level in LogLevel.values) {
    if (level.name == value.toLowerCase()) return level;
  }

  throw EnvironmentValidationException([
    const EnvironmentValidationIssue(
      key: AppEnvironmentKeys.logLevel,
      message: 'Unsupported log level.',
    ),
  ]);
}
