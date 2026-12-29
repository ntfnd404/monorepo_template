import 'package:app_logging/app_logging.dart';

import 'launch_profile.dart';

/// Immutable startup settings for the admin application.
///
/// The application loader validates the parsed settings before returning them.
final class const AppEnvironment({
  /// The application profile, independent of Flutter's build mode.
  required final LaunchProfile profile,

  /// The absolute HTTP or HTTPS endpoint selected for this deployment.
  required final Uri apiUrl,

  /// Whether additional diagnostics are allowed outside [LaunchProfile.prod].
  required final bool enableDiagnostics,

  /// Whether errors may be sent to an external reporting service.
  required final bool enableErrorReporting,

  /// The minimum logging level, or `null` to leave the choice to the logger.
  final LogLevel? logLevel,

  /// The Flutter build flavor, or `null` for builds without a flavor.
  ///
  /// This application requires a supplied flavor to match the [profile] name.
  final String? flavor,
}) {
  /// Creates a configuration snapshot without running the application validator.
  this;
}
