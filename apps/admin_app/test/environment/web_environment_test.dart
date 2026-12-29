@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:admin_app/src/environment/app_environment_keys.dart';
import 'package:admin_app/src/environment/app_environment_source.dart';
import 'package:admin_app/src/environment/load_app_environment.dart';
import 'package:environment/environment.dart';
import 'package:flutter_test/flutter_test.dart';

const _url = AppEnvironmentKeys.apiUrl;
const _compiledUrl = String.fromEnvironment(_url);
const _hasProfile = bool.hasEnvironment(AppEnvironmentKeys.appProfile);

void _install(Object? parameters) => globalContext['parameters'] = parameters.jsify();

Matcher _issue(String key) => throwsA(
  isA<EnvironmentValidationException>()
      .having((error) => error.issues.single.key, 'key', key)
      .having((error) => error.issues.single.toString(), 'issue', isNot(contains('sensitive')))
      .having((error) => error.toString(), 'summary', isNot(contains('sensitive'))),
);

void main() {
  setUp(() {
    final present = globalContext.has('parameters');
    final previous = globalContext['parameters'];
    addTearDown(() {
      if (present) {
        globalContext['parameters'] = previous;
      } else {
        globalContext.delete('parameters'.toJS);
      }
    });
    globalContext.delete('parameters'.toJS);
  });

  test('only an empty object selects the compiled URL', () {
    _install(<String, String>{});
    expect(readAppEnvironment().optionalString(_url), _compiledUrl.isEmpty ? isNull : _compiledUrl);
    if (!_hasProfile) {
      expect(loadAppEnvironment, _issue(AppEnvironmentKeys.appProfile));
    } else if (_compiledUrl.isEmpty) {
      expect(loadAppEnvironment, _issue(_url));
    } else {
      expect(loadAppEnvironment().apiUrl, Uri.parse(_compiledUrl));
    }
  });

  test('rejects a missing script or a non-object value', () {
    expect(loadAppEnvironment, _issue('window.parameters'));
    for (final value in [null, 1, 'sensitive', <String>[]]) {
      _install(value);
      expect(loadAppEnvironment, _issue('window.parameters'));
    }
  });

  test('rejects unknown keys and attempts to override build policy', () {
    for (final key in [
      'sensitive_typo',
      AppEnvironmentKeys.appProfile,
      AppEnvironmentKeys.flutterAppFlavor,
      AppEnvironmentKeys.logLevel,
      AppEnvironmentKeys.enableDiagnostics,
      AppEnvironmentKeys.enableErrorReporting,
    ]) {
      _install({_url: 'https://example.com', key: 'sensitive'});
      expect(loadAppEnvironment, _issue('window.parameters'));
    }
  });

  test('rejects null, non-string and blank overrides without fallback', () {
    for (final value in [null, false, 1, '', '  ']) {
      _install({_url: value});
      expect(loadAppEnvironment, _issue(_url));
    }
  });

  test('reads a fresh endpoint for each deployment and preserves build settings', () {
    _install({_url: ' https://a.example.com/api '});
    final a = loadAppEnvironment();
    _install({_url: 'https://b.example.com/api'});
    final b = loadAppEnvironment();
    expect(a.apiUrl, Uri.parse('https://a.example.com/api'));
    expect(b.apiUrl, Uri.parse('https://b.example.com/api'));
    expect(b.profile, a.profile);
    expect(b.flavor, a.flavor);
    expect(b.logLevel, a.logLevel);
    expect(b.enableDiagnostics, a.enableDiagnostics);
    expect(b.enableErrorReporting, a.enableErrorReporting);
  }, skip: !_hasProfile);

  test('applies the same parser and URL policy to web overrides', () {
    for (final url in ['https://[sensitive', '/sensitive', 'ftp://sensitive.example']) {
      _install({_url: url});
      expect(loadAppEnvironment, _issue(_url));
    }
  }, skip: !_hasProfile);
}
