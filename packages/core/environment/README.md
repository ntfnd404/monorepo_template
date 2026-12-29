# Environment

Load a typed startup configuration synchronously in pure Dart. Each application
chooses its keys, configuration type, defaults and validation rules.

## Usage

```dart
import 'package:environment/environment.dart';

Uri loadEndpoint(Map<String, String> settings) => loadEnvironment<Uri>(
  source: () => EnvironmentValues(settings),
  parser: (values) => values.requireUri('ENDPOINT'),
  validator: (uri) => uri.hasAuthority && uri.host.isNotEmpty
      ? const []
      : const [
          EnvironmentValidationIssue(
            key: 'ENDPOINT',
            message: 'Expected a host.',
          ),
        ],
);
```

Each call reads the source once. The parser converts the raw values into the
application type. Source and parser failures propagate immediately. The
validator checks the parsed object and can report several issues together in
`EnvironmentValidationException.issues`.

`EnvironmentValues` snapshots its input map. String readers trim whitespace.
Required readers reject missing or blank values. Optional readers return
`null` for both. `containsKey` checks the supplied map, including empty entries.
URI parsing checks syntax. The application decides which schemes and hosts
are acceptable.

Keep raw values out of validation messages. Exceptions thrown by application
callbacks pass through unchanged.

Run `dart test` from this package directory.
