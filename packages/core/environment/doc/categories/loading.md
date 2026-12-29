Call `loadEnvironment` once at startup and pass its result to the components
that need it. Each call reads a fresh snapshot. The package has no global
configuration or cache.

## Reading settings

The source decides which keys enter the map. The parser chooses a reader for
each key and supplies application defaults for optional values.

| Input | Required reader | Optional reader | `containsKey` |
| --- | --- | --- | --- |
| Missing key | Throws | Returns `null` | `false` |
| Empty or whitespace only | Throws | Returns `null` | `true` |
| Valid value | Returns the parsed value | Returns the parsed value | `true` |
| Malformed nonempty value | Throws | Throws | `true` |

For example, `values.optionalBool('VERBOSE') ?? false` accepts a missing flag
but rejects a typo such as `treu`. If a source inserts an empty string for a
missing declaration, the key is present in the map. Preserve absence in the
source when the distinction matters.

## Choosing the boundary

Use the parser to convert individual values into application types. Use the
validator to check the resulting configuration as a whole. A relative URI can
parse successfully even when the application requires an absolute endpoint.
