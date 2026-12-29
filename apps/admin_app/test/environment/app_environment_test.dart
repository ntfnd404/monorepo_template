@TestOn('vm')
library;

import 'dart:io';

import 'package:admin_app/src/environment/app_environment_keys.dart';
import 'package:admin_app/src/environment/app_environment_parser.dart';
import 'package:admin_app/src/environment/app_environment_validator.dart';
import 'package:admin_app/src/environment/load_app_environment.dart';
import 'package:admin_app/src/environment/models/app_environment.dart';
import 'package:admin_app/src/environment/models/launch_profile.dart';
import 'package:app_logging/app_logging.dart';
import 'package:environment/environment.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:flutter_test/flutter_test.dart';

const _valid = {
  AppEnvironmentKeys.appProfile: 'dev',
  AppEnvironmentKeys.apiUrl: 'https://example.com',
  AppEnvironmentKeys.enableDiagnostics: 'false',
  AppEnvironmentKeys.enableErrorReporting: 'false',
};

AppEnvironment _load(Map<String, String> values) => loadEnvironment<AppEnvironment>(
  source: () => EnvironmentValues(values),
  parser: parseAppEnvironment,
  validator: validateAppEnvironment,
);

Matcher _issue(String key) => throwsA(
  isA<EnvironmentValidationException>().having((error) => error.issues.single.key, 'key', key),
);

// The checked-in fixtures use plain KEY=VALUE lines. Flutter parses the
// actual build input in the compile-time test below.
Map<String, String> _readFixture(LaunchProfile profile) {
  final file = File('env/${profile.name}.env');
  final values = <String, String>{};
  for (final line in file.readAsLinesSync()) {
    final entry = line.trim();
    if (entry.isEmpty || entry.startsWith('#')) continue;
    final separator = entry.indexOf('=');
    if (separator <= 0) fail('Malformed entry in ${file.path}');
    final key = entry.substring(0, separator);
    if (values.containsKey(key)) fail('Duplicate key in ${file.path}');
    values[key] = entry.substring(separator + 1);
  }

  return values;
}

void main() {
  group('LaunchProfile.tryParse', () {
    test('recognizes each profile regardless of case and surrounding whitespace', () {
      for (final profile in LaunchProfile.values) {
        expect(LaunchProfile.tryParse(profile.name), profile);
        expect(LaunchProfile.tryParse(' ${profile.name.toUpperCase()} '), profile);
      }
    });

    test('returns null for unknown or blank profiles', () {
      for (final value in ['production', '', '  ']) {
        expect(LaunchProfile.tryParse(value), isNull);
      }
    });
  });

  group('application environment files', () {
    for (final profile in LaunchProfile.values) {
      test('${profile.name}.env loads with and without a matching flavor', () {
        final values = _readFixture(profile);
        expect(values, isNot(contains(AppEnvironmentKeys.flutterAppFlavor)));
        final environment = _load(values);
        expect(environment.profile, profile);
        expect(environment.flavor, isNull);
        final flavored = _load({...values, AppEnvironmentKeys.flutterAppFlavor: profile.name});
        expect(flavored.flavor, profile.name);
      });
    }

    test('compile-time configuration matches the selected file', () {
      if (!const bool.hasEnvironment('APP_PROFILE')) {
        expect(loadAppEnvironment, _issue(AppEnvironmentKeys.appProfile));

        return;
      }

      final profile = LaunchProfile.tryParse(const String.fromEnvironment('APP_PROFILE'));
      if (profile == null) fail('Unsupported APP_PROFILE in the test configuration.');

      final expected = _load(_readFixture(profile));
      final actual = loadAppEnvironment();
      expect(actual.profile, expected.profile);
      expect(actual.flavor, appFlavor);
      expect(actual.apiUrl, expected.apiUrl);
      expect(actual.logLevel, expected.logLevel);
      expect(actual.enableDiagnostics, expected.enableDiagnostics);
      expect(actual.enableErrorReporting, expected.enableErrorReporting);
    });
  });

  group('parseAppEnvironment', () {
    test('requires a profile, API URL and both flags', () {
      for (final key in _valid.keys) {
        final values = Map.of(_valid)..remove(key);
        expect(() => _load(values), _issue(key));
      }
    });

    test('rejects unknown profiles, log levels and malformed flags', () {
      for (final key in [
        AppEnvironmentKeys.appProfile,
        AppEnvironmentKeys.logLevel,
        AppEnvironmentKeys.enableDiagnostics,
        AppEnvironmentKeys.enableErrorReporting,
      ]) {
        expect(() => _load({..._valid, key: 'unknown'}), _issue(key));
      }
    });

    test('leaves absent or blank levels to the logger', () {
      expect(_load(_valid).logLevel, isNull);
      expect(_load({..._valid, AppEnvironmentKeys.logLevel: ''}).logLevel, isNull);
      expect(_load({..._valid, AppEnvironmentKeys.logLevel: '  '}).logLevel, isNull);
    });

    test('accepts explicit levels in production', () {
      for (final level in LogLevel.values) {
        final environment = _load({
          ..._valid,
          AppEnvironmentKeys.appProfile: 'prod',
          AppEnvironmentKeys.logLevel: level.name.toUpperCase(),
        });
        expect(environment.logLevel, level);
        expect(environment.enableErrorReporting, isFalse);
      }
    });
  });

  group('validateAppEnvironment', () {
    test('reports flavor mismatch, invalid URL and production diagnostics together', () {
      final environment = parseAppEnvironment(
        EnvironmentValues({
          ..._valid,
          AppEnvironmentKeys.appProfile: 'prod',
          AppEnvironmentKeys.flutterAppFlavor: 'dev',
          AppEnvironmentKeys.apiUrl: '/relative',
          AppEnvironmentKeys.enableDiagnostics: 'true',
        }),
      );
      expect(
        validateAppEnvironment(environment).map((issue) => issue.key),
        unorderedEquals([
          AppEnvironmentKeys.appProfile,
          AppEnvironmentKeys.apiUrl,
          AppEnvironmentKeys.enableDiagnostics,
        ]),
      );
    });

    test('rejects non-HTTP endpoints and preserves URL query values', () {
      const key = AppEnvironmentKeys.apiUrl;
      expect(() => _load({..._valid, key: 'ftp://example.com'}), _issue(key));
      const url = 'http://localhost:8080/api?filter=a=b';
      expect(_load({..._valid, key: url}).apiUrl, Uri.parse(url));
    });
  });
}
