/// Configuration profiles supported by the admin application.
enum LaunchProfile {
  /// Developer-facing build.
  dev,

  /// Pre-production validation build.
  staging,

  /// Production build.
  prod;

  /// Parses [value] ignoring case and surrounding whitespace.
  ///
  /// Returns `null` for an unsupported profile.
  static LaunchProfile? tryParse(String value) => switch (value.trim().toLowerCase()) {
    'dev' => LaunchProfile.dev,
    'staging' => LaunchProfile.staging,
    'prod' => LaunchProfile.prod,
    _ => null,
  };
}
