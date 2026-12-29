import 'dart:js_interop';

import 'package:environment/environment.dart';

import '../app_environment_keys.dart';

@JS('window.parameters')
external JSAny? get _parameters;

/// Reads the API endpoint installed by the hosting page before Flutter starts.
///
/// Only an explicit empty object selects the compile-time URL. Throws an
/// [EnvironmentValidationException] for missing or malformed parameters.
/// The application parser and validator check the URL itself.
String? readWebApiUrl() {
  final parameters = _parameters.dartify();
  const key = AppEnvironmentKeys.apiUrl;
  if (parameters is! Map<Object?, Object?> || parameters.keys.any((name) => name != key)) {
    throw EnvironmentValidationException([
      const EnvironmentValidationIssue(
        key: 'window.parameters',
        message: 'Expected an empty object or an object containing only API_URL.',
      ),
    ]);
  }
  if (parameters.isEmpty) return null;

  final value = parameters[key];
  if (value is! String || value.trim().isEmpty) {
    throw EnvironmentValidationException([
      const EnvironmentValidationIssue(key: key, message: 'Expected a non-empty string.'),
    ]);
  }

  return value;
}
