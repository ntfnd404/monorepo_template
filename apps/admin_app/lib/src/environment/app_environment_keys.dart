/// Keys shared by the admin application's sources, parser and validator.
abstract final class const AppEnvironmentKeys._() {
  /// The optional flavor supplied by Flutter, reserved for the build tool.
  static const flutterAppFlavor = 'FLUTTER_APP_FLAVOR';

  /// The required application profile selected at compile time.
  static const appProfile = 'APP_PROFILE';

  /// The required API endpoint, which a web deployment can override.
  static const apiUrl = 'API_URL';

  /// The optional minimum log level selected at compile time.
  static const logLevel = 'LOG_LEVEL';

  /// The required build flag controlling additional diagnostics.
  static const enableDiagnostics = 'ENABLE_DIAGNOSTICS';

  /// The required build flag permitting external error reporting.
  static const enableErrorReporting = 'ENABLE_ERROR_REPORTING';
}
