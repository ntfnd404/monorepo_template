# Application environment

Run the commands below from `apps/admin_app`. Replace the example domains and
application identifiers before distribution. All client settings are public.
Keep credentials, tokens and signing keys out of both build and deployment files.

## Startup

Pass `loadAppEnvironment` to `runApplication` without invoking it in `main`.
Each call loads one immutable snapshot before Flutter binding initialization.

1. `readAppEnvironment` reads compile-time declarations and Flutter's `appFlavor`.
   The conditional import in `app_environment_source.dart` selects the browser
   adapter in `web/` or a stub that leaves native builds unchanged.
2. `parseAppEnvironment` converts strings to the types in `models/` and
   stops on the first missing or malformed setting.
3. `validateAppEnvironment` reports all policy violations together. Inspect
   `EnvironmentValidationException.issues` for keys and safe messages.

The current bootstrap validates the snapshot and discards the return value.
It does not yet pass the endpoint to a network client, configure the logger
or start an error reporter. The browser tests verify the selected Dart values.

## Build settings

| Setting | Contract |
| --- | --- |
| `APP_PROFILE` | Required. One of `dev`, `staging` or `prod`, independent of debug, profile or release mode. |
| `API_URL` | Required after resolving the web override. Absolute HTTP or HTTPS URL with a host. |
| `LOG_LEVEL` | Optional. Accepts `debug`, `info` or `warning`. Missing or blank yields `null`, leaving the choice to the logger. Its current default is `info`. |
| `ENABLE_DIAGNOSTICS` | Required boolean. Must be `false` in production. |
| `ENABLE_ERROR_REPORTING` | Required boolean indicating whether external reporting is allowed, independent of the log level. |

Readers trim whitespace. Profile names, log levels and booleans (`true` or
`false`) are case-insensitive. Only declared build keys are read. A misspelled
optional key can silently leave a value unset. Restart the build or run command
after changing compile-time settings.

A Flutter flavor is optional. When present, its trimmed value must match the
canonical lowercase profile name. This catches a `prod` build using `dev.env`.
A build without a flavor still needs `APP_PROFILE`. Supply the flavor through
Flutter's `--flavor` option or a configured default flavor. Leave the reserved
`FLUTTER_APP_FLAVOR` out of env files. Apps that use flavors for brands can
change this check in their own validator. The shared package has no flavor policy.

Android defines all three flavors.

```sh
flutter run --flavor dev --dart-define-from-file=env/dev.env
flutter run --flavor staging --dart-define-from-file=env/staging.env
flutter run --flavor prod --dart-define-from-file=env/prod.env
flutter build appbundle --flavor prod --dart-define-from-file=env/prod.env
```

For Web or the default Apple Runner scheme, supply the file alone.
Named flavors on iOS and macOS require corresponding Xcode schemes.

```sh
flutter run -d chrome --dart-define-from-file=env/dev.env
flutter run -d macos --dart-define-from-file=env/dev.env
flutter build ipa --dart-define-from-file=env/prod.env
```

## Web deployment

Use an override when two installations of the same build need different API
endpoints. A separate build is still required to change the profile or flags.

`web/index.html` loads `parameters.js` synchronously before Flutter bootstrap.
**The file is required. Only the override is optional.** Keep the checked-in
file unchanged for normal local development.

```js
window.parameters = {};
```

| Browser input | Result |
| --- | --- |
| `{}` | Use the compiled `API_URL`. Fail if it is missing or invalid. |
| `{ API_URL: "https://api.customer-a.example.com" }` | Use this URL even if no URL was compiled. Apply the same parser and validator. |
| Missing global, null, array, unknown or additional keys | Reject the configuration under `window.parameters`. |
| Blank, non-string, malformed or relative endpoint | Reject `API_URL` without falling back to the compiled URL. |

Use a plain data object. No other key can be overridden. Load failures occur
before the Flutter failure screen is available. If the page stays blank, check
the HTTP status, JavaScript content type and body of `parameters.js` in the
Network panel. Inspect `window.parameters` in the console and reload the page
after correcting the file. An already loaded snapshot never updates in place.

### Serve two installations of one build

The following example uses a POSIX shell and Python 3. It changes only the
deployment copies and serves them at the root of two local sites.

```sh
flutter build web --no-web-resources-cdn --dart-define-from-file=env/prod.env
site=$(mktemp -d)
cp -R build/web "$site/a"
cp -R build/web "$site/b"
printf '%s\n' 'window.parameters = { API_URL: "https://api.customer-a.example.com" };' > "$site/a/parameters.js"
printf '%s\n' 'window.parameters = { API_URL: "https://api.customer-b.example.com" };' > "$site/b/parameters.js"
cmp "$site/a/main.dart.js" "$site/b/main.dart.js"
python3 -m http.server 8081 --bind 127.0.0.1 --directory "$site/a" &
pid_a=$!
python3 -m http.server 8082 --bind 127.0.0.1 --directory "$site/b" &
pid_b=$!
```

Open [site A](http://127.0.0.1:8081/) and [site B](http://127.0.0.1:8082/).
Check `window.parameters.API_URL` in each browser console. Both use the same
compiled production settings. These example hosts do not provide a backend.
To check the fallback, copy `build/web/parameters.js` over the file in site A
and reload with caching disabled. Stop both servers in the same shell.

```sh
kill "$pid_a" "$pid_b"
```

### Hosting considerations

- Generate the file from trusted deployment settings using JSON serialization.
  Write it atomically before publishing the site. Verify the deployed value
  when a customer-specific endpoint is mandatory. The default `{}` deliberately
  selects the URL in the build. Omit the compiled URL if fallback is unsafe.
- Serve the file as JavaScript with `Cache-Control: no-store`. Exclude it from
  CDN and service worker caches and from SPA rewrites to `index.html`.
- Treat the script as executable application code. Restrict write access and
  use HTTPS in production. Configure CORS and the site's connection policy
  for a cross-origin API. Enforce authorization on the server.
- For a same-origin reverse proxy, route `/api/` to the backend before the
  SPA fallback and use the following file to produce an absolute URL.

```js
window.parameters = { API_URL: new URL('/api/', window.location.origin).href };
```

## Verify configuration

The VM suite checks the three plain `KEY=VALUE` fixtures, optional flavors,
parsing and validation. The additional runs exercise Flutter's own file reader.

```sh
flutter test test/environment
flutter test --dart-define-from-file=env/dev.env test/environment
flutter test --flavor staging --dart-define-from-file=env/staging.env test/environment
flutter test --flavor prod --dart-define-from-file=env/prod.env test/environment
```

The Chrome suite sets and restores the browser global for each test. Run it
with and without a compiled URL to check precedence and failure behavior.
Both commands supply a profile so the full loader tests run.

```sh
flutter test --platform chrome --dart-define-from-file=env/prod.env test/environment/web_environment_test.dart
flutter test --platform chrome --dart-define=APP_PROFILE=prod \
  --dart-define=ENABLE_DIAGNOSTICS=false --dart-define=ENABLE_ERROR_REPORTING=true \
  test/environment/web_environment_test.dart
```
