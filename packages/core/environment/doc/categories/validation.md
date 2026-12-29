Return an empty iterable for a valid configuration. Report one
`EnvironmentValidationIssue` for each unmet constraint. The loader collects the
issues in iteration order and throws one `EnvironmentValidationException`.

## Checking application policy

```dart
import 'package:environment/environment.dart';

Iterable<EnvironmentValidationIssue> validatePort(int port) sync* {
  if (port < 1 || port > 65535) {
    yield const EnvironmentValidationIssue(
      key: 'PORT',
      message: 'Expected a port between 1 and 65535.',
    );
  }
}
```

Parsing stops at the first thrown error. The validator runs only after a
successful parse. If the validator itself throws, including while its iterable
is being read, that error propagates instead of a partial list of issues.

## Reporting a failure

The exception summary contains the issue count. Each issue's string
representation includes its key and message verbatim. Describe the constraint
without copying input values into either field. The loader passes exceptions
from application callbacks through unchanged, so treat their text as untrusted.
