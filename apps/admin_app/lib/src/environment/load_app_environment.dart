import 'package:environment/environment.dart';

import 'app_environment_parser.dart';
import 'app_environment_source.dart';
import 'app_environment_validator.dart';
import 'models/app_environment.dart';

/// Reads, parses and validates a fresh [AppEnvironment] before Flutter binding initialization.
///
/// Pass this function to the bootstrap entry point without invoking it.
/// An [EnvironmentValidationException] reports invalid settings, including
/// missing or malformed web deployment parameters.
AppEnvironment loadAppEnvironment() => loadEnvironment<AppEnvironment>(
  source: readAppEnvironment,
  parser: parseAppEnvironment,
  validator: validateAppEnvironment,
);
