import 'package:environment/environment.dart';

import 'app_environment_keys.dart';
import 'models/app_environment.dart';
import 'models/launch_profile.dart';

/// Reports every policy violation in [environment].
///
/// The optional flavor must match the profile name, the API endpoint must
/// be an absolute HTTP or HTTPS URL, and production must disable diagnostics.
Iterable<EnvironmentValidationIssue> validateAppEnvironment(
  AppEnvironment environment,
) sync* {
  final flavor = environment.flavor;
  if (flavor != null && flavor != environment.profile.name) {
    yield const EnvironmentValidationIssue(
      key: AppEnvironmentKeys.appProfile,
      message: 'Build flavor and application profile do not match.',
    );
  }

  if (!_isHttpUrl(environment.apiUrl)) {
    yield const EnvironmentValidationIssue(
      key: AppEnvironmentKeys.apiUrl,
      message: 'Expected an absolute HTTP or HTTPS URL.',
    );
  }

  if (environment.profile == LaunchProfile.prod && environment.enableDiagnostics) {
    yield const EnvironmentValidationIssue(
      key: AppEnvironmentKeys.enableDiagnostics,
      message: 'Diagnostics must be disabled in production.',
    );
  }
}

bool _isHttpUrl(Uri uri) => uri.hasAuthority && uri.host.isNotEmpty && (uri.scheme == 'http' || uri.scheme == 'https');
