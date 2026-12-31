# Project lints

`project_lints` is the Dart analyzer plugin for this workspace. The root
[`analysis_options.yaml`](../../analysis_options.yaml) loads it from
`tools/project_lints` and enables the style diagnostics under
`plugins.project_lints.diagnostics`. Architecture and naming checks are
registered as warnings and enabled by default. The package's own
[`analysis_options.yaml`](analysis_options.yaml) loads the plugin from
`path: .` and enables the same four style rules for its source and tests.

## Style rules and quick fixes

| Diagnostic | Quick fix |
| --- | --- |
| `avoid_negated_conditions` | [Invert the condition and swap the branches](lib/src/fixes/invert_negated_condition.dart) |
| `avoid_unnecessary_else` | [Remove the unnecessary else](lib/src/fixes/remove_unnecessary_else.dart) |
| `newline_before_return` | [Insert a blank line before the return](lib/src/fixes/insert_newline_before_return.dart) |
| `prefer_guard_clauses` | [Convert the conditional to a guard clause](lib/src/fixes/convert_to_guard_clause.dart) |

### Choosing a fix

The rules run independently. Place the cursor on `!ready` to see both
**Remove unnecessary else** and **Invert condition and swap branches**
when both rules are enabled.

```dart
int value(bool ready) {
  if (!ready) {
    return 0;
  } else {
    return 1;
  }
}
```

Removing the `else` resolves both diagnostics.

```dart
int value(bool ready) {
  if (!ready) {
    return 0;
  }

  return 1;
}
```

Inverting first keeps the `else`. You can still remove it in a separate edit.

```dart
int value(bool ready) {
  if (ready) {
    return 1;
  } else {
    return 0;
  }
}
```

### Scope and formatting

- Inversion uses braces on both branches. It unwraps outer negations in
  one pass and keeps the original branch order for `!!ready`. It skips
  `if-case` and `else if` chains.
- Guard conversion uses a short exit such as `if (!canMove) return false;`
  when the entire line fits the file's formatter width. Longer guards and
  exits with leading comments use a block. This choice is independent of
  `curly_braces_in_flow_control_structures`.
- Guard conversion and `else` removal require an enclosing block and retain
  nested scopes that declare locals. They preserve comments and only shift
  indentation between tokens. Guard conversion skips jumps that stay inside
  the branch when determining whether the branch has an early exit.
- Only **Insert a blank line before return** also offers **Fix All in File**.
  It edits whitespace between statements, including inline returns. Blank
  lines inside a comment or a multiline string do not count as separation.

### Line-level suppressions

A fix keeps a `// ignore:` directive with the statement it covers. For example,
**Remove unnecessary else** changes this code

```dart
if (ready) return 1;
// ignore: unnecessary_cast
else return 42 as int;
```

into

```dart
if (ready) return 1;

// ignore: unnecessary_cast
return 42 as int;
```

A directive may cover several statements. The diagnostic remains visible,
but the plugin skips edits that could change which warnings are suppressed.
**Fix All in File** counts only safe edits. For example, it leaves this line
intact while fixing other returns in the file.

```dart
// ignore: unnecessary_cast
print(1 as int); return 42 as int;
```

## Architecture and naming checks

| Diagnostic | Scope |
| --- | --- |
| [`api_contract_naming`](lib/src/rules/conventions/api_contract_naming.dart) | Public abstract classes in `features/*/*_api/lib/src/` must end in `Gateway` or `ExternalNavigator` |
| [`feature_contract_purity`](lib/src/rules/architecture/feature_contract_purity.dart) | Flutter imports, navigation names, and nested `*Dto`, `*Model` or Flutter `BuildContext` types in public instance fields and signatures |
| [`no_navigation_in_bloc`](lib/src/rules/architecture/no_navigation_in_bloc.dart) | Navigation imports, explicit types, aliases, and Flutter `Navigator` static calls and tear-offs in BLoC and Cubit files |
| [`no_raw_environment_lookup`](lib/src/rules/architecture/no_raw_environment_lookup.dart) | Core `fromEnvironment` and `bool.hasEnvironment` calls in libraries outside `apps/*/lib/src/environment/*_environment_source.dart` |

Contract filenames (`*_gateway.dart`, `*_facade.dart`, `*_port.dart` and
`*_navigator.dart`) enable file-wide checks. In other files under a feature's
`lib/` or a nested feature package's `lib/`, the plugin checks public classes
ending in `Gateway`, `Facade`, `Port` or `Navigator` individually. It follows
type aliases through generics, callbacks and records. Checks include class
and method type parameter bounds such as `T extends UserDto`, plus parameter
and return types inferred from an overridden member.

```dart
// features/chat/chat_api/lib/src/api.dart
typedef Payload = UserDto;
abstract class ChatGateway {
  Payload fetch(); // Reported because Payload resolves to UserDto.
}

class Helper {
  UserDto fetch() => UserDto(); // Outside the contract.
}
```

The BLoC rule also reports `final pop = Navigator.pop;` when the method
resolves to Flutter. It checks aliases such as `typedef Routes = List<ChatNavigator>;`
even when the BLoC only imports `Routes`. A generic parameter named
`TNavigator` is checked at its bound, if present.

Environment lookups include shorthand constructors
such as `const bool enabled = .hasEnvironment('FLAG');`. Each library part
uses its own path for the environment source exception.

## Verification

Run these commands from `tools/project_lints` after resolving the workspace
dependencies.

```sh
dart analyze .
dart test
dart test --test-randomize-ordering-seed=314
dart format --output=none --set-exit-if-changed lib test
dart doc --dry-run
```

Rule tests check diagnostics on small Dart source fixtures. Quick-fix tests
apply the producer's edits and compare the result with the expected source,
then resolve the edited file. The in-memory plugin server tests verify
registration, rule configuration, individual edits, and file-wide fixes in
a library part. Run them with `dart test test/plugin_server_test.dart`.
