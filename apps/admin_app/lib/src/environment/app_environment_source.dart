import 'package:environment/environment.dart';
import 'package:flutter/services.dart' show appFlavor;

import 'app_environment_keys.dart';
import 'web/web_environment_stub.dart' if (dart.library.js_interop) 'web/web_environment.dart';

/// Reads build settings and the optional Flutter flavor for one startup.
///
/// On the web, [readWebApiUrl] takes precedence over the compiled API URL.
/// Missing or invalid browser parameters fail the load before parsing.
EnvironmentValues readAppEnvironment() => EnvironmentValues({
  AppEnvironmentKeys.flutterAppFlavor: appFlavor ?? '',
  AppEnvironmentKeys.appProfile: const String.fromEnvironment(AppEnvironmentKeys.appProfile),
  AppEnvironmentKeys.apiUrl: readWebApiUrl() ?? const String.fromEnvironment(AppEnvironmentKeys.apiUrl),
  AppEnvironmentKeys.logLevel: const String.fromEnvironment(AppEnvironmentKeys.logLevel),
  AppEnvironmentKeys.enableDiagnostics: const String.fromEnvironment(AppEnvironmentKeys.enableDiagnostics),
  AppEnvironmentKeys.enableErrorReporting: const String.fromEnvironment(AppEnvironmentKeys.enableErrorReporting),
});
