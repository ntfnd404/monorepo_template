# Package Split Convention: Contract (`*_api`) vs. Implementation

Splitting a module into two packages (`<name>_api` + `<name>`) keeps the CI dependency graph flat (`melos --diff --include-dependents`).

## 1. When a `*_api` Package Is NOT Needed (Single Package — Default)
A new business feature **always** starts as a single package (`features/<name>/` with `with_api: false`) when:
1. **It is a Leaf Feature:** No other feature directly queries its data or triggers navigation to its screens (e.g., `settings`, `faq`, `about`, `onboarding`).
2. **Communication relies solely on background events:** Other modules only react to `AppEvent`s from `packages/shared/app_events` (e.g., `UserLoggedOutAppEvent`) without calling feature methods directly.
3. **Integration uses a UI Slot (`WidgetBuilder`):** The host feature renders an injected `WidgetBuilder` wired at the `apps/*` level without needing a typed `*Gateway`.

## 2. When a `*_api` Package IS Required (Two-Package Split)
Splitting into a group (`features/<name>/<name>_api` + `features/<name>/<name>`) is required in two cases:
1. **A second feature needs to consume it (Lazy Split):** Another feature needs to query its data (`<Feature>Gateway`) or navigate to its screens (`<Feature>ExternalNavigator`). Separating them into two `pubspec.yaml` files ensures CI skips rebuilding and testing dependent features when internal UI or BLoC changes occur.
2. **Technical Packages & Platform Plugins (`packages/core/*`):** Modules wrapping heavy third-party SDKs or native platform code (`storage`, `network`, `qr_scanner`, `connectivity`) are split upfront into `<tech>_api` + `<tech>` so features never pull native plugins into their dependency graph.

## 3. Requirements for Feature `*_api` Packages
1. **No Logic, UI, or Tests:** Contains only `abstract interface class` definitions (`*Gateway`, `*ExternalNavigator`), immutable public models (`*Summary`), and constants. Omit `test/` and `dev_dependencies`.
2. **Minimal Dependencies:** Depends only on `foundation` (and optionally `navigation`).
3. **No Feature Dependencies:** A `*_api` package must never import any other feature package (including other `*_api` packages).
4. **Single Implementation (DRY):** The feature's main facade and navigator implement the `*_api` contracts directly (`ChatFacade implements ChatGateway`, `ChatNavigator implements ChatExternalNavigator`).

## 4. Infrastructure contracts

Keep infrastructure APIs independent of features, concrete drivers, UI and
delivery SDKs. Prefer declarations alone. An API may enforce invariants on
its own values or forward convenience calls to a single abstract operation.
For example, `logging_api` snapshots scalar context and forwards
`LoggerBase.info` to `log`. It uses `meta` for analyzer annotations and
`test` as a development dependency to verify these contracts. Keep filtering,
dispatch, resource management and platform selection in implementations.
