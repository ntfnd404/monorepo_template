# Cross-Feature Interaction & Contract Design Convention

This document defines the architectural rules for designing public contracts, navigation, and communication mechanisms across isolated business features (`features/*`).

## 1. Mechanism Selection Matrix

| Use Case | Mechanism | Where the Contract Lives |
| :--- | :--- | :--- |
| **Typed data queries or direct screen transitions** (80% of cases) | `<Feature>Gateway` + `<Feature>ExternalNavigator` | Inside `features/<name>/<name>_api` |
| **Embedding a visual widget from another feature** (badge, card, player) | **UI Slot (`WidgetBuilder`)** | Inside the host feature's `Scope` (`features/<host>`) |
| **Transitions from Push notifications, QR codes, or server banners** | **Semantic URI (`app://...`)** | Resolved in `apps/*/src/router/resolvers/` |
| **Multi-step wizard spanning 2+ features** (checkout, onboarding) | **Flow Coordinator** | Inside `apps/*/src/router/flows/` (using step `*_api`s) |
| **Background state/fact synchronization** (cache invalidation, logout) | **`AppEventBus`** (`Publisher` / `Subscriber`) | Events in `packages/shared/app_events` |

---

## 2. Inbound vs. Outbound Contracts (`*_api` & `Port`)

1. **Inbound Direction ("I Provide") $\rightarrow$ `Gateway` & `ExternalNavigator`:**
   * When a feature exposes capabilities to other features, define `<Feature>Gateway` (business queries/commands) and `<Feature>ExternalNavigator` (external entry routes) inside `features/<name>/<name>_api`.
   * Inside the implementation package `features/<name>/<name>`:
     * `<Feature>Facade implements <Feature>Gateway` (single implementation, DRY).
     * `<Feature>Navigator implements <Feature>ExternalNavigator` (inherits external entrypoints and adds internal routes).
   * Inside `apps/<app>/lib/src/router/navigators/`, create a **single** implementation class `App<Feature>Navigator implements <Feature>Navigator`.
2. **Outbound Direction ("I Need") $\rightarrow$ `Port`:**
   * When a feature needs data from a domain without a `*_api` package, it declares a narrow interface in `lib/src/domain/ports/`, wired via an adapter in `apps/*/src/composition/adapters/`.
3. **No Outbound Transitions in Own Navigator:**
   * Declaring methods targeting other features (e.g., `goToUserProfile()`) inside `<Feature>Navigator` is prohibited. To navigate to another feature, consume its `<OtherFeature>ExternalNavigator` from `<other>_api`.

---

## 3. Navigation Layer Rules (UI vs. BLoC)

1. **Navigation Belongs Exclusively to the UI Layer:**
   * Injecting `*Navigator`, `*ExternalNavigator`, or `RouterDriver` into a `Bloc` or `Cubit` is **strictly prohibited**.
   * **Direct UI transitions:** Simple button taps that require no business validation invoke `<Feature>Scope.of(context).navigator.open...()` directly from the widget's `onPressed` callback.
   * **State-driven transitions:** When navigation depends on async validation or business logic, the `Bloc` emits a one-shot navigation field in its state, and the UI layer triggers the navigator inside a `BlocListener` (followed by a reset event).
2. **Routing Arguments & Web / Deep-Link Safety (`RouterDriver`):**
   * Identifiers required to reconstruct a screen after a page refresh or deep link (e.g., `roomId`, `userId`, search filters) must be passed via `pathParameters` or `queryParameters`.
   * The `extra` parameter is reserved strictly for in-memory optimizations (such as preloaded entity previews) or `FlowCoordinator` callbacks, as it is not preserved across browser reloads.

---

## 4. Strict Prohibitions (Enforced by `tools/project_lints`)

1. **No Navigators in BLoC/Cubit (`no_navigation_in_bloc`):** Importing `package:navigation/`, `*_navigator.dart`, or referencing `*Navigator` / `RouterDriver` types inside `*_bloc.dart` or `*_cubit.dart` is forbidden.
2. **No Navigation in `Facade` or `Gateway` (`feature_contract_purity`):** Methods named `open*`, `goTo*`, `navigate*`, `push*`, or `pop*` are allowed only in `*Navigator` and `*ExternalNavigator`.
3. **No Flutter UI in Contracts (`feature_contract_purity`):** Importing `package:flutter/` or passing `BuildContext` into `Facade`, `Gateway`, `Port`, or `Navigator` is prohibited.
4. **No DTOs in Signatures (`feature_contract_purity`):** Exposing `*Dto` or `*Model` types in contract signatures is prohibited; use domain entities or clean `*_api` models.
5. **No Navigation via `AppEventBus`:** The event bus is strictly for asynchronous domain facts, never for opening screens.
